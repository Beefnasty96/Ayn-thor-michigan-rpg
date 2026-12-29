class_name HospitalExterior
extends QueenExterior
## The outside of the real hospitals on a tile: their real names in big letters on the walls that are seen best, the canopy at
## the main entrance and the red one where ambulances stop, helipads on the ground and on roofs, machine rooms on the
## towers, and the sign by the road with the level of its trauma center. Drawn in the tile's coordinates like
## McFatExterior. Safe on worker threads. The letters are labels, put up by WorldStreamer.

const CONCRETE := Color(0.64, 0.63, 0.60, K.TERRAZZO / 255.0)
const PAVED := Color(0.58, 0.57, 0.54, K.PAINT / 255.0)
const CREAMY := Color(0.86, 0.86, 0.84, K.PAINT / 255.0)
const GREY_METAL := Color(0.62, 0.64, 0.65, K.GALVANIZED / 255.0)
const SIGNAL := Color(0.76, 0.10, 0.10, K.PAINT / 255.0)
const GLOWS := K.AM_LAMP / 255.0
const LETTER := 0.80               ## width of a letter, of its height
const PAD := 7.6                   ## half a helipad
const LEVELS := {"1": "LEVEL I TRAUMA CENTER", "1p": "PEDIATRIC TRAUMA CENTER", "2": "LEVEL II TRAUMA CENTER", "3": "LEVEL III TRAUMA CENTER", "4": "LEVEL IV TRAUMA CENTER"}
const KINDS := {"m": "OUTPATIENT CENTER", "p": "PSYCHIATRIC HOSPITAL", "r": "REHABILITATION", "s": "SPECIALTY HOSPITAL", "v": "U.S. DEPARTMENT OF VETERANS AFFAIRS", "e": "24 HOUR EMERGENCY", "c": "CHILDREN'S HOSPITAL"}

var labels := []                   ## {"text", "at": Transform3D, "h": of a letter, "w": at most, "col", "far"}
var _paint_ := Color.WHITE
var _occ: Dictionary
var _court := {}                   ## of the entrance being built, see Hospital._forecourt


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	return _build_set(t, plans, occ, Hospital.near(Vector2i(t.i, t.j), 420.0, Hospital.KIND), HospitalExterior.new(), HospitalExterior.new())


## The outside of the sites `around` a tile. `near` draws what is only seen from near by, `tall` the rest.
static func _build_set(t: Dictionary, plans: Array, occ: Dictionary, around: Array, near: HospitalExterior, tall: HospitalExterior) -> Dictionary:
	if around.is_empty() or t.get("open_water", false):
		return {}
	for o: HospitalExterior in [near, tall]:
		o._land = t
		o._occ = occ
	var by_h := {}
	for id: String in t.hosp:
		var bi: int = t.hosp[id]
		var key: String = t.vec.buildings[bi].hosp.h.key
		if not by_h.has(key):
			by_h[key] = []
		by_h[key].append(bi)
	for h: Dictionary in around:
		for o: HospitalExterior in [near, tall]:
			o.rng.seed = hash([h.i, t.i, t.j])
			o._paint_ = o._paint_of(h)
		var wings: Array = by_h.get(h.key, [])
		tall._site_tall(h, wings, plans)
		near._site_near(h, wings, plans)
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	near.labels.append_array(tall.labels)
	if near.main.v.is_empty() and tall.main.v.is_empty():
		return {}
	var idx: PackedInt32Array = near.main.idx.duplicate()
	for q: int in tall.main.idx:
		idx.append(q + near.main.v.size())
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(), "labels": near.labels,
		"tris": [near.main.v + tall.main.v, idx], "walls": solid_}               # for RoofAccess
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	_wall_names(h, wings, plans)
	for bi: int in wings:
		_roof(h, _land.vec.buildings[bi])
	_pads(h, wings)
	_road_sign(h)


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	for bi: int in wings:
		_ways_in(h, _land.vec.buildings[bi], plans[bi])


func _paint_of(h: Dictionary) -> Color:
	return HospitalFurnish.hue(h).darkened(0.12)


func _is_shut(h: Dictionary) -> bool:
	return String(h.k) == Hospital.SHUT


func _of(c: Color, layer: int) -> Color:
	return Color(c, layer / 255.0)


func _plain(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	quad(a, b, c, d, n, col, Vector2(0, 0), Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), b.distance_to(c)), Vector2(0, b.distance_to(c)))


## Letters on what is being drawn, their middle at x, y.
func _letters(text: String, x: float, y: float, z: float, h: float, col: Color, w := 0.0, far := 0.0) -> void:
	labels.append({"text": text, "at": at * Transform3D(Basis.IDENTITY, Vector3(x, y, z)), "h": h, "w": w, "col": col, "far": far if far > 0.0 else clampf(h * 420.0, 60.0, 900.0)})


## In one line, or in two if they are long.
static func _lines(text: String) -> Array:
	if text.contains(" - "):
		return Array(text.split(" - ", true, 1))
	var best := [text]
	var least := INF
	for q in text.length():
		if text[q] == " " and maxi(q, text.length() - q) < least:
			least = maxi(q, text.length() - q)
			best = [text.substr(0, q), text.substr(q + 1)]
	return best


# ------------------------------------------------------------------ the name on the walls

func _wall_names(h: Dictionary, wings: Array, plans: Array) -> void:
	for f: Array in _name_places(h, wings, plans):
		_face(f[1], f[3], f[2])
		_name_on_wall(h, f, _is_shut(h))


