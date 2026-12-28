class_name JusticeExterior
extends HospitalExterior
## The outside of the real police stations, jails and prisons on a tile (Justice): their real names on the walls and on the sign by the
## road, blue lamps at the door of a police station, flags, the gate where prisoners are driven in, antennas on the roof, and at the
## prisons gun towers one can climb, lights over the fences, signs at the gates and yards with a court. The fences themselves are
## JusticeGrounds'. Drawn like HospitalExterior. Safe on worker threads.

const BRONZE := Color(0.24, 0.20, 0.16, K.STEEL / 255.0)
const LAMP_BLUE := Color(0.20, 0.42, 1.0, K.AM_LAMP / 255.0)
const LAMP_WHITE := Color(1.0, 0.96, 0.84, K.AM_LAMP / 255.0)
const SAFETY := Color(0.90, 0.72, 0.08, K.PAINT / 255.0)
const ASPHALT := Color(0.30, 0.30, 0.31, K.PAINT / 255.0)
const LINE := Color(0.88, 0.88, 0.85, K.PAINT / 255.0)
## The color of the signs, by the kind of place.
const SIGN_PAINT := {"p": [Color(0.08, 0.15, 0.32), Color(0.10, 0.12, 0.16), Color(0.13, 0.24, 0.42), Color(0.20, 0.10, 0.10)], "m": [Color(0.05, 0.14, 0.38)],
	"h": [Color(0.05, 0.14, 0.38)], "a": [Color(0.05, 0.14, 0.38)], "l": [Color(0.05, 0.14, 0.38)], "s": [Color(0.27, 0.18, 0.10), Color(0.10, 0.20, 0.14)],
	"j": [Color(0.27, 0.18, 0.10), Color(0.10, 0.20, 0.14)], "c": [Color(0.22, 0.20, 0.17)], "y": [Color(0.16, 0.30, 0.32)], "b": [Color(0.10, 0.24, 0.15)],
	"x": [Color(0.11, 0.22, 0.18), Color(0.14, 0.17, 0.26)]}
const BADGES := {"p": K.PD_BADGE, "b": K.PD_BADGE, "m": K.PD_TROOPER, "h": K.PD_TROOPER, "a": K.PD_TROOPER, "l": K.PD_TROOPER, "s": K.PD_STAR, "j": K.PD_STAR, "c": K.PD_STAR,
	"y": K.PD_SEAL, "x": K.PD_SEAL}
## Over the door, and on the sign under the name.
const OVER := {"p": "POLICE", "b": "BORDER PATROL", "m": "STATE POLICE", "h": "STATE POLICE", "a": "TRAINING ACADEMY", "l": "LABORATORY", "s": "SHERIFF", "j": "SHERIFF", "c": "PUBLIC ENTRANCE",
	"y": "VISITORS", "x": "ADMINISTRATION"}
const UNDER := {"p": "IN AN EMERGENCY DIAL 911", "b": "U.S. CUSTOMS AND BORDER PROTECTION", "m": "MICHIGAN STATE POLICE", "h": "MICHIGAN STATE POLICE", "a": "MICHIGAN STATE POLICE",
	"l": "MICHIGAN STATE POLICE", "s": "IN AN EMERGENCY DIAL 911", "j": "COUNTY JAIL", "c": "NO CONTACT WITH INMATES", "y": "COUNTY FAMILY COURT", "x": "MICHIGAN DEPARTMENT OF CORRECTIONS"}
const TOWER := 9.4                 ## the floor of a gun tower's cabin over the ground
const DECK := 2.3                  ## half of its platform

var ladders := []                  ## to the gun towers, for RoofKit


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	var around := Hospital.near(k, 420.0, Justice.KIND)
	for h: Dictionary in JusticeGrounds.near(k):
		if not around.any(func(o): return is_same(o, h)):
			around.append(h)
	var tall := JusticeExterior.new()
	var out := _build_set(t, plans, occ, around, JusticeExterior.new(), tall)
	if not tall.ladders.is_empty():
		out["ladders"] = tall.ladders
	return out


func _is_shut(h: Dictionary) -> bool:
	return int(h.c) == 1


func _paint_of(h: Dictionary) -> Color:
	var list: Array = SIGN_PAINT.get(String(h.k), SIGN_PAINT.p)
	return list[int(h.i) % list.size()]


var _lanes := []                   ## where engines and patrol cars come out: [middle of the door, way out, half as wide as the door]
const LANE := 14.0


func _find_lanes(wings: Array, plans: Array) -> void:
	_lanes.clear()
	for bi: int in wings:
		if (plans[bi] as Dictionary).is_empty():
			continue
		for d: Dictionary in InteriorBuilder.all_doors(plans[bi]):
			if d.get("use", "") == "bays":
				_lanes.append([d.c, -(d["in"] as Vector2), float(d.w) * 0.5])


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	_find_lanes(wings, plans)
	super(h, wings, plans)
	if h.has("fence"):
		for n in h.guns.size():
			_gun_tower(h, n)
		_masts(h)


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	_find_lanes(wings, plans)
	super(h, wings, plans)
	if h.main is Array:
		_flags(h)
	if h.has("fence"):
		_gate_signs(h)
		for y: Array in h.yards:
			_yard(h, y)


func _inside_tile(p: Vector2, rim := 0.0) -> bool:
	return Rect2(0, 0, McFatface.TILE, McFatface.TILE).grow(-rim).has_point(p)