## The best walls for the name, and where on them: as _name_on_wall() takes them, then the building, its wall, how far along that
## is, and whether it covers windows.
func _name_places(h: Dictionary, wings: Array, plans: Array) -> Array:
	var text := String(h.n)
	var two := _lines(text)
	var to := []
	if h.main is Array:
		to.append(Hospital._way(h.main[2]))
	if h.sign is Array:
		var c := (h.box as Rect2).get_center()
		var d := Vector2(float(h.x) + float(h.sign[0]) - c.x, -(float(h.y0) + float(h.sign[1]) - c.y))
		if d.length() > 1.0:
			to.append(d.normalized())
	var found := []
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if int(b.hosp.main) == 0:
			continue
		var ring := InteriorBuilder._ring(b)
		var area := InteriorBuilder._signed_area(ring)
		var wall := _wall_top(b) - float(b.hosp.z)
		var ground := float(plans[bi].get("facade", {}).get("floor", b.hosp.z))
		for q in ring.size():
			var a := ring[q]
			var e := ring[(q + 1) % ring.size()] - a
			var seg := e.length()
			if seg < 5.0:
				continue
			e /= seg
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var facing := -1.0
			for d: Vector2 in to:
				facing = maxf(facing, d.dot(out))
			var taken := _taken(plans[bi], q)
			for lines: Array in [[text], two]:
				var most := 0
				for l: String in lines:
					most = maxi(most, l.length())
				var rows := 1.55 * lines.size() + 0.35          # height of it all, in heights of a letter
				for s: Array in _strips(b, plans[bi], q, minf(_letter_height(wall), (seg - 1.0) / (LETTER * most)), rows):
					var size: float = s[0]
					if size < SMALLEST:
						continue
					var foot: float = s[1] - size * rows * (1.0 if s[2] else 0.5)
					var free := _free_part(a, e, seg, out, foot, bi)
					var covers: bool = s[3]
					if not covers:
						free = _between(free, taken, foot - ground, foot - ground + size * rows)
					if free[1] - free[0] < 5.0:
						continue
					size = minf(size, (free[1] - free[0] - 0.2) / (LETTER * most + 1.2))       # with the board it is on
					if size < SMALLEST:
						continue
					var tall := size * rows
					var y: float = s[1] - tall * (0.5 if s[2] else 0.0)
					var mid: float = (free[0] + free[1]) * 0.5
					# Large, high up, to the front, in one line; over windows only if there is no other place.
					var score := size * 11.0 + minf(wall, 46.0) * 0.5 + 9.0 * facing + (1.5 if lines.size() == 1 else 0.0) \
						- maxf(_wall_top(b) - 0.30 - tall * 0.5 - y, 0.0) * 0.5 - (40.0 if covers else 0.0)
					found.append([score, a + e * mid, out, y, size, lines, most, tall, bi, q, mid, covers])
	found.sort_custom(func(a, b): return a[0] > b[0])
	var done := []
	for f: Array in found:
		if done.size() >= _name_walls():
			break
		if done.any(func(o): return (o[2] as Vector2).dot(f[2]) > 0.5 and (done.size() > 1 or (o[1] as Vector2).distance_to(f[1]) < 120.0)) or not done.is_empty() and float(f[0]) < float(done[0][0]) * 0.45:
			continue
		done.append(f)
	return done


## Heights at which a name could be on a wall: [height of its letters at most, height, whether that is its upper edge or its middle,
## whether it covers windows there]. Under the roof, there between two columns of windows, or in a strip of wall over a row of them.
func _strips(b: Dictionary, plan: Dictionary, q: int, high: float, rows: float) -> Array:
	var top := _wall_top(b) - 0.30
	var look: Dictionary = plan.get("facade", {})
	if look.is_empty() or int(look.walls[q].n) == 0:
		return [[high, top, true, false]]
	var out := [[high, top, true, false], [high, top, true, true]]
	var w: Dictionary = look.walls[q]
	var storey: float = look.storey
	for level in range(int(look.floors) - 1, maxi(int(look.floors) - 4, int(w.from)) - 1, -1):
		var low := float(look.floor) + level * storey + Facade.window_size(w.g if level == 0 else w.u, w.bw, storey).z + GAP
		if level == int(look.floors) - 1:
			out.append([minf(high, (top + 0.10 - low) / rows), top + 0.10, true, false])
		else:
			var up := float(look.floor) + (level + 1) * storey + Facade.window_size(w.u, w.bw, storey).y - GAP
			out.append([minf(high, (up - low) / rows), (low + up) * 0.5, false, false])
	return out


const SMALLEST := 0.28             ## letters of a name on a wall
const GAP := 0.10                  ## of plain wall between a name and a window


## What a name must not be in front of or behind, on a wall: windows, and what is over the doors. Rect2s, meters along the wall and
## above the ground floor. (Large letters on a wall that is all glass are fine.)
func _taken(plan: Dictionary, q: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var look: Dictionary = plan.get("facade", {})
	if look.is_empty():
		return out
	if int(look.walls[q].u) != Facade.CURTAIN:
		for r: Rect2 in Facade.openings(look, look.walls[q]):
			out.append(r.grow(GAP - 0.02))
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if int(d.q) == q:
			var over: Array = OVER_DOORS.get(d.get("use", ""), [2.2, 3.4]) if not d.has("stay") else [0.2, float(d.h) + 0.60]
			out.append(Rect2(float(d.s) - over[0], 0.0, InteriorBuilder.door_w(d) + 2.0 * float(over[0]), over[1]))
	return out


## Roofs and signs over the entrances: how far they go to both sides, and how high.
const OVER_DOORS := {"main": [4.7, 4.1], "er": [6.1, 4.8]}


## Up to where the walls of a building go: under a pitched roof to its lower edge.
static func _wall_top(b: Dictionary) -> float:
	return float(b.e) if b.has("g") else float(b.t)


## The longest piece of a stretch of wall [from, to] that has none of these between two heights.
static func _between(free: Array, taken: Array[Rect2], low: float, high: float) -> Array:
	var pieces := [free]
	for r: Rect2 in taken:
		if r.position.y < high and r.end.y > low:
			pieces = InteriorBuilder._cut(pieces, r.position.x, r.end.x)
	var best := [0.0, 0.0]
	for p: Array in pieces:
		if p[1] - p[0] > best[1] - best[0]:
			best = p
	return best


## On at most how many walls the name is, and how high its letters are on a wall of a height.
func _name_walls() -> int:
	return 3


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.085, 0.5, 1.9)