## Nothing in the way there?
func _is_free(p: Vector2, road := 0.8) -> bool:
	for l: Array in _lanes:
		var way: Vector2 = l[1]
		var from: Vector2 = p - l[0]
		var far := from.dot(way)
		# The posts that guard a door stand right beside it.
		if far > -0.5 and far < LANE and absf(from.dot(Vector2(way.y, -way.x))) < float(l[2]) + (0.1 if far < 1.0 else 0.7):
			return false
	return _inside_tile(p, 0.5) and not _on_road(_land, p, road) and not InteriorBuilder._inside_other(_occ, p, -1)


# ------------------------------------------------------------------ ways in

func _over_door_text(h: Dictionary) -> String:
	var n := String(h.n).to_lower()
	if n.contains("public safety"):
		return "PUBLIC SAFETY"
	if n.contains("tribal"):
		return "TRIBAL POLICE"
	if String(h.k) == "x" and n.contains("federal"):
		return "VISITORS"
	return OVER.get(String(h.k), "POLICE")


func _canopy_main(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, deep: float, shut: bool) -> void:
	half = minf(half, 3.4)
	deep = minf(deep, 3.0)
	for l: Array in _lanes:
		# No post where an engine comes out, also not one of the wing beside this.
		var there: Vector2 = l[0] - c
		if out.dot(l[1]) > 0.9 and absf(there.dot(out)) < 3.5:
			half = minf(half, absf(there.dot(right)) - float(l[2]) - 0.35)
	if half < 1.3:
		half = maxf(half, 0.8)
		deep = minf(deep, 1.4)
	var y := 2.78
	var top := y + 0.62
	var band := _of(_paint_, K.STEEL) if not shut else Color(0.50, 0.48, 0.45, K.STEEL / 255.0)
	box(-half, half, y, y + 0.08, 0.0, deep, CREAMY, BOTTOM)
	box(-half, half, y, top, 0.0, deep, band, SIDES & ~BACK | TOP)
	box(-half - 0.03, half + 0.03, y + 0.02, y + 0.09, 0.0, deep + 0.03, CREAMY, SIDES & ~BACK)
	bump(-half, half, y, top, 0.0, deep)
	if deep > 2.0:
		_posts(c, out, right, [Vector2(-half + 0.35, deep - 0.45), Vector2(half - 0.35, deep - 0.45)], y, _stone(h))
	var text := _over_door_text(h) if not shut else "CLOSED"
	_letters(text, 0.0, y + 0.36, deep + 0.05, minf(0.36, (half * 2.0 - 0.6) / (LETTER * text.length())), Color(0.97, 0.97, 0.95), half * 2.0 - 0.4)
	if String(h.k) in "pmsjb" and half > 1.6:
		# A lamp on each side of the door, as every police station has had them.
		for x: float in [-1.25, 1.25]:
			box(x - 0.05, x + 0.05, 1.98, 2.06, 0.0, 0.20, BRONZE)
			turned(x, 0.20, [Vector2(0.05, 2.02), Vector2(0.09, 2.08), Vector2(0.145, 2.18), Vector2(0.145, 2.28), Vector2(0.08, 2.39), Vector2(0.0, 2.41)], 10, LAMP_BLUE if not shut else DARK_STEEL)
			turned(x, 0.20, [Vector2(0.10, 2.37), Vector2(0.07, 2.42), Vector2(0.0, 2.45)], 10, BRONZE)
	detail(true)
	if not shut:
		for x: float in [-half * 0.5, half * 0.5]:
			box(x - 0.16, x + 0.16, y - 0.012, y, deep * 0.5 - 0.16, deep * 0.5 + 0.16, LAMP_WHITE, BOTTOM)
	detail(false)


## Where a car with a prisoner in it goes in.
func _canopy_er(h: Dictionary, _c: Vector2, _out: Vector2, _right: Vector2, half: float, _deep: float, shut: bool) -> void:
	var d := _bay_of
	var w := (InteriorBuilder.door_w(d) if d.has("bay") else 1.0) * 0.5
	var high := InteriorBuilder.door_h(d)
	var text := "SALLY PORT" if h.k in Justice.JAILS else "POLICE VEHICLES ONLY"
	var wide := minf(half * 2.0 - 0.1, maxf(w * 2.0 + 0.5, 2.6))
	box(-wide * 0.5, wide * 0.5, high + 0.22, high + 0.72, 0.0, 0.08, _of(_paint_, K.STEEL) if not shut else Color(0.50, 0.48, 0.45, K.STEEL / 255.0), ALL & ~BACK)
	_letters(text, 0.0, high + 0.47, 0.095, minf(0.28, (wide - 0.3) / (LETTER * text.length())), Color(0.97, 0.97, 0.95), wide - 0.2, 160.0)
	if d.has("bay"):
		for e: float in [-1.0, 1.0]:
			var x := e * (w + 0.32)
			if absf(x) + 0.15 > half + 0.6:
				continue
			rod(Vector3(x, -0.6, 0.45), Vector3(x, 1.02, 0.45), 0.10, SAFETY, 8)
			turned(x, 0.45, [Vector2(0.10, 1.02), Vector2(0.06, 1.09), Vector2(0.0, 1.10)], 8, SAFETY)
			rod(Vector3(x, 0.55, 0.45), Vector3(x, 0.72, 0.45), 0.103, DARK_STEEL, 8)
			bump(x - 0.10, x + 0.10, -0.3, 1.1, 0.35, 0.55)
	# A lamp and the camera that sees who wants in.
	box(wide * 0.5 - 0.5, wide * 0.5 - 0.1, high + 0.80, high + 0.92, 0.0, 0.26, BRONZE)
	flat(wide * 0.5 - 0.46, wide * 0.5 - 0.14, 0.03, 0.23, high + 0.798, LAMP_WHITE if not shut else DARK_STEEL, false)
	box(-wide * 0.5 + 0.10, -wide * 0.5 + 0.20, high + 0.80, high + 0.90, 0.0, 0.42, CREAMY)


var _bay_of := {}


func _ways_in(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	_bay_of = {}
	if not plan.is_empty():
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			if d.get("use", "") == "er":
				_bay_of = d
		if Firehouse.is_hall(b):
			_big_doors(h, b, plan)
	super(h, b, plan)


# ------------------------------------------------------------------ the hall with the engines (Firehouse), at fire stations and with some police

const APRON := 9.0                 ## how far the concrete before the big doors goes


## Before and over the doors for the engines: concrete, posts nobody drives into twice, a lamp and a number for each.
func _big_doors(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	var own: bool = h.set == Firehouse.SET
	var doors: Array = InteriorBuilder.all_doors(plan).filter(func(d): return d.get("bay", false) and d.get("use", "") in ["bays", "back"])
	var trim := _of(_paint_, K.STEEL)
	for d: Dictionary in doors:
		var out: Vector2 = -(d["in"] as Vector2)
		_floor = b.hosp.z
		_face(d.c, _floor, out)
		var half := float(d.w) * 0.5
		var high := float(d.h)
		if d.c.x < 0.0 or d.c.y < 0.0 or d.c.x > McFatface.TILE or d.c.y > McFatface.TILE:
			continue
		var ground := _ground(d.c + out * 0.5) - _floor
		for x: float in [-half - 0.24, half + 0.24]:
			if _is_free(d.c + Vector2(out.y, -out.x) * x + out * 0.5, 0.0):
				rod(Vector3(x, ground - 0.5, 0.42), Vector3(x, ground + 1.0, 0.42), 0.085, SAFETY, 8)
				turned(x, 0.42, [Vector2(0.085, ground + 1.0), Vector2(0.05, ground + 1.07), Vector2(0.0, ground + 1.08)], 8, SAFETY)
				bump(x - 0.09, x + 0.09, ground - 0.3, ground + 1.05, 0.33, 0.51)
		detail(true)
		for x: float in [-half - 0.10, half + 0.02]:
			box(x, x + 0.08, 0.0, high + 0.08, 0.0, 0.05, trim, ALL & ~BACK)
		box(-half - 0.10, half + 0.10, high, high + 0.08, 0.0, 0.05, trim, ALL & ~BACK)
		if d.use == "bays" and high + 0.62 < _wall_top(b) - _floor:
			turned(-half * 0.55, 0.22, [Vector2(0.05, high + 0.50), Vector2(0.19, high + 0.36), Vector2(0.0, high + 0.40)], 10, DARK_STEEL)
			turned(half * 0.55, 0.22, [Vector2(0.05, high + 0.50), Vector2(0.19, high + 0.36), Vector2(0.0, high + 0.40)], 10, DARK_STEEL)
			for x: float in [-half * 0.55, half * 0.55]:
				rod(Vector3(x, high + 0.50, 0.0), Vector3(x, high + 0.50, 0.22), 0.018, DARK_STEEL, 5)
		detail(false)
		if d.use == "bays" and high + 0.55 < _wall_top(b) - _floor:
			_letters(str(int(d.n) + 1) if own else "FIRE", 0.0, high + 0.32, 0.05, 0.36 if own else 0.26, _paint_ if own else Color(0.66, 0.12, 0.10), 0.0, 150.0)
	_aprons(doors, b)


## One slab along each row of doors, lying on the ground.
func _aprons(doors: Array, b: Dictionary) -> void:
	var by := {}
	for d: Dictionary in doors:
		if not by.has(d.q):
			by[d.q] = []
		by[d.q].append(d)
	for q: int in by:
		var row: Array = by[q]
		var out: Vector2 = -(row[0]["in"] as Vector2)
		var right := Vector2(out.y, -out.x)
		var from := INF
		var to := -INF
		for d: Dictionary in row:
			from = minf(from, (d.c as Vector2).dot(right) - float(d.w) * 0.5 - 0.5)
			to = maxf(to, (d.c as Vector2).dot(right) + float(d.w) * 0.5 + 0.5)
		var base: Vector2 = row[0].c - right * (row[0].c as Vector2).dot(right)
		at = Transform3D.IDENTITY
		var nx := maxi(1, ceili((to - from) / 2.2))
		var nz := 5 if row[0].use == "bays" else 3
		for i in nx:
			for k in nz:
				var p: Array[Vector2] = []
				for c: Vector2 in [Vector2(i, k), Vector2(i + 1, k), Vector2(i + 1, k + 1), Vector2(i, k + 1)]:
					p.append(base + right * lerpf(from, to, c.x / nx) + out * (0.02 + c.y * APRON / 5.0))
				var mid := (p[0] + p[2]) * 0.5
				if not _inside_tile(mid, 1.2) or _on_road(_land, mid, 1.4) or InteriorBuilder._inside_other(_occ, mid, -1):
					continue
				var v: Array[Vector3] = []
				for c in p:
					v.append(Vector3(c.x, _ground(c) + 0.035, c.y))
				var n := (v[1] - v[0]).cross(v[3] - v[0]).normalized()
				if n.y > 0.0:
					_plain(v[0], v[1], v[2], v[3], n, CONCRETE)
				else:
					_plain(v[1], v[0], v[3], v[2], -n, CONCRETE)


## The flag of the country and that of Michigan under it, or each on a pole of its own.
func _flags(h: Dictionary) -> void:
	var c := Hospital._local(_land, h, Vector2(h.main[0], h.main[1]))
	var out := Hospital._way(h.main[2])
	var right := Vector2(out.y, -out.x)
	for spot: Vector2 in [Vector2(6.0, 7.0), Vector2(-6.0, 7.0), Vector2(8.5, 5.0), Vector2(-8.5, 5.0), Vector2(5.0, 11.0), Vector2(-5.0, 11.0), Vector2(11.0, 4.0), Vector2(-11.0, 4.0), Vector2(5.0, 4.0), Vector2(-5.0, 4.0)]:
		var p := c + right * spot.x + out * spot.y
		var second := p + right * signf(spot.x) * 2.6
		if not _is_free(p, 1.2) or not _is_free(p + out * 1.2, 0.5):
			continue
		var two := _is_free(second, 1.2) and int(h.i) % 3 != 0
		for n in (2 if two else 1):
			var q: Vector2 = second if n == 1 else p
			_face(q, _low(_land, q, 0.4), out)
			var high := 9.0 if n == 0 else 8.0
			turned(0, 0, [Vector2(0.34, -0.4), Vector2(0.34, 0.12), Vector2(0.12, 0.18), Vector2(0.075, 0.4), Vector2(0.045, high), Vector2(0.0, high)], 10, GREY_METAL)
			_ball(Vector3(0, high + 0.06, 0), 0.08, Color(0.86, 0.68, 0.22, K.STEEL / 255.0))
			bump(-0.12, 0.12, 0.0, 3.0, -0.12, 0.12)
			var list := [K.PD_FLAG] if two and n == 0 else [K.PD_MICHIGAN] if two else [K.PD_FLAG, K.PD_MICHIGAN]
			for m in list.size():
				_flag(high - 0.1 - 1.45 * m, list[m], _is_shut(h) and m == 0)
		return


## A flag in a light wind, seen from both sides. Where nobody is left it hangs at half-mast.
func _flag(top: float, what: int, half_mast: bool) -> void:
	if half_mast:
		top -= 3.4
	var pic := print_of(what)
	shift = Vector2.ZERO
	const N := 6
	const WIDE := 2.05
	const TALL := 1.28
	for q in N:
		var a := float(q) / N
		var b := float(q + 1) / N
		var za := sin(a * 5.6) * 0.16 * (0.3 + a)
		var zb := sin(b * 5.6) * 0.16 * (0.3 + b)
		var p0 := Vector3(0.05 + a * WIDE, top - TALL - a * 0.12, za)
		var p1 := Vector3(0.05 + b * WIDE, top - TALL - b * 0.12, zb)
		var p2 := Vector3(0.05 + b * WIDE, top - b * 0.12, zb)
		var p3 := Vector3(0.05 + a * WIDE, top - a * 0.12, za)
		var n := (p1 - p0).cross(p3 - p0).normalized()
		quad(p0, p1, p2, p3, n, pic, Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1))
		quad(p1, p0, p3, p2, -n, pic, Vector2(b, 0), Vector2(a, 0), Vector2(a, 1), Vector2(b, 1))


# ------------------------------------------------------------------ signs and roofs

func _sign_lines(h: Dictionary) -> Array:
	var dark := Color(0.14, 0.16, 0.20)
	var lines := []
	if _is_shut(h):
		lines.append(["PERMANENTLY CLOSED", Color(0.95, 0.93, 0.90), Color(0.42, 0.16, 0.13, K.PAINT / 255.0)])
	if String(h.also) != "":
		lines.append([String(h.also).get_slice(";", 0).to_upper(), dark, CREAMY])
	var n := String(h.n).to_lower()
	var under := String(UNDER.get(String(h.k), ""))
	if h.k == "x" and n.contains("federal"):
		under = "FEDERAL BUREAU OF PRISONS"
	elif h.k == "x" and n.contains("north lake"):
		under = "PRIVATELY OPERATED"
	elif h.k == "p" and _is_shut(h):
		under = ""
	if under != "" and lines.size() < 3:
		lines.append([under, dark, CREAMY])
	return lines


func _sign_print(h: Dictionary) -> int:
	return BADGES.get(String(h.k), K.PD_BADGE)


## As on a hospital, and whips and a dish for the radio on the roof of whoever has patrol cars.
func _roof(h: Dictionary, b: Dictionary) -> void:
	super(h, b)
	if int(b.hosp.main) == 0 or not String(h.k) in "pmhsjbl" or String(b.hosp.id).get_slice("_", String(b.hosp.id).get_slice_count("_") - 1) != "0":
		return
	var ring := InteriorBuilder._ring(b)
	var box_ := Hospital._box(ring)
	for _try in 12:
		var p := box_.position + Vector2(rng.randf(), rng.randf()) * box_.size
		if not RoofAccess.ring_has(ring, [], p, 1.6) or Hospital.roof_busy(b, p, 1.8):
			continue
		_face(p, b.t, b.hosp.dir)
		box(-0.45, 0.45, 0.0, 0.10, -0.45, 0.45, CONCRETE)
		rod(Vector3(0, 0.1, 0), Vector3(0, 5.4, 0), 0.045, GREY_METAL, 6)
		for x: float in [-0.55, 0.55]:
			rod(Vector3(0, 3.6 + x * 0.4, 0), Vector3(x, 3.6 + x * 0.4, 0), 0.018, GREY_METAL, 4)
			rod(Vector3(x, 3.4 + x * 0.4, 0), Vector3(x, 6.0 + x, 0), 0.014, CREAMY, 4)
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 1.15), Vector3(0, 2.2, 0)), func():
			turned(0, 0, [Vector2(0.05, 0.06), Vector2(0.30, 0.10), Vector2(0.44, 0.24), Vector2(0.42, 0.24), Vector2(0.28, 0.13), Vector2(0.0, 0.10)], 12, CREAMY))
		bump(-0.10, 0.10, 0.0, 2.0, -0.10, 0.10)
		b.hosp["roof"] = b.hosp.get("roof", []) + [_footprint(0.6, 0.6)]
		return