## f: [how good the place is, where, the way out, height of its middle, height of the letters, lines, letters in the longest, height of all].
func _name_on_wall(h: Dictionary, f: Array, shut: bool) -> void:
	var half: float = f[4] * LETTER * f[6] * 0.5 + f[4] * 0.6
	var light := int(h.i) % 3 != 0
	var back := Color(0.90, 0.90, 0.88, K.STEEL / 255.0) if light else _of(_paint_, K.STEEL)
	if shut:
		back = Color(0.52, 0.50, 0.46, K.STEEL / 255.0)
	box(-half, half, -float(f[7]) * 0.5, float(f[7]) * 0.5, 0.02, 0.16, back)
	box(-half, half, -float(f[7]) * 0.5 - float(f[4]) * 0.12, -float(f[7]) * 0.5, 0.02, 0.18, _of(_paint_, K.PAINT) if light else CREAMY)
	var n: int = f[5].size()
	for k in n:
		_letters(f[5][k], 0.0, (float(n - 1) * 0.5 - k) * f[4] * 1.55, 0.19, f[4], (_paint_.darkened(0.25) if light else Color(0.97, 0.97, 0.95)) if not shut else Color(0.32, 0.30, 0.28), half * 2.0 - f[4] * 0.5)


## The longest part of a wall with nothing before it at height y: [from, to].
func _free_part(a: Vector2, e: Vector2, seg: float, out: Vector2, y: float, bi: int) -> Array:
	var best := [0.0, 0.0]
	var from := -1.0
	var n := maxi(2, ceili(seg / 1.5))
	for k in n + 1:
		var p := a + e * clampf(seg * k / n, 0.2, seg - 0.2)
		var ok := true
		for far: float in [0.5, 5.0, 12.0]:
			ok = ok and InteriorBuilder.neighbour_top(_occ, p + out * far, bi) < y - 0.2
		if ok and from < 0.0:
			from = seg * k / n
		if from >= 0.0 and (not ok or k == n):
			var to := seg * (k if ok else k - 1) / n
			if to - from > best[1] - best[0]:
				best = [from, to]
			from = -1.0
	return best


# ------------------------------------------------------------------ ways in

func _ways_in(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	if plan.is_empty():
		return
	var by := {}
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") in ["main", "er", "side"]:
			if not by.has(d.use):
				by[d.use] = []
			by[d.use].append(d)
	var shut := _is_shut(h)
	for use: String in by:
		var doors: Array = by[use]
		var c := Vector2.ZERO
		for d: Dictionary in doors:
			c += d.c / doors.size()
		var out: Vector2 = -(doors[0]["in"] as Vector2)
		_floor = b.hosp.z
		_face(c, _floor, out)
		var ring := InteriorBuilder._ring(b)
		var q: int = doors[0].q
		var a := ring[q]
		var e := ring[(q + 1) % ring.size()]
		# How far the wall goes to the left and right.
		var right := Vector2(out.y, -out.x)
		var left_ := maxf(-(a - c).dot(right), -(e - c).dot(right))
		var right_ := maxf((a - c).dot(right), (e - c).dot(right))
		var half := minf(minf(left_, right_), 4.6 if use == "main" else 6.0)
		_court = doors[0].get("court", {})
		if not _court.is_empty():
			_build_court()
		if use == "side" or half < 1.0:
			detail(true)
			soft(-0.75, 0.75, 2.44, 2.54, 0.0, 0.85, 0.02, _of(_paint_, K.STEEL))
			detail(false)
			var name := String(b.hosp.name)
			if name != String(h.n) and use != "er":
				_name_plate(name, 2.92, minf(minf(left_, right_), 4.0) * 2.0 - 0.3)
			continue
		var deep := _depth(c, out, right, half, 4.8 if use == "main" else 8.0)
		if use == "main":
			_canopy_main(h, c, out, right, half, deep, shut)
		else:
			_canopy_er(h, c, out, right, half, deep, shut)


## The level place in front of a door that would be over a hole, with low walls at its sides and a slope down at its end.
func _build_court() -> void:
	var l: float = -_court.l
	var r: float = _court.r
	var deep: float = _court.deep
	box(l, r, _court.low, -0.04, 0.0, deep, PAVED, SIDES | TOP)
	bump(l, r, _court.low, -0.04, 0.0, deep)
	for x: float in [l, r - 0.22]:
		box(x, x + 0.22, -0.04, 0.80, 0.0, deep, PAVED, SIDES | TOP)
		bump(x, x + 0.22, -0.04, 0.80, 0.0, deep)
	var foot := float(_court.end) - 0.12
	var run := maxf(-foot * 5.0, 1.0)
	var p := [Vector3(l, -0.04, deep), Vector3(r, -0.04, deep), Vector3(r, foot, deep + run), Vector3(l, foot, deep + run)]
	_plain(p[0], p[1], p[2], p[3], Vector3(0, run, -foot).normalized(), PAVED)
	for f: int in [0, 1, 2, 0, 2, 3]:
		solid.append(at * (p[f] as Vector3))
	for x: float in [l, r]:
		_plain(Vector3(x, -0.04, deep), Vector3(x, foot, deep + run), Vector3(x, foot - 0.6, deep + run), Vector3(x, foot - 0.6, deep), Vector3(signf(x), 0, 0), PAVED)


## Height of what one stands on.
func _ground(p: Vector2) -> float:
	if not _court.is_empty():
		var q := at.affine_inverse() * Vector3(p.x, at.origin.y, p.y)
		if q.x > -float(_court.l) and q.x < float(_court.r) and q.z > 0.0 and q.z < float(_court.deep):
			return _floor - 0.04
	return MapTileBuilder.height_at(_land, p.x, p.y)


## A name over a door.
func _name_plate(text: String, y: float, w: float) -> void:
	if w < 1.4:
		return
	var size := clampf((w - 0.3) / (LETTER * text.length()), 0.10, 0.30)
	var half := minf(size * LETTER * text.length() * 0.5 + 0.2, w * 0.5)
	box(-half, half, y - size * 0.9, y + size * 0.9, 0.0, 0.06, _of(_paint_, K.STEEL), ALL & ~BACK)
	_letters(text, 0.0, y, 0.075, size, Color(0.97, 0.97, 0.95), half * 2.0 - 0.15)


## How far out from a wall a roof can go before there is another building.
func _depth(c: Vector2, out: Vector2, right: Vector2, half: float, most: float) -> float:
	var d := 1.4
	while d < most:
		for x: float in [-half, 0.0, half]:
			if InteriorBuilder._inside_other(_occ, c + right * x + out * (d + 1.0), -1):
				return d
		d += 0.6
	return most


func _posts(c: Vector2, out: Vector2, right: Vector2, spots: Array, y: float, stone: Color) -> void:
	for s: Vector2 in spots:
		var p := c + right * s.x + out * s.y
		if _on_road(_land, p, 0.25) or InteriorBuilder._inside_other(_occ, p, -1):
			continue
		var foot := _ground(p) - _floor - 0.25
		box(s.x - 0.30, s.x + 0.30, foot, 0.95, s.y - 0.30, s.y + 0.30, stone, ALL & ~BOTTOM)
		box(s.x - 0.17, s.x + 0.17, 0.95, y, s.y - 0.17, s.y + 0.17, CREAMY, SIDES)
		bump(s.x - 0.30, s.x + 0.30, foot, y, s.y - 0.30, s.y + 0.30)


func _stone(h: Dictionary) -> Color:
	return [Color(0.60, 0.56, 0.50, K.PAINT / 255.0), Color(0.52, 0.34, 0.27, K.PAINT / 255.0), Color(0.68, 0.65, 0.60, K.PAINT / 255.0)][int(h.i) % 3]


func _canopy_main(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, deep: float, shut: bool) -> void:
	var y := 3.10
	var top := y + 0.78
	var band := _of(_paint_, K.STEEL) if not shut else Color(0.50, 0.48, 0.45, K.STEEL / 255.0)
	box(-half, half, y, y + 0.10, 0.0, deep, CREAMY, BOTTOM)
	box(-half, half, y, top, 0.0, deep, band, SIDES & ~BACK | TOP)
	box(-half - 0.03, half + 0.03, y + 0.02, y + 0.10, 0.0, deep + 0.03, CREAMY, SIDES & ~BACK)
	if deep > 2.6:
		_posts(c, out, right, [Vector2(-half + 0.45, deep - 0.5), Vector2(half - 0.45, deep - 0.5)], y, _stone(h))
	bump(-half, half, y, top, 0.0, deep)
	var text := "MAIN ENTRANCE" if not shut else "CLOSED"
	_letters(text, 0.0, y + 0.44, deep + 0.05, minf(0.42, (half * 2.0 - 0.6) / (LETTER * text.length())), Color(0.97, 0.97, 0.95), half * 2.0 - 0.4)
	detail(true)
	if not shut:
		for x: float in [-half * 0.55, 0.0, half * 0.55]:
			for z: float in ([deep * 0.3, deep * 0.72] if deep > 2.6 else [deep * 0.5]):
				box(x - 0.16, x + 0.16, y - 0.012, y, z - 0.16, z + 0.16, Color(1.0, 0.97, 0.90, GLOWS), BOTTOM)
	detail(false)
	# A bench on one side of the doors, wheelchairs on the other.
	if half > 4.0 and deep > 2.0:
		for e: float in [-1.0, 1.0]:
			var p := c + right * e * (half - 0.9) + out * 0.7
			var g := _ground(p)
			if absf(g - _floor) > 0.4:
				continue
			var id := "o_waste_square" if e < 0.0 else "hp_wheelchair"
			var d := FurnitureCatalog.design(id)
			var size := FurnitureCatalog.size(rng, d)
			var keep := at
			make(d, size, {"hue": _paint_, "theme": int(h.i), "title": ""} if id.begins_with("hp_") else FurnitureCatalog.look(rng, d, "corporate"), Transform3D(Basis(right_v(right), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(p.x - right.x * size.x * 0.5 - out.x * size.z * 0.5, g, p.y - right.y * size.x * 0.5 - out.y * size.z * 0.5)), rng.randi())
			at = keep


static func right_v(right: Vector2) -> Vector3:
	return Vector3(right.x, 0, right.y)


## Where the ambulances stop.
func _canopy_er(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, deep: float, shut: bool) -> void:
	var y := 3.55
	var top := y + 1.05
	var red := SIGNAL if not shut else Color(0.50, 0.40, 0.37, K.PAINT / 255.0)
	box(-half, half, y, y + 0.10, 0.0, deep, CREAMY, BOTTOM)
	box(-half, half, y, top, 0.0, deep, red, SIDES & ~BACK | TOP)
	for yy: float in [y, top - 0.09]:
		box(-half - 0.04, half + 0.04, yy, yy + 0.09, 0.0, deep + 0.04, CREAMY, SIDES & ~BACK | BOTTOM)
	bump(-half, half, y, top, 0.0, deep)
	if deep > 2.6:
		var feet := [Vector2(-half + 0.4, deep - 0.5), Vector2(half - 0.4, deep - 0.5)]
		if deep > 6.0:
			feet.append_array([Vector2(-half + 0.4, deep * 0.42), Vector2(half - 0.4, deep * 0.42)])
		_posts(c, out, right, feet, y, _stone(h))
	var text := "EMERGENCY" if not shut else "CLOSED"
	var white := Color(1.0, 0.98, 0.95)
	_letters(text, 0.0, y + 0.53, deep + 0.05, minf(0.66, (half * 2.0 - 0.6) / (LETTER * text.length())), white, half * 2.0 - 0.4, 500.0)
	if deep > 5.0:
		for e: float in [-1.0, 1.0]:
			var keep := at
			at = at * Transform3D(Basis(Vector3.UP, PI * 0.5 * e), Vector3(e * half, 0, deep * 0.5))
			_letters(text, 0.0, y + 0.53, 0.05, minf(0.60, (deep - 0.8) / (LETTER * text.length())), white, deep - 0.5, 500.0)
			at = keep
	if shut:
		return
	detail(true)
	for x: float in [-half * 0.5, half * 0.5]:
		for z: float in ([deep * 0.25, deep * 0.75] if deep > 4.0 else [deep * 0.5]):
			box(x - 0.6, x + 0.6, y - 0.015, y, z - 0.09, z + 0.09, Color(0.95, 0.98, 1.0, GLOWS), BOTTOM)
	detail(false)
	# One is here right now.
	var side_ := 1.0 if rng.randf() < 0.5 else -1.0
	for spot: Vector2 in [Vector2(side_ * (half - 1.75), 5.1), Vector2(-side_ * (half - 1.75), 5.1), Vector2(side_ * (half + 2.2), 5.5), Vector2(-side_ * (half + 2.2), 5.5), Vector2(0.0, 11.5)]:
		if half < 5.4 and spot.y < 5.2 or deep < 7.5 and spot.y < 5.2:
			continue
		if _park_ambulance(c + right * spot.x + out * spot.y, out if rng.randf() < 0.6 else -out):
			break


# ------------------------------------------------------------------ an ambulance

func _park_ambulance(p: Vector2, nose: Vector2) -> bool:
	var lo := INF
	var hi := -INF
	for a: float in [-2.9, 0.0, 2.9]:
		for s: float in [-1.0, 1.0]:
			var o := p + nose * a + Vector2(-nose.y, nose.x) * s
			if not Rect2(3, 3, McFatface.TILE - 6, McFatface.TILE - 6).has_point(o) or InteriorBuilder._inside_other(_occ, o, -1):
				return false
			var g := _ground(o)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	if hi - lo > 0.7:
		return false
	var f := _ground(p + nose * 1.8)
	var r := _ground(p - nose * 1.8)
	_face(p, (f + r) * 0.5, nose)
	at = at * Transform3D(Basis(Vector3.RIGHT, -atan2(f - r, 3.6)), Vector3.ZERO)
	_ambulance()
	return true


## Its nose at z = 2.95. Orange stripe, stars of life, red lamps.
func _ambulance() -> void:
	var white := Color(0.93, 0.93, 0.92, K.STEEL / 255.0)
	var stripe := Color(0.90, 0.36, 0.08, K.PAINT / 255.0)
	var glass := Color(0.10, 0.12, 0.14, K.PAINT / 255.0)
	# The box in the back.
	soft(-1.12, 1.12, 0.52, 2.72, -2.95, 0.80, 0.07, white)
	# The cab: doors, a sloping windshield, the hood.
	soft(-0.98, 0.98, 0.48, 1.22, 0.78, 2.90, 0.10, white)
	_plain(Vector3(-0.88, 1.20, 2.02), Vector3(0.88, 1.20, 2.02), Vector3(0.80, 2.02, 1.42), Vector3(-0.80, 2.02, 1.42), Vector3(0, 0.6, 0.8), glass)
	box(-0.80, 0.80, 2.00, 2.08, 0.75, 1.44, white, ALL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(e, 0.1, 0).normalized()
		var a := Vector3(e * 0.95, 1.20, 0.80)
		var b := Vector3(e * 0.93, 1.20, 2.02)
		var d := Vector3(e * 0.82, 2.02, 1.42)
		var g := Vector3(e * 0.84, 2.02, 0.80)
		if e > 0.0:
			_plain(b, a, g, d, n, glass)
		else:
			_plain(a, b, d, g, n, glass)
		box(minf(e * 1.121, e * 1.135), maxf(e * 1.121, e * 1.135), 1.05, 1.32, -2.90, 0.74, stripe, ALL)
		box(minf(e * 0.981, e * 0.995), maxf(e * 0.981, e * 0.995), 0.92, 1.12, 0.84, 2.75, stripe, ALL)
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * e), Vector3(e * 1.137, 0, -1.3)), func():
			print_front(-0.36, 0.36, 1.62, 2.34, 0.004, print_of(K.HP_STAR))
			_letters("AMBULANCE", 0.0, 1.19, 0.012, 0.17, Color.WHITE, 2.4, 60.0))
		for z: float in [2.05, -1.95]:
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(e * 0.93 + 0.13, 0.40, z)), func():
				turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.40, 0.02), Vector2(0.40, 0.24), Vector2(0.24, 0.26), Vector2(0.0, 0.26)], 16, Color(0.07, 0.07, 0.07, K.PAINT / 255.0))
				turned(0.0, 0.0, [Vector2(0.0, -0.006), Vector2(0.21, -0.006), Vector2(0.21, 0.266), Vector2(0.0, 0.266)], 12, Color(0.66, 0.67, 0.68, K.STEEL / 255.0)))
		box(e * 0.80 - 0.12, e * 0.80 + 0.12, 0.82, 1.00, 2.87, 2.915, Color(1.0, 0.98, 0.92, GLOWS), ALL & ~BACK)
		box(e * 0.80 - 0.24, e * 0.80 + 0.24, 2.46, 2.62, 0.79, 0.86, Color(0.90, 0.08, 0.06, GLOWS), ALL & ~BACK)
		box(e * 0.86 - 0.16, e * 0.86 + 0.16, 2.44, 2.62, -3.00, -2.94, Color(0.90, 0.08, 0.06, GLOWS), ALL)
		box(e * 0.98 - 0.08, e * 0.98 + 0.08, 0.80, 1.02, -2.99, -2.94, Color(0.70, 0.05, 0.05, GLOWS), ALL)
	box(-0.62, 0.62, 2.08, 2.22, 0.98, 1.24, Color(0.92, 0.10, 0.08, GLOWS), ALL)
	box(-0.50, 0.50, 0.62, 0.90, 2.88, 2.92, Color(0.12, 0.12, 0.12, K.STEEL / 255.0), ALL & ~BACK)
	box(-1.0, 1.0, 0.38, 0.56, 2.80, 3.02, Color(0.72, 0.73, 0.74, K.STEEL / 255.0), ALL)
	box(-1.08, 1.08, 0.40, 0.54, -3.12, -2.86, Color(0.72, 0.73, 0.74, K.STEEL / 255.0), ALL)
	# The back doors.
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -2.95)), func():
		box(-0.86, 0.86, 1.05, 1.32, 0.0, 0.012, stripe, ALL & ~BACK)
		for e: float in [-1.0, 1.0]:
			box(e * 0.42 - 0.30, e * 0.42 + 0.30, 1.62, 2.22, 0.0, 0.014, glass, ALL & ~BACK)
		box(-0.012, 0.012, 0.62, 2.55, 0.0, 0.016, DARK_STEEL, ALL & ~BACK))
	_letters("AMBULANCE", 0.0, 2.36, 0.83, 0.15, Color(0.75, 0.08, 0.06), 1.6, 60.0)
	bump(-1.12, 1.12, 0.35, 2.72, -2.95, 0.80)
	bump(-0.98, 0.98, 0.35, 1.22, 0.80, 2.95)
	bump(-0.85, 0.85, 1.22, 2.08, 0.80, 1.60)