# ------------------------------------------------------------------ prisons

## Concrete with a cabin on top that is open all round: whoever climbs up there sees everybody who comes, and hardly anybody can follow.
func _gun_tower(h: Dictionary, n: int) -> void:
	var p := Hospital._local(_land, h, Vector2(h.guns[n][0], h.guns[n][1]))
	if not _inside_tile(p, 3.5):
		return
	var on := InteriorBuilder.neighbour_top(_occ, p, -1)
	var ground := on if on != -INF else _low(_land, p, DECK)
	var y := 3.4 if on != -INF else TOWER + (1.6 if Justice.is_old(h) else 0.0) + maxf(MapTileBuilder.height_at(_land, p.x, p.y) - ground - 0.3, 0.0)
	var into := Hospital._way(h.guns[n][2])
	if on == -INF:
		into = _ladder_side(h, p, into)
	_face(p, ground, into)
	var old := Justice.is_old(h)
	var stone := Color(0.62, 0.60, 0.55, K.PAINT / 255.0) if not old else Color((Justice.LOOKS[h.l[0]][0][1] as Color).lightened(0.12), K.PAINT / 255.0)
	var metal := _of(_paint_.lightened(0.10), K.STEEL)
	var s := 1.15
	box(-s - 0.15, s + 0.15, -0.8, 0.7, -s - 0.15, s + 0.15, CONCRETE, SIDES | TOP)
	box(-s, s, 0.7, y - 0.55, -s, s, stone, SIDES)
	for yy: float in [y * 0.36, y * 0.68]:
		box(-s - 0.03, s + 0.03, yy, yy + 0.14, -s - 0.03, s + 0.03, CONCRETE, SIDES | TOP | BOTTOM)
	bump(-s - 0.1, s + 0.1, -0.5, y - 0.3, -s - 0.1, s + 0.1)
	# The head spreads out to carry the platform.
	var under := [Vector3(-s, y - 1.25, -s), Vector3(s, y - 1.25, -s), Vector3(s, y - 1.25, s), Vector3(-s, y - 1.25, s)]
	var over := [Vector3(-DECK, y - 0.22, -DECK), Vector3(DECK, y - 0.22, -DECK), Vector3(DECK, y - 0.22, DECK), Vector3(-DECK, y - 0.22, DECK)]
	for q in 4:
		var r := (q + 1) % 4
		var out: Vector3 = ((under[q] + under[r]) as Vector3 * 0.5 * Vector3(1, 0, 1)).normalized()
		_plain(under[q], under[r], over[r], over[q], (out - Vector3.UP * 0.8).normalized(), stone)
	box(-DECK, DECK, y - 0.22, y, -DECK, DECK, CONCRETE, ALL)
	bump(-DECK, DECK, y - 0.22, y, -DECK, DECK)
	# A rail round it, with a way through where the ladder comes up at the back.
	for e: Array in [[Vector2(-DECK, DECK), Vector2(DECK, DECK)], [Vector2(-DECK, -DECK), Vector2(-DECK, DECK)], [Vector2(DECK, -DECK), Vector2(DECK, DECK)],
			[Vector2(-DECK, -DECK), Vector2(-0.45, -DECK)], [Vector2(0.45, -DECK), Vector2(DECK, -DECK)]]:
		var a: Vector2 = e[0] * 0.98
		var b: Vector2 = e[1] * Vector2(1.0 if absf(e[1].x) < 1.0 else 0.98, 0.98)
		if absf(e[0].x) < 1.0:
			a.x = e[0].x
		for yy: float in [0.55, 1.06]:
			rod(Vector3(a.x, y + yy, a.y), Vector3(b.x, y + yy, b.y), 0.028, SAFETY if not old else metal, 5)
		var m := maxi(1, roundi(a.distance_to(b) / 1.5))
		for k in m + 1:
			var q := a.lerp(b, float(k) / m)
			rod(Vector3(q.x, y, q.y), Vector3(q.x, y + 1.06, q.y), 0.026, SAFETY if not old else metal, 5)
		bump(minf(a.x, b.x) - 0.03, maxf(a.x, b.x) + 0.03, y, y + 1.08, minf(a.y, b.y) - 0.03, maxf(a.y, b.y) + 0.03)
	# The cabin: walls to the chest, posts, a roof, and nothing between them: its panes are long gone. The way in is at the back.
	var c := 1.42
	for w: Array in [[-c, c, c - 0.10, c], [-c, -c + 0.10, -c, c], [c - 0.10, c, -c, c], [-c, -0.55, -c, -c + 0.10], [0.55, c, -c, -c + 0.10]]:
		box(w[0], w[1], y, y + 1.0, w[2], w[3], metal, ALL & ~BOTTOM)
		bump(w[0], w[1], y, y + 1.0, w[2], w[3])
		box(w[0], w[1], y + 1.0, y + 1.05, w[2] - 0.03, w[3] + 0.03, GREY_METAL, ALL)
	for x: float in [-c, c - 0.10]:
		for z: float in [-c, c - 0.10]:
			box(x, x + 0.10, y + 1.0, y + 2.25, z, z + 0.10, metal, SIDES)
			bump(x, x + 0.10, y + 1.0, y + 2.25, z, z + 0.10)
	for x: float in [-0.03, 0.03]:
		box(x * 20.0 - 0.03, x * 20.0 + 0.03, y + 1.0, y + 2.25, c - 0.08, c - 0.02, metal, SIDES)
	box(-c - 0.02, c + 0.02, y + 2.25, y + 2.42, -c - 0.02, c + 0.02, metal, ALL)
	var eave := c + 0.55
	box(-eave, eave, y + 2.42, y + 2.52, -eave, eave, BRONZE, ALL)
	bump(-eave, eave, y + 2.25, y + 2.52, -eave, eave)
	var tip := Vector3(0, y + 3.25, 0)
	for q in 4:
		var a := Vector3([-1, 1, 1, -1][q] * eave, y + 2.52, [-1, -1, 1, 1][q] * eave)
		var b := Vector3([1, 1, -1, -1][q] * eave, y + 2.52, [-1, 1, 1, -1][q] * eave)
		var nn := (b - a).cross(tip - a).normalized()
		_plain(a, b, tip, tip, nn if nn.y > 0.0 else -nn, BRONZE)
	rod(tip - Vector3(0, 0.1, 0), tip + Vector3(0, 1.1, 0), 0.02, GREY_METAL, 5)
	# Searchlights to both sides, and a bench for the long night.
	for x: float in [-1.0, 1.0]:
		var at_ := Vector3(x * (DECK - 0.15), y + 1.06, DECK - 0.15)
		rod(at_, at_ + Vector3(0, 0.22, 0), 0.03, DARK_STEEL, 5)
		inside(Transform3D(Basis(Vector3.UP, x * 0.7) * Basis(Vector3.RIGHT, PI * 0.5 + 0.35), at_ + Vector3(0, 0.40, 0)), func():
			turned(0, 0, [Vector2(0.0, -0.20), Vector2(0.14, -0.18), Vector2(0.20, 0.10), Vector2(0.20, 0.16), Vector2(0.17, 0.16)], 10, DARK_STEEL)
			turned(0, 0, [Vector2(0.17, 0.13), Vector2(0.0, 0.14)], 10, LAMP_WHITE if not _is_shut(h) else Color(0.70, 0.70, 0.66, K.ENAMEL / 255.0)))
	box(c - 0.55, c - 0.12, y + 0.42, y + 0.47, -c + 0.35, c - 0.35, GREY_METAL, ALL)
	for z: float in [-c + 0.5, c - 0.5]:
		box(c - 0.40, c - 0.30, y, y + 0.42, z - 0.03, z + 0.03, DARK_STEEL, SIDES)
	bump(c - 0.55, c - 0.12, y, y + 0.47, -c + 0.35, c - 0.35)
	_name_here("TOWER %d" % (n + 1), y - 0.11, DECK + 0.012, 0.16)
	# A rib down the back carries the ladder.
	var back := -into
	box(-0.36, 0.36, -0.8, y - 0.22, -DECK + 0.02, -DECK + 0.16, stone, SIDES)
	box(-0.10, 0.10, 0.2, y - 0.4, -DECK + 0.16, -s, stone, SIDES)
	bump(-0.36, 0.36, -0.5, y, -DECK + 0.02, -DECK + 0.16)
	var off := 0.20
	var at2 := p + back * (DECK - 0.02 + off)
	var foot := on if on != -INF else MapTileBuilder.height_at(_land, at2.x + back.x * 0.4, at2.y + back.y * 0.4)
	ladders.append({"p": at2, "in": into, "off": off, "body": at2 + back * RoofAccess.HANG, "low": foot, "top": ground + y, "rail": ground + y, "wall_top": ground + y,
		"land": Vector3(p.x + back.x * (DECK - 0.62), ground + y, p.y + back.y * (DECK - 0.62)), "hatch": false, "tint": Color(0.80, 0.62, 0.10) if not old else Color(0.44, 0.40, 0.36),
		"bi": -1000 - absi(hash([h.key, n])) % 1000000})