# ------------------------------------------------------------------ on the roof

func _roof(h: Dictionary, b: Dictionary) -> void:
	var w: Dictionary = b.hosp.w
	var top: float = b.t
	at = Transform3D.IDENTITY
	var plant := PackedVector2Array()
	if w.p is Array:
		for q in range(0, w.p.size() - 1, 2):
			plant.append(Hospital._local(_land, h, Vector2(w.p[q], w.p[q + 1])))
		_machine_room(plant, top, w.p[-1], int(h.i))
	var busy := [plant] if plant.size() > 2 else []
	# Air conditioners.
	var ring := InteriorBuilder._ring(b)
	var size := absf(InteriorBuilder._signed_area(ring))
	var box_ := Hospital._box(ring)
	var dir: Vector2 = b.hosp.dir
	for q in clampi(int(size / 420.0), 1 if size > 140.0 else 0, 4):
		for _try in 8:
			var p := box_.position + Vector2(rng.randf(), rng.randf()) * box_.size
			var ok := Geometry2D.is_point_in_polygon(p, ring) and not Geometry2D.is_point_in_polygon(p, plant)
			for e in ring.size():
				ok = ok and p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[e], ring[(e + 1) % ring.size()])) > 2.8
			for e in plant.size():
				ok = ok and p.distance_to(Geometry2D.get_closest_point_to_segment(p, plant[e], plant[(e + 1) % plant.size()])) > 2.4
			for pad: Array in h.get("pads", []):
				ok = ok and Hospital._local(_land, h, Vector2(pad[0], pad[1])).distance_to(p) > PAD * 1.5 + 2.0
			if not ok:
				continue
			_face(p, top, dir)
			var l := rng.randf_range(1.2, 2.2)
			box(-l, l, 0.0, 0.22, -0.9, 0.9, DARK_STEEL, SIDES)
			box(-l, l, 0.22, 1.65, -0.95, 0.95, GREY_METAL, ALL)
			box(-l * 0.6, l * 0.1, 0.45, 1.45, 0.95, 0.97, DARK_STEEL, FRONT)
			if rng.randf() < 0.5:
				turned(l * 0.4, 0.0, [Vector2(0.55, 1.65), Vector2(0.55, 1.85), Vector2(0.0, 1.85)], 12, DARK_STEEL)
			bump(-l, l, 0.0, 1.65, -0.95, 0.95)
			busy.append(_footprint(l, 0.95))
			break
	for pad: Array in h.get("pads", []):
		_face(Hospital._local(_land, h, Vector2(pad[0], pad[1])), top, dir)
		busy.append(_footprint(PAD, PAD))
	b.hosp["roof"] = busy              # no hatch there (RoofAccess)


func _footprint(x: float, z: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Vector3 in [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]:
		var p := at * c
		out.append(Vector2(p.x, p.z))
	return out


func _machine_room(plant: PackedVector2Array, top: float, high: float, n: int) -> void:
	if plant.size() < 3 or high < 0.6:
		return
	var area := InteriorBuilder._signed_area(plant)
	var col: Color = [Color(0.66, 0.68, 0.69, K.GALVANIZED / 255.0), Color(0.72, 0.69, 0.63, K.PAINT / 255.0), Color(0.56, 0.58, 0.60, K.STEEL / 255.0)][n % 3]
	for q in plant.size():
		var a := plant[q]
		var b := plant[(q + 1) % plant.size()]
		var e := b - a
		var l := e.length()
		if l < 0.05:
			continue
		var out := Vector2(e.y, -e.x) / l if area > 0.0 else Vector2(-e.y, e.x) / l
		var right := Vector2(out.y, -out.x)
		var p0 := a if (b - a).dot(right) > 0.0 else b
		var p1 := b if p0 == a else a
		quad(Vector3(p0.x, top - 0.1, p0.y), Vector3(p1.x, top - 0.1, p1.y), Vector3(p1.x, top + high, p1.y), Vector3(p0.x, top + high, p0.y), Vector3(out.x, 0, out.y), col,
			Vector2(0, 0), Vector2(l, 0), Vector2(l, high), Vector2(0, high))
		for f: Vector3 in [Vector3(p0.x, top, p0.y), Vector3(p1.x, top, p1.y), Vector3(p1.x, top + high, p1.y), Vector3(p0.x, top, p0.y), Vector3(p1.x, top + high, p1.y), Vector3(p0.x, top + high, p0.y)]:
			solid.append(f)
	var tri := Geometry2D.triangulate_polygon(plant)
	for q in range(0, tri.size(), 3):
		var p: Array = [0, 1, 2].map(func(k): return Vector3(plant[tri[q + k]].x, top + high, plant[tri[q + k]].y))
		if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).y < 0.0:
			p.reverse()
		quad(p[0], p[1], p[2], p[2], Vector3.UP, Color(0.46, 0.46, 0.45, K.PAINT / 255.0), Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z), Vector2(p[2].x, p[2].z))
		solid.append_array(PackedVector3Array(p))