## The way a tower looks: the ladder is at its back, where one needs room to stand between fences and walls.
func _ladder_side(h: Dictionary, p: Vector2, into: Vector2) -> Vector2:
	var middle := Hospital._local(_land, h, (h.box as Rect2).get_center() - Vector2(h.x, h.y0))
	var lines := []
	for line: Array in h.fence:
		var pts := PackedVector2Array()
		for q in range(1, line.size() - 1, 2):
			pts.append(Hospital._local(_land, h, Vector2(line[q], line[q + 1])))
		lines.append(pts)
		if line[0] == 2:
			lines.append(JusticeGrounds._behind(pts, middle))
	var best := into
	var most := 0.0
	for turn: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var way := into.rotated(turn)
		var foot := p - way * (DECK + 0.65)
		var room := 1.3
		for pts: PackedVector2Array in lines:
			for q in pts.size() - 1:
				room = minf(room, foot.distance_to(Geometry2D.get_closest_point_to_segment(foot, pts[q], pts[q + 1])))
		for q in 8:
			for far: float in [0.45, 0.9]:
				if InteriorBuilder.neighbour_top(_occ, foot + Vector2.from_angle(TAU * q / 8.0) * far, -1) != -INF:
					room = minf(room, far - 0.1)
		if room > most + 0.05:
			most = room
			best = way
	return best