# ------------------------------------------------------------------ helipads

func _pads(h: Dictionary, wings: Array) -> void:
	for pad: Array in h.get("pads", []):
		var p := Hospital._local(_land, h, Vector2(pad[0], pad[1]))
		if not Rect2(0, 0, McFatface.TILE, McFatface.TILE).has_point(p):
			continue
		var on := InteriorBuilder.neighbour_top(_occ, p, -1)
		var dir := Vector2.DOWN
		var y := on
		var low := -0.5
		if on == -INF:
			var lo := INF
			var hi := -INF
			for o: Vector2 in [Vector2.ZERO, Vector2(PAD, 0), Vector2(-PAD, 0), Vector2(0, PAD), Vector2(0, -PAD), Vector2(PAD, PAD), Vector2(-PAD, PAD), Vector2(PAD, -PAD), Vector2(-PAD, -PAD)]:
				if Rect2(0, 0, McFatface.TILE, McFatface.TILE).has_point(p + o):
					var g := MapTileBuilder.height_at(_land, p.x + o.x, p.y + o.y)
					lo = minf(lo, g)
					hi = maxf(hi, g)
			y = hi + 0.02
			low = lo - y - 0.3
		else:
			for bi: int in wings:
				if Geometry2D.is_point_in_polygon(p, InteriorBuilder._ring(_land.vec.buildings[bi])):
					dir = _land.vec.buildings[bi].hosp.dir
		_face(p, y, dir)
		_helipad(on != -INF, low, _is_shut(h))