## Small letters on what is being drawn.
func _name_here(text: String, y: float, z: float, h: float) -> void:
	_letters(text, 0.0, y, z, h, Color(0.16, 0.17, 0.18), 0.0, 140.0)


## Lights on poles along the fences, looking in.
func _masts(h: Dictionary) -> void:
	var c := Hospital._local(_land, h, (h.box as Rect2).get_center() - Vector2(h.x, h.y0))
	var had := []
	for line: Array in h.fence:
		var gone := 28.0
		for q in range(1, line.size() - 3, 2):
			var a := Hospital._local(_land, h, Vector2(line[q], line[q + 1]))
			var b := Hospital._local(_land, h, Vector2(line[q + 2], line[q + 3]))
			var l := a.distance_to(b)
			while gone < l:
				var p := a.lerp(b, gone / l)
				gone += 56.0
				if not _inside_tile(p, 1.0) or had.any(func(o): return p.distance_to(o) < 34.0):
					continue
				had.append(p)
				var n := (b - a).normalized().orthogonal()
				if n.dot(c - p) < 0.0:
					n = -n
				p += n * (0.75 if line[0] != 1 else 1.1)
				if InteriorBuilder._inside_other(_occ, p, -1) or _on_road(_land, p, 0.4):
					continue
				_face(p, MapTileBuilder.height_at(_land, p.x, p.y), n)
				box(-0.25, 0.25, -0.5, 0.45, -0.25, 0.25, CONCRETE, SIDES | TOP)
				turned(0, 0, [Vector2(0.11, 0.45), Vector2(0.06, 9.6), Vector2(0.0, 9.6)], 6, GREY_METAL)
				rod(Vector3(-0.8, 9.5, 0.05), Vector3(0.8, 9.5, 0.05), 0.04, GREY_METAL, 4)
				for x: float in [-0.7, 0.7]:
					box(x - 0.24, x + 0.24, 9.22, 9.44, 0.0, 0.50, DARK_STEEL, ALL & ~BOTTOM)
					flat(x - 0.21, x + 0.21, 0.03, 0.47, 9.225, LAMP_WHITE if not _is_shut(h) else CREAMY, false)
				bump(-0.13, 0.13, 0.0, 3.0, -0.13, 0.13)
			gone -= l


func _gate_signs(h: Dictionary) -> void:
	for g: Array in h.gates:
		var p := Hospital._local(_land, h, Vector2(g[0], g[1]))
		if float(g[3]) < 2.0 or not _inside_tile(p, 1.0):
			continue
		var e := Hospital._way(g[2])
		var out := e.orthogonal()
		if out.dot(Hospital._local(_land, h, (h.box as Rect2).get_center() - Vector2(h.x, h.y0)) - p) > 0.0:
			out = -out
		p += Vector2(out.y, -out.x) * (float(g[3]) * 0.5 + 1.4) + out * 0.55
		if InteriorBuilder._inside_other(_occ, p, -1):
			continue
		_face(p, _low(_land, p, 0.5), out)
		for x: float in [-0.85, 0.85]:
			rod(Vector3(x, -0.4, 0.0), Vector3(x, 2.35, 0.0), 0.035, GREY_METAL, 5)
		box(-1.0, 1.0, 1.05, 2.30, 0.03, 0.07, Color(0.93, 0.93, 0.90, K.PAINT / 255.0))
		box(-0.97, 0.97, 1.90, 2.27, 0.07, 0.075, SIGNAL if not _is_shut(h) else DARK_STEEL, FRONT)
		_letters("WARNING" if not _is_shut(h) else "CLOSED", 0.0, 2.085, 0.09, 0.21, Color(0.98, 0.98, 0.96), 1.7, 90.0)
		var lines := ["STATE PRISON PROPERTY", "NO TRESPASSING", "NO WEAPONS, PHONES OR DRUGS"] if not String(h.n).contains("Federal") else ["FEDERAL PROPERTY", "NO TRESPASSING", "NO WEAPONS, PHONES OR DRUGS"]
		for k in lines.size():
			_letters(lines[k], 0.0, 1.74 - 0.23 * k, 0.085, 0.10, Color(0.12, 0.13, 0.15), 1.8, 60.0)
		bump(-1.0, 1.0, 0.0, 2.30, -0.03, 0.07)