func _helipad(on_roof: bool, low: float, shut: bool) -> void:
	var y := 0.9 if on_roof else 0.08
	var deck := Color(0.40, 0.41, 0.42, K.TERRAZZO / 255.0) if not on_roof else Color(0.34, 0.42, 0.38, K.PAINT / 255.0)
	box(-PAD, PAD, low if not on_roof else 0.45, y, -PAD, PAD, deck, ALL)
	bump(-PAD, PAD, low if not on_roof else 0.45, y, -PAD, PAD)
	var white := Color(0.92, 0.92, 0.90, K.PAINT / 255.0) if not shut else Color(0.60, 0.59, 0.56, K.PAINT / 255.0)
	var red := Color(0.78, 0.12, 0.10, K.PAINT / 255.0) if not shut else Color(0.52, 0.38, 0.35, K.PAINT / 255.0)
	if on_roof:
		for x: float in [-PAD * 0.8, 0.0, PAD * 0.8]:
			for z: float in [-PAD * 0.8, 0.0, PAD * 0.8]:
				box(x - 0.14, x + 0.14, 0.0, 0.45, z - 0.14, z + 0.14, DARK_STEEL, SIDES)
		# Steps up, and a net round it.
		for k in 4:
			box(-0.7, 0.7, 0.0, 0.225 * (k + 1), PAD + 0.28 * (3 - k), PAD + 0.28 * (4 - k), GREY_METAL, ALL & ~BOTTOM)
			bump(-0.7, 0.7, 0.0, 0.225 * (k + 1), PAD + 0.28 * (3 - k), PAD + 0.28 * (4 - k))
	var ring := func(r0: float, r1: float, c: Color) -> void:
		for q in 32:
			var a := TAU * q / 32.0
			var b := TAU * (q + 1) / 32.0
			_plain(Vector3(cos(a) * r0, y + 0.012, sin(a) * r0), Vector3(cos(b) * r0, y + 0.012, sin(b) * r0), Vector3(cos(b) * r1, y + 0.012, sin(b) * r1), Vector3(cos(a) * r1, y + 0.012, sin(a) * r1), Vector3.UP, c)
			_plain(Vector3(cos(b) * r0, y + 0.012, sin(b) * r0), Vector3(cos(a) * r0, y + 0.012, sin(a) * r0), Vector3(cos(a) * r1, y + 0.012, sin(a) * r1), Vector3(cos(b) * r1, y + 0.012, sin(b) * r1), Vector3.UP, c)
	ring.call(6.0, 6.45, white)
	# The white cross of a hospital's helipad, with a red H.
	flat(-1.35, 1.35, -4.6, 4.6, y + 0.014, white)
	flat(-4.6, 4.6, -1.35, 1.35, y + 0.015, white)
	flat(-1.0, -0.55, -1.7, 1.7, y + 0.030, red)
	flat(0.55, 1.0, -1.7, 1.7, y + 0.030, red)
	flat(-0.6, 0.6, -0.24, 0.24, y + 0.031, red)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			if absf(x) + absf(z) > 0.5:
				turned(x * (PAD - 0.25), z * (PAD - 0.25), [Vector2(0.09, y), Vector2(0.09, y + 0.10), Vector2(0.0, y + 0.16)], 8, Color(0.30, 0.95, 0.45, GLOWS) if not shut else DARK_STEEL)
	# A wind sock.
	var c := Vector3(PAD + (1.4 if not on_roof else -0.5), 0, -PAD + 0.6)
	rod(c + Vector3(0, minf(low, 0.0), 0), c + Vector3(0, 5.2, 0), 0.05, white, 8)
	for q in 4:
		var x0 := 0.1 + 0.5 * q
		rod(c + Vector3(x0, 5.05 - 0.10 * q, 0.16 * q), c + Vector3(x0 + 0.5, 4.95 - 0.10 * q, 0.16 * (q + 1)), 0.26 - 0.045 * q, Color(0.92, 0.42, 0.10, K.CLOTH / 255.0) if q % 2 == 0 else Color(0.93, 0.92, 0.90, K.CLOTH / 255.0), 10)
	bump(c.x - 0.08, c.x + 0.08, 0.0, 5.0, c.z - 0.08, c.z + 0.08)


# ------------------------------------------------------------------ by the road

## [[text, color of the letters, of the plate], ...]
func _sign_lines(h: Dictionary) -> Array:
	var lines := []
	if _is_shut(h):
		lines.append(["PERMANENTLY CLOSED", Color(0.95, 0.93, 0.90), Color(0.42, 0.16, 0.13, K.PAINT / 255.0)])
	elif h.er is Array:
		lines.append(["EMERGENCY", Color(1.0, 0.98, 0.95), SIGNAL])
	if LEVELS.has(String(h.t)):
		lines.append([LEVELS[String(h.t)], Color(0.14, 0.16, 0.20), CREAMY])
	elif KINDS.has(String(h.k)):
		lines.append([KINDS[String(h.k)], Color(0.14, 0.16, 0.20), CREAMY])
	if int(h.y) > 0 and lines.size() < 3:
		lines.append(["SINCE %d" % int(h.y), Color(0.14, 0.16, 0.20), CREAMY])
	return lines


func _sign_print(_h: Dictionary) -> int:
	return K.HP_H


func _road_sign(h: Dictionary) -> void:
	if not h.sign is Array:
		return
	var p := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	if not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	var shut := _is_shut(h)
	var y := _low(_land, p, 1.6)
	_face(p, y, Hospital._way(h.sign[2]))
	var half := 2.35
	var stone := _stone(h)
	var body := _of(_paint_, K.STEEL) if not shut else Color(0.48, 0.46, 0.43, K.STEEL / 255.0)
	box(-half - 0.25, half + 0.25, -0.6, 0.75, -0.42, 0.42, stone, ALL & ~BOTTOM)
	box(-half - 0.32, half + 0.32, 0.75, 0.85, -0.49, 0.49, CREAMY, ALL)
	bump(-half - 0.25, half + 0.25, -0.3, 0.85, -0.42, 0.42)
	var lines := _sign_lines(h)
	var plates := 0.52 * lines.size()
	var top := 0.85 + plates + 1.55
	box(-half, half, 0.85, top, -0.24, 0.24, body, ALL)
	box(-half - 0.10, half + 0.10, top, top + 0.12, -0.32, 0.32, CREAMY, ALL)
	bump(-half, half, 0.85, top + 0.12, -0.24, 0.24)
	var name := _lines(String(h.n)) if String(h.n).length() > 14 else [String(h.n)]
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		var yy := top - 0.78
		print_front(-half + 0.12, -half + 1.12, yy - 0.5, yy + 0.5, 0.245, print_of(_sign_print(h)))
		var room := half * 2.0 - 1.42
		var most := 0
		for l: String in name:
			most = maxi(most, l.length())
		var size := minf(0.34, room / (LETTER * most))
		for k in name.size():
			_letters(name[k], -half + 1.24 + room * 0.5, yy + (float(name.size() - 1) * 0.5 - k) * 0.52, 0.255, size, Color(0.98, 0.98, 0.96), room, 220.0)
		for k in lines.size():
			var y1 := 0.85 + plates - 0.52 * k - 0.04
			box(-half + 0.08, half - 0.08, y1 - 0.44, y1, 0.24, 0.262, lines[k][2], ALL & ~BACK)
			_letters(lines[k][0], 0.0, y1 - 0.22, 0.275, minf(0.26, (half * 2.0 - 0.5) / (LETTER * String(lines[k][0]).length())), lines[k][1], half * 2.0 - 0.4, 180.0)
		at = keep