## Where people get some air: a court with two hoops, tables that nobody can pick up, and bars.
func _yard(h: Dictionary, y: Array) -> void:
	var p := Hospital._local(_land, h, Vector2(y[0], y[1]))
	if not _inside_tile(p, 22.0):
		return
	var into := Hospital._way(y[2])
	var big: bool = float(y[3]) > 21.0
	var hx := 13.0 if big else 7.2
	var hz := 7.6
	var side := Vector2(into.y, -into.x)
	var lo := INF
	var hi := -INF
	for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			var q := p + side * hx * x + into * hz * z
			var g := MapTileBuilder.height_at(_land, q.x, q.y)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	if hi - lo > 1.1:
		return
	_face(p, hi + 0.03, into)
	box(-hx, hx, lo - hi - 0.4, 0.0, -hz, hz, ASPHALT, SIDES | TOP)
	bump(-hx, hx, lo - hi - 0.4, 0.0, -hz, hz)
	var w := 0.05
	var ends := [1.0, -1.0] if big else [1.0]
	var ex := hx - 0.8
	for z: float in [-hz + 0.6, hz - 0.6]:
		flat(-ex, ex, z - w, z + w, 0.012, LINE)
	for x: float in ([-ex, 0.0, ex] if big else [-ex, ex]):
		flat(x - w, x + w, -hz + 0.6, hz - 0.6, 0.012, LINE)
	for s: float in ends:
		var bx := s * (ex - 1.2)
		flat(minf(s * ex, s * (ex - 5.8)), maxf(s * ex, s * (ex - 5.8)), -1.8 - w, -1.8 + w, 0.013, LINE)
		flat(minf(s * ex, s * (ex - 5.8)), maxf(s * ex, s * (ex - 5.8)), 1.8 - w, 1.8 + w, 0.013, LINE)
		flat(s * (ex - 5.8) - w, s * (ex - 5.8) + w, -1.8, 1.8, 0.013, LINE)
		rod(Vector3(s * (hx - 0.3), 0.0, 0.0), Vector3(s * (hx - 0.3), 3.3, 0.0), 0.08, GREY_METAL, 8)
		rod(Vector3(s * (hx - 0.3), 3.2, 0.0), Vector3(bx + s * 0.05, 3.35, 0.0), 0.05, GREY_METAL, 6)
		box(bx - 0.03, bx + 0.03, 2.90, 3.95, -0.90, 0.90, Color(0.90, 0.90, 0.87, K.PAINT / 255.0))
		bump(s * (hx - 0.3) - 0.1, s * (hx - 0.3) + 0.1, 0.0, 3.2, -0.1, 0.1)
		detail(true)
		var ring := []
		for q in 13:
			var a := TAU * q / 12.0
			ring.append(Vector3(bx - s * 0.30 + cos(a) * 0.23, 3.05, sin(a) * 0.23))
		bar(ring, 0.012, SIGNAL, 5)
		for x: float in [-0.032, 0.032]:
			for e: Array in [[-0.30, 0.30, 3.05, 3.09], [-0.30, 0.30, 3.46, 3.50], [-0.30, -0.26, 3.05, 3.50], [0.26, 0.30, 3.05, 3.50]]:
				box(bx + x - 0.002, bx + x + 0.002, e[2], e[3], e[0], e[1], SIGNAL, LEFT | RIGHT)
		detail(false)
	# Beside it.
	var z0 := hz + 3.2
	if float(y[3]) < z0 + 3.0:
		return
	for q in 3:
		var at_ := p + into * z0 + side * (q - 1) * 5.2
		_face(at_, MapTileBuilder.height_at(_land, at_.x, at_.y), into)
		if q == 1 and int(h.i) % 2 == 0:
			# Bars for pull-ups at two heights, and a bench for the weights.
			for x: float in [-1.6, 0.0, 1.6]:
				rod(Vector3(x, -0.4, 0.0), Vector3(x, 2.45 if x < 1.0 else 2.1, 0.0), 0.05, GREY_METAL, 6)
				bump(x - 0.06, x + 0.06, 0.0, 2.4, -0.06, 0.06)
			rod(Vector3(-1.6, 2.4, 0.0), Vector3(0.0, 2.4, 0.0), 0.025, GREY_METAL, 6)
			rod(Vector3(0.0, 2.05, 0.0), Vector3(1.6, 2.05, 0.0), 0.025, GREY_METAL, 6)
			continue
		box(-0.9, 0.9, 0.70, 0.80, -0.42, 0.42, CONCRETE, ALL)
		box(-0.30, 0.30, -0.4, 0.70, -0.20, 0.20, CONCRETE, SIDES)
		bump(-0.9, 0.9, 0.0, 0.80, -0.42, 0.42)
		for z: float in [-0.82, 0.82]:
			box(-0.9, 0.9, 0.38, 0.46, z - 0.16, z + 0.16, CONCRETE, ALL)
			for x: float in [-0.6, 0.6]:
				box(x - 0.09, x + 0.09, -0.4, 0.38, z - 0.10, z + 0.10, CONCRETE, SIDES)
			bump(-0.9, 0.9, 0.0, 0.46, z - 0.16, z + 0.16)
