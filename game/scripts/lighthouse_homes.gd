class_name LighthouseHomes
extends LighthouseKit
## The houses of the keepers and the buildings for the fog signal that belong to a lighthouse, with their rooms and what is in
## them. "box" in data/lighthouses.json says where one stands, measured from the middle of the tower.

const STORY := 2.70
const WALL := 0.20
const SLAB := 0.18
const PAPERS := [Color(0.74, 0.72, 0.62, K.PAINT / 255.0), Color(0.62, 0.70, 0.66, K.PAINT / 255.0), Color(0.76, 0.66, 0.52, K.PAINT / 255.0), Color(0.66, 0.70, 0.76, K.PAINT / 255.0)]
const DOOR := 0.92
const CELL := 0.15                       ## how fine the ways through the rooms are looked at
const RUN := 3.55                        ## how long the stairs are, level

var _x0 := 0.0
var _x1 := 0.0
var _z0 := 0.0
var _z1 := 0.0
var _floors := 1
var _eave := 0.0
var _tight: Array[Rect2] = []            ## where no furniture may stand, on the floor being furnished
var _grid: AStarGrid2D                   ## where somebody can walk on that floor, and between which places it has to stay so
var _origin := Vector2.ZERO
var _goals := []
var _flights := []


func _house(h: Dictionary, t: Dictionary) -> void:
	var b: Array = h.box
	_x0 = b[0]
	_x1 = b[1]
	_z0 = b[2]
	_z1 = b[3]
	# (A tower inside stands out of the wall a little.)
	if h.at is String and h.at in ["in", "corner", "side"]:
		_z1 -= 0.09
		if h.at == "corner":
			_x0 += 0.09
	_floors = int(h.f)
	foot.append([_x0 - 0.3, _x1 + 0.3, _z0 - 0.3, _z1 + 0.3])
	var ruin: bool = h.get("ruin", 0)
	var half: bool = h.get("half", 0)
	_eave = FLOOR + (_floors - 1) * STORY + (1.15 if half else STORY)
	var out_c := color(h.c)
	var in_c: Color = PAPERS[hash(it.n) % PAPERS.size()] if not h.get("plain", 0) else WHITEWASH
	var trim := color("white") if h.c != "white" else _dim(color("white"), 0.82)
	if ruin:
		in_c = _dim(out_c, 0.85)
		trim = _dim(out_c, 0.9)
	var n := _sides(t)
	# What of the floors and roofs the tower takes.
	var shaft: Array = []
	var tr := float(t.r[0]) if t.k == "tower" else 0.0
	if h.at is String and h.at in ["mid", "in", "corner", "side"]:
		shaft = [ngon(n, lerpf(tr, float(t.r[1]), 0.2) - 0.12)]
	var holes := _wall_holes(h, tr, ruin)
	var flat: bool = h.get("flat", 0)
	var hip: bool = h.get("hip", 0)
	var ridge: String = h.get("ridge", "x")
	var twin: bool = h.get("twin", 0)
	var span := (_z1 - _z0) if ridge == "x" else (_x1 - _x0)
	var rise := _rise(h, span)
	if hip:
		rise = minf(_x1 - _x0, _z1 - _z0) * 0.5 * 0.55
	for side_: String in ["front", "back", "right", "left"]:
		var along_x := side_ in ["front", "back"]
		var a := _x0 if along_x else _z0
		var e := _x1 if along_x else _z1
		var under_gable: bool = not flat and not hip and not twin and not ruin and (ridge == "z") == along_x
		var flip := side_ in ["back", "right"]
		if flip:
			var keep := a
			a = -e
			e = -keep
		var place: Array = {"front": [0.0, _z1, 0.0], "back": [0.0, _z0, 180.0], "right": [_x1, 0.0, 90.0], "left": [_x0, 0.0, -90.0]}[side_]
		var own: Array = holes[side_].map(func(o):
			var u: float = -o.u if flip else o.u
			var made: Dictionary = o.duplicate()
			made.merge({"x0": u - o.w * 0.5, "x1": u + o.w * 0.5})
			return made)
		turn(place[0], 0.0, place[1], place[2], func():
			var shape := gabled(a, e, -0.3, _eave, rise) if under_gable else oblong(a, e, -0.3, _eave)
			if ruin:
				shape = PackedVector2Array([Vector2(a, -0.3), Vector2(e, -0.3), Vector2(e, _eave * 0.82), Vector2(lerpf(a, e, 0.45), _eave), Vector2(a, _eave * 0.93)])
			wall(shape, own, WALL, out_c, in_c, trim, h.c in ["wood", "brown"])
			for band: Array in h.get("bands", []):
				front(a, e, maxf(0.0, band[0] * _eave), band[1] * _eave, 0.006, color(band[2]))
			if h.has("upper"):
				panel(gabled(a, e, FLOOR + STORY - 0.1, _eave, rise) if under_gable else oblong(a, e, FLOOR + STORY - 0.1, _eave), own, 0.008, true, color(h.upper))
			if own.any(func(o): return o.y0 <= FLOOR):
				for o: Dictionary in own:
					if ruin and o.y0 <= FLOOR:
						inside(Transform3D(Basis.IDENTITY, Vector3((o.x0 + o.x1) * 0.5, 0.0, 0.0)), func(): _steps(-0.75, 0.75, FLOOR, 0.0, 0.0, CEMENT))
					elif o.has("door"):
						inside(Transform3D(Basis.IDENTITY, Vector3((o.x0 + o.x1) * 0.5, 0.0, 0.0)), func(): _doorstep(h, trim)))
		for o: Dictionary in holes[side_]:
			if o.has("door") or ruin and o.y0 <= FLOOR and Vector2(o.u, 0.0).length() > 0.1:
				walks.append({"front": Vector2(o.u, _z1 + 1.1), "back": Vector2(o.u, _z0 - 1.1), "right": Vector2(_x1 + 1.1, o.u), "left": Vector2(_x0 - 1.1, o.u)}[side_])
	box(_x0 - 0.03, _x1 + 0.03, -DEEP, 0.12, _z0 - 0.03, _z1 + 0.03, color("stone") if not it.has("base") else color("concrete"), SIDES)
	if h.at is float:
		_passage(h, t, tr, trim, in_c)
	var all := rect(_x0 + 0.02, _x1 - 0.02, _z0 + 0.02, _z1 - 0.02)
	indoor(func(): level_plate(all, shaft, FLOOR, WOOD_FLOOR if not h.get("plain", 0) else CEMENT))
	firm(Array(all).map(func(p): return Vector3(p.x, FLOOR, p.y)))
	if ruin:
		_rubble()
		return
	var wells := _floors_and_stairs(h, all, shaft, in_c)
	if flat:
		_flat_roof(h, all, shaft)
	else:
		var planes := []
		if twin:
			var m := (_x0 + _x1) * 0.5
			planes = _gable_planes(_x0, m, _z0, _z1, "z", (m - _x0) * 0.5 * 0.95, 0.0) + _gable_planes(m, _x1, _z0, _z1, "z", (_x1 - m) * 0.5 * 0.95, 0.0)
			for e: Array in [[_x0, m], [m, _x1]]:
				for s: float in [1.0, -1.0]:
					turn(0.0, 0.0, _z1 if s > 0.0 else _z0, 0.0 if s > 0.0 else 180.0, func():
						panel(PackedVector2Array([Vector2(e[0] * s, _eave), Vector2(e[1] * s, _eave), Vector2((e[0] + e[1]) * 0.5 * s, _eave + (m - _x0) * 0.5 * 0.95)]), [], 0.0, true, out_c))
		elif hip:
			planes = _hip_planes(rise)
		else:
			planes = _gable_planes(_x0, _x1, _z0, _z1, ridge, rise, 0.38)
		_roof(planes, shaft, color(h.roof), in_c if half else color("wood"))
		if not half:
			indoor(func(): level_plate(all, shaft, _eave - 0.02, WHITEWASH, false))
		if h.get("stepped", 0):
			_steps_on_gables(ridge, rise, out_c)
		if not h.get("plain", 0):
			_chimney(ridge, rise, hip)
		if h.get("castle", 0):
			_battlements(out_c)
	for q in _floors:
		_furnish(h, t, q, wells, tr)


func _sides(t: Dictionary) -> int:
	if t.k != "tower":
		return 8
	return round_sides(t)


## Where the doors and windows are, for each wall: {"u": along it, "w", "y0", "y1", ...}.
func _wall_holes(h: Dictionary, tr: float, ruin: bool) -> Dictionary:
	var out_ := {"front": [], "back": [], "left": [], "right": []}
	var plain_: bool = h.get("plain", 0)
	var where: Variant = h.at
	var to_tower := {}
	# (A number says how long the passage is, a word where the tower stands.)
	var word: String = where if where is String else ""
	if word in ["", "front"]:
		to_tower = {"side": "front", "u": 0.0}
	elif word == "side":
		to_tower = {"side": "left", "u": 0.0}
	if not to_tower.is_empty():
		out_[to_tower.side].append({"u": to_tower.u, "w": 1.0, "y0": FLOOR, "y1": FLOOR + 2.0, "open": true})
	var mid_z := (_z0 + _z1) * 0.5
	var mid_x := (_x0 + _x1) * 0.5
	var doors_ := [{"side": "right", "u": lerpf(_z0, _z1, 0.70)}]
	if word == "mid":
		doors_ = [{"side": "front", "u": mid_x + (_x1 - mid_x) * 0.45}, {"side": "back", "u": mid_x + (_x1 - mid_x) * 0.2}]
	elif _x1 - _x0 > 6.0:
		doors_.append({"side": "back", "u": mid_x + (_x1 - mid_x) * 0.35})
	for d: Dictionary in doors_:
		out_[d.side].append({"u": d.u, "w": DOOR, "y0": FLOOR, "y1": FLOOR + 2.05, "door": "steel" if plain_ else "panel", "in": true})
	if ruin:
		for d: Array in out_.values():
			for o: Dictionary in d:
				o.erase("door")
				o["open"] = true
	for side_: String in out_:
		var along_x := side_ in ["front", "back"]
		var a := (_x0 if along_x else _z0) + 0.9
		var e := (_x1 if along_x else _z1) - 0.9
		var many := maxi(1, floori((e - a) / 2.5) + (1 if e - a > 1.0 else 0))
		for q in _floors:
			var top := q == _floors - 1
			if top and h.get("half", 0) and (h.get("ridge", "x") == "z") != along_x:
				continue
			for w in many:
				var u := lerpf(a, e, (w + 0.5) / many)
				var o := {"u": u, "w": 0.86, "y0": FLOOR + q * STORY + 0.85, "y1": FLOOR + q * STORY + 2.15, "bars": 2}
				if plain_:
					o.y0 += 0.35
				if ruin:
					o["open"] = true
				# Not behind the tower, nor where a door is, nor over the stairs.
				if side_ == "front" and where is String and where != "mid" and absf(u - (0.0)) < tr + 0.55:
					continue
				if side_ == "front" and where is float and absf(u) < tr + 0.55 and float(where) < 2.0:
					continue
				if side_ == "left" and where is String and where in ["corner", "side"] and absf(u) < tr + 0.55:
					continue
				if q == 0 and out_[side_].any(func(p): return (p.has("door") or p.has("open") and not ruin) and absf(p.u - u) < 1.1):
					continue
				if _floors > 1 and side_ == "left" and not ruin or _floors > 2 and side_ == "right" and q > 0:
					continue
				out_[side_].append(o)
	return out_


## A little roof over a door, and the steps before it.
func _doorstep(h: Dictionary, trim: Color) -> void:
	_steps(-0.75, 0.75, FLOOR, 0.0, 0.0, CEMENT)
	detail(true)
	if not h.get("plain", 0):
		var y := FLOOR + 2.32
		quad(Vector3(-0.75, y, 0.85), Vector3(0.75, y, 0.85), Vector3(0.75, y + 0.42, 0.0), Vector3(-0.75, y + 0.42, 0.0), Vector3(0, 2, 1).normalized(), color(h.roof if h.roof != "white" else "gray"), Vector2.ZERO, Vector2(1.5, 0), Vector2(1.5, 0.95), Vector2(0, 0.95))
		quad(Vector3(-0.75, y - 0.03, 0.85), Vector3(0.75, y - 0.03, 0.85), Vector3(0.75, y + 0.39, 0.0), Vector3(-0.75, y + 0.39, 0.0), Vector3(0, -2, -1).normalized(), trim, Vector2.ZERO, Vector2(1.5, 0), Vector2(1.5, 0.95), Vector2(0, 0.95))
		for x: float in [-0.62, 0.62]:
			beam(Vector3(x, y - 0.55, 0.02), Vector3(x, y + 0.02, 0.75), 0.06, 0.06, trim)
	detail(false)


func _rubble() -> void:
	var c := color(it.house.c)
	for q in 26:
		var x := rng.randf_range(_x0 + 0.5, _x1 - 0.5)
		var z := rng.randf_range(_z0 + 0.5, _z1 - 0.5)
		var s := rng.randf_range(0.12, 0.38)
		if Vector2(x, z).length() < float(it.tower.r[0]) + 1.6:
			continue
		turn(x, FLOOR, z, rng.randf() * 360.0, func(): box(-s, s, -0.05, s * 0.6, -s * 0.6, s * 0.6, _dim(c, rng.randf_range(0.7, 1.0))))
	for q in 4:
		var x := rng.randf_range(_x0 + 1.0, _x1 - 1.0)
		var z := rng.randf_range(_z0 + 0.6, _z0 + 2.2)
		beam(Vector3(x, FLOOR + 0.05, z), Vector3(x + rng.randf_range(-2.0, 2.0), FLOOR + rng.randf_range(0.1, 1.2), z + 1.6), 0.16, 0.16, CHAR)


# ------------------------------------------------------------------ floors, stairs, roofs

## The upper floors with the stairs up to them. Returns for every floor the places on it that belong to stairs: Rect2s.
func _floors_and_stairs(h: Dictionary, all: PackedVector2Array, shaft: Array, in_c: Color) -> Array:
	var wells := []
	_flights = []
	for q in _floors:
		wells.append([])
	var wood := Color(0.45, 0.32, 0.20, K.PLANKS / 255.0)
	for q in range(1, _floors):
		var y0 := FLOOR + (q - 1) * STORY
		var y1 := y0 + STORY
		var stacked: bool = h.at is String and h.at == "mid"
		var left: bool = q % 2 == 1 or stacked          # (round a tower in the middle one gets only on one side)
		var a := _x0 + WALL + 0.02 if left else _x1 - WALL - 0.97
		if h.get("half", 0) and q == _floors - 1 and h.get("ridge", "x") == "z":
			a += 0.40 if left else -0.40          # (away from where the roof comes down)
		var b := a + 0.95
		var z0 := _z0 + WALL + 1.05
		var z1 := z0 + RUN
		var well := rect(a, b, z0 + 0.55, z1)
		wells[q - 1].append(Rect2(a - 0.1, z0 - 0.9, 1.05, RUN + 0.95))
		wells[q].append(Rect2(a - 0.1, z0 + 0.4, 1.1, RUN + 0.65))
		_flights.append({"q": q - 1, "rect": Rect2(a, z0 - 0.04, 0.95, RUN + 0.04), "end": Vector2(a + 0.475, z0 - 0.56)})
		_flights.append({"q": q, "rect": Rect2(a, z0 + 0.5, 0.95, RUN - 0.5), "end": Vector2(a + 0.475, z1 + 0.56)})
		var gaps := shaft + [well]
		indoor(func():
			level_plate(all, gaps, y1, WOOD_FLOOR, true, true)
			level_plate(all, gaps, y1 - SLAB, WHITEWASH, false)
			prism(well, y1 - SLAB, y1, WHITEWASH, false, true)
			var steps := 15
			for s in steps:
				var y := y0 + STORY * (s + 1) / steps
				var z := z0 + RUN * s / steps
				box(a, b, y - 0.04, y, z - 0.02, z + RUN / steps, wood, ALL)
				box(a, b, y - STORY / steps, y - 0.04, z, z + 0.02, WHITEWASH, FRONT | BACK)
			for x: float in [a + 0.03, b - 0.03]:
				beam(Vector3(x, y0, z0 - 0.08), Vector3(x, y1 - 0.10, z1), 0.05, 0.24, wood)
			var open := b if left else a
			var top := y1 - 0.02
			railing([Vector3(open, y0 + STORY * 0.10, z0 + RUN * 0.03), Vector3(open, y0 + STORY * 0.52, z0 + RUN * 0.52)], wood)
			var rail := [Vector3(a if left else b, top, z0 + 0.52), Vector3(open, top, z0 + 0.52), Vector3(open, top, z1 - 0.02)]
			# (Where the next stairs start right over these, their foot is there.)
			railing(rail.slice(1) if stacked and q < _floors - 1 else rail, wood))
		if not plain:
			var foot_ := 0.24
			firm([Vector3(a, y0, z0 - foot_), Vector3(b, y0, z0 - foot_), Vector3(b, y1, z1 - foot_), Vector3(a, y1, z1 - foot_)])
			firm([Vector3(a, y1, z1 - foot_), Vector3(b, y1, z1 - foot_), Vector3(b, y1, z1 + 0.02), Vector3(a, y1, z1 + 0.02)])
	return wells


## Each plane: {"shape": seen from above, "y": its height at a place}.
func _gable_planes(x0: float, x1: float, z0: float, z1: float, ridge: String, rise: float, over: float) -> Array:
	var y := _eave
	if ridge == "x":
		var m := (z0 + z1) * 0.5
		var k := rise / (m - z0)
		return [{"shape": rect(x0 - over, x1 + over, z0 - over, m), "y": func(p: Vector2) -> float: return y + (p.y - z0) * k},
			{"shape": rect(x0 - over, x1 + over, m, z1 + over), "y": func(p: Vector2) -> float: return y + (z1 - p.y) * k}]
	var m := (x0 + x1) * 0.5
	var k := rise / (m - x0)
	return [{"shape": rect(x0 - over, m, z0 - over, z1 + over), "y": func(p: Vector2) -> float: return y + (p.x - x0) * k},
		{"shape": rect(m, x1 + over, z0 - over, z1 + over), "y": func(p: Vector2) -> float: return y + (x1 - p.x) * k}]


func _hip_planes(rise: float) -> Array:
	var o := 0.42
	var a := Vector2(_x0 - o, _z0 - o)
	var b := Vector2(_x1 + o, _z1 + o)
	var w := b - a
	var r := minf(w.x, w.y) * 0.5
	var p := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	var s := [a + Vector2(r, r), b - Vector2(r, r)] if w.x >= w.y else [a + Vector2(r, r), b - Vector2(r, r)]
	var k := rise / r
	var y := _eave - o * k * 0.3
	var wide := w.x >= w.y
	return [{"shape": PackedVector2Array([p[0], p[1], s[1], s[0]] if wide else [p[0], p[1], s[0]]), "y": func(q: Vector2) -> float: return y + (q.y - a.y) * k},
		{"shape": PackedVector2Array([p[1], p[2], s[1]] if wide else [p[1], p[2], s[1], s[0]]), "y": func(q: Vector2) -> float: return y + (b.x - q.x) * k},
		{"shape": PackedVector2Array([p[2], p[3], s[0], s[1]] if wide else [p[2], p[3], s[1]]), "y": func(q: Vector2) -> float: return y + (b.y - q.y) * k},
		{"shape": PackedVector2Array([p[3], p[0], s[0]] if wide else [p[3], p[0], s[0], s[1]]), "y": func(q: Vector2) -> float: return y + (q.x - a.x) * k}]


func _roof(planes: Array, shaft: Array, col: Color, under: Color) -> void:
	var thick := 0.10
	for e: Dictionary in planes:
		var y: Callable = e.y
		level_plate(e.shape, shaft, func(p: Vector2) -> float: return y.call(p) + thick, col, true, true)
		level_plate(e.shape, shaft, y, under, false)
		var shape: PackedVector2Array = e.shape
		for q in shape.size():
			var a := shape[q]
			var b := shape[(q + 1) % shape.size()]
			var m := (a + b) * 0.5
			if m.x > _x0 - 0.2 and m.x < _x1 + 0.2 and m.y > _z0 - 0.2 and m.y < _z1 + 0.2:
				continue
			var n := Vector3((b - a).y, 0, -(b - a).x).normalized()
			if n.dot(Vector3(m.x - (_x0 + _x1) * 0.5, 0, m.y - (_z0 + _z1) * 0.5)) < 0.0:
				n = -n
			quad(Vector3(a.x, y.call(a) - 0.06, a.y), Vector3(b.x, y.call(b) - 0.06, b.y), Vector3(b.x, y.call(b) + thick, b.y), Vector3(a.x, y.call(a) + thick, a.y), n, color("white"), Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.16), Vector2(0, 0.16))


## How high a gable is over the eaves. Never through the gallery of the tower that stands in it.
func _rise(h: Dictionary, span: float) -> float:
	var rise := span * 0.5 * (1.12 if h.get("gothic", 0) else 0.95 if h.get("half", 0) else 0.68)
	if h.at is String and h.at in ["in", "front"]:
		rise = minf(rise, float(it.tower.h) - (1.2 if it.tower.get("bare", 0) else LANTERN + HEAD) - 0.2 - _eave)
	return rise


func _flat_roof(h: Dictionary, all: PackedVector2Array, shaft: Array) -> void:
	var c := color(h.roof)
	var shape := rect(_x0 - 0.12, _x1 + 0.12, _z0 - 0.12, _z1 + 0.12)
	level_plate(shape, shaft, _eave + 0.10, _dim(CEMENT, 0.95), true, true)
	indoor(func(): level_plate(all, shaft, _eave - 0.10, WHITEWASH, false))
	level_plate(shape, [all] + shaft, _eave - 0.10, c, false)
	prism(shape, _eave - 0.10, _eave + 0.16, c, false)
	railing(Array(rect(_x0, _x1, _z0, _z1)).map(func(p): return Vector3(p.x, _eave + 0.10, p.y)), GALVANIZED, true)


func _chimney(ridge: String, rise: float, hip: bool) -> void:
	var x := lerpf(_x0, _x1, 0.78 if ridge == "x" and not hip else 0.55 if ridge == "x" else 0.62)
	var z := lerpf(_z0, _z1, 0.38 if ridge == "x" else 0.24)
	var y1 := _eave + rise + 0.75
	var c := color("brick")
	# (It starts at the roof: under it are the rooms of the attic.)
	var in_ := minf(z - 0.24 - _z0, _z1 - z - 0.24) / (_z1 - _z0) if ridge == "x" else minf(x - 0.3 - _x0, _x1 - x - 0.3) / (_x1 - _x0)
	var y0 := _eave + (0.1 if hip else rise * 2.0 * in_ + 0.02)
	box(x - 0.30, x + 0.30, y0, y1, z - 0.24, z + 0.24, c, SIDES | TOP)
	box(x - 0.36, x + 0.36, y1 - 0.18, y1 - 0.02, z - 0.30, z + 0.30, _dim(c, 0.9))
	bump(x - 0.3, x + 0.3, y0, y1, z - 0.24, z + 0.24)


func _steps_on_gables(ridge: String, rise: float, c: Color) -> void:
	for s in 6:
		for side_: float in [-1.0, 1.0]:
			var f := (s + 0.5) / 6.0
			for e: float in [0.0, 1.0]:
				if ridge == "z":
					var x := lerpf((_x0 + _x1) * 0.5, _x1 if side_ > 0.0 else _x0, f)
					var w := (_x1 - _x0) / 12.0
					var z := _z0 + 0.12 if e == 0.0 else _z1 - 0.12
					box(x - w * 0.5, x + w * 0.5, _eave + rise * (1.0 - f) - 0.5, _eave + rise * (1.0 - f) + 0.55, z - 0.14, z + 0.14, c)


func _battlements(c: Color) -> void:
	for x in range(0, int(_x1 - _x0), 2):
		for z: float in [_z1 + 0.30]:
			box(_x0 + x + 0.3, _x0 + x + 1.2, _eave + 0.1, _eave + 0.75, z - 0.12, z + 0.12, c)


## From the tower to the house.
func _passage(h: Dictionary, t: Dictionary, tr: float, trim: Color, in_c: Color) -> void:
	var from := -tr if t.k == "tower" else -float(t.get("column", tr))
	var z1 := from + 0.25
	var z0 := _z1
	var half := 0.72
	var c := color(h.c)
	var high := FLOOR + 2.25
	var long := z1 - z0
	for s: float in [-1.0, 1.0]:
		turn(half * s, 0.0, 0.0, 90.0 * s, func():
			var a := -z1 if s > 0.0 else z0
			var holes := []
			if long > 1.6:
				var m := a + long * 0.5
				holes.append({"x0": m - 0.35, "x1": m + 0.35, "y0": FLOOR + 0.95, "y1": FLOOR + 1.9})
			wall(oblong(a, a + long, -0.3, high), holes, 0.12, c, in_c, trim))
	foot.append([-half - 0.2, half + 0.2, z0, z1])
	var floor_ := rect(-half, half, z0 - WALL, z1)
	indoor(func():
		level_plate(floor_, [], FLOOR + 0.004, WOOD_FLOOR)
		level_plate(floor_, [], high, in_c, false))
	firm(Array(floor_).map(func(p): return Vector3(p.x, FLOOR, p.y)))
	var o := 0.15
	for s: float in [-1.0, 1.0]:
		var p := [Vector3(s * (half + o), high - 0.05, z0), Vector3(s * (half + o), high - 0.05, z1), Vector3(0, high + 0.55, z1), Vector3(0, high + 0.55, z0)]
		quad(p[0], p[1], p[2], p[3], Vector3(s * 0.6, 0.8, 0).normalized(), color(h.roof), Vector2.ZERO, Vector2(long, 0), Vector2(long, 1), Vector2(0, 1))
		quad(p[0], p[1], p[2], p[3], -Vector3(s * 0.6, 0.8, 0).normalized(), trim, Vector2.ZERO, Vector2(long, 0), Vector2(long, 1), Vector2(0, 1))
		firm(p)


# ------------------------------------------------------------------ rooms

const KITCHEN := ["stove_gas", "base_sink", "hoosier", "fridge_old", "jelly_cupboard", "farm_hutch", "crate_wood"]
const PARLOR := ["sofa_2", "secretary", "bookcase_glass", "tall_clock", "armchair", "sideboard", "steamer_trunk", "record_cabinet"]
const BEDROOM := ["bed_queen", "wardrobe_2", "dresser_mirror", "nightstand_2", "blanket_chest", "chest_4", "armchair"]
const BUNKS := ["bed_twin", "locker_3", "bed_twin", "footlocker", "nightstand_open", "desk_single", "bookcase_low", "chair"]
const MESS := ["stove_gas", "base_sink", "fridge_old", "pantry_2", "steel_shelves", "desk_roll", "sofa_2", "file_4"]
const ENGINES := ["workbench", "tool_tower", "steel_shelves", "barrel", "barrel", "locker_3", "parts_drawers", "crate_wood", "toolbox"]
const STUDY := ["desk_roll", "bookcase_glass", "armchair", "file_4", "steamer_trunk", "sideboard", "bookcase_low"]
const PANTRY := ["pantry_2", "steel_shelves", "jelly_cupboard", "barrel", "crate_wood", "workbench", "steel_shelves", "crate_wood"]
const BATHROOM := ["toilet", "tub_claw", "pedestal_sink"]
const PICTURES := ["picture_wide", "clock", "picture_small", "mirror"]


func _furnish(h: Dictionary, t: Dictionary, q: int, wells: Array, tr: float) -> void:
	if plain:
		return
	var y := FLOOR + q * STORY
	_tight = []
	for r: Rect2 in wells[q]:
		_tight.append(r)
	var x0 := _x0 + WALL
	var x1 := _x1 - WALL
	var z0 := _z0 + WALL
	var z1 := _z1 - WALL
	var where: Variant = h.at
	if where is String and where != "front":
		_tight.append(Rect2(-tr, -tr, tr * 2.0, tr * 2.0).grow(0.05))
	var holes := _wall_holes(h, tr, false)
	for side_: String in holes:
		for o: Dictionary in holes[side_]:
			if q == 0 and (o.has("door") or o.has("open")):
				var p: Vector2 = {"front": Vector2(o.u, z1), "back": Vector2(o.u, z0), "right": Vector2(x1, o.u), "left": Vector2(x0, o.u)}[side_]
				_tight.append(Rect2(p, Vector2.ZERO).grow(1.15 if o.has("door") else 0.95))
	if q == 0 and where is String:
		# The door of the tower.
		var p: Vector2 = {"mid": Vector2(0.0, tr), "in": Vector2(0.0, -tr), "corner": Vector2(0.0, -tr)}.get(where, Vector2(1e6, 0.0))
		_tight.append(Rect2(p, Vector2.ZERO).grow(1.0))
	_plan_ways(h, tr, q, holes, Rect2(x0, z0, x1 - x0, z1 - z0))
	var works: bool = h.get("plain", 0)
	var rooms := [[Rect2(x0, z0, x1 - x0, z1 - z0), "engines" if works else "all"]]
	var split: bool = (z1 - z0) > 6.4 and not works and not (where is String and where == "mid")
	if split:
		var zp := lerpf(z0, z1, 0.46)
		if where is String and where in ["in", "corner", "side"]:
			zp = minf(zp, -tr - 1.35)
		if zp - z0 < 2.2:
			split = false
		else:
			_divide(x0, x1, zp, y, q, h)
			rooms = [[Rect2(x0, z0, x1 - x0, zp - 0.06 - z0), "kitchen" if q == 0 else "bedroom"], [Rect2(x0, zp + 0.06, x1 - x0, z1 - zp - 0.06), "parlor" if q == 0 else "bedroom"]]
			for n in [1, 0]:
				var parts := _part_room(rooms[n][0], y, h, q, holes)
				if parts.size() > 1:
					rooms.insert(n + 1, [parts[1], ("study" if n == 1 else "pantry") if q == 0 else "bedroom"])
					rooms[n][0] = parts[0]
	_keep_ways()
	if not split and not works:
		rooms[0][1] = "mess" if q == 0 else "bunks"
	indoor(func():
		for r: Array in rooms:
			var area: Rect2 = r[0]
			var list: Array = {"kitchen": KITCHEN, "parlor": PARLOR, "bedroom": BEDROOM, "bunks": BUNKS + BATHROOM, "mess": MESS, "engines": ENGINES, "study": STUDY, "pantry": PANTRY}[r[1]]
			if works:
				_compressor(area, y)
			elif r[1] in ["kitchen", "mess"]:
				_eat_at(area, y)
			elif r[1] == "parlor":
				_carpet(area, y)
			var wanted := list.duplicate()
			if r[1] == "bedroom" and r == rooms[0]:
				wanted.append_array(BATHROOM)
			for id: String in wanted:
				if FurnitureCatalog.has(id):
					_against_wall(id, area, y, h, q, holes)
			for id: String in PICTURES:
				if not works:
					_on_wall(id, area, y, holes, q)
			if not h_low(q):
				_bulb(area.get_center().x, y + STORY - SLAB, area.get_center().y))


## A wall across the house with an open doorway beside the middle.
func _divide(x0: float, x1: float, z: float, y: float, q: int, h: Dictionary) -> void:
	var mid := lerpf(x0, x1, 0.55)
	var from := x0
	for r: Rect2 in _tight.duplicate():
		if r.position.y < z and r.end.y > z and r.position.x < x0 + 0.5:
			from = maxf(from, r.end.x - 0.02)          # (the stairs run past it)
		if r.position.y < z and r.end.y > z and r.end.x > x1 - 0.5:
			x1 = minf(x1, r.position.x + 0.02)
	mid = clampf(mid, from + 0.9, x1 - 0.9)
	var high := y + STORY - (SLAB if q < _floors - 1 else 0.02)
	var c: Color = PAPERS[(hash(it.n) + 1) % PAPERS.size()]
	var shape := oblong(from, x1, y, high)
	if h.get("half", 0) and q == _floors - 1:
		# Under the slopes of the roof.
		var ridge: String = h.get("ridge", "x")
		var rise := _rise(h, (_z1 - _z0) if ridge == "x" else (_x1 - _x0))
		if ridge == "z":
			var m := (_x0 + _x1) * 0.5
			var k := rise / (m - _x0)
			var up := func(x: float) -> float: return _eave + minf(x - _x0, _x1 - x) * k
			shape = PackedVector2Array([Vector2(from, y), Vector2(x1, y), Vector2(x1, up.call(x1)), Vector2(clampf(m, from, x1), up.call(clampf(m, from, x1))), Vector2(from, up.call(from))])
		else:
			var up := _eave + minf(z - _z0, _z1 - z) * rise / ((_z1 - _z0) * 0.5)
			shape = oblong(from, x1, y, up)
	var hole := [{"x0": mid - 0.48, "x1": mid + 0.48, "y0": y, "y1": y + 2.02}]
	indoor(func():
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), func():
			panel(shape, hole, 0.05, true, c)
			panel(shape, hole, -0.05, false, c)
			for s: float in [-1.0, 1.0]:
				box(mid + s * 0.52 - 0.05, mid + s * 0.52 + 0.05, y, y + 2.10, -0.07, 0.07, WHITEWASH, ALL, true)
			box(mid - 0.57, mid + 0.57, y + 2.02, y + 2.12, -0.07, 0.07, WHITEWASH)
			if from > x0 + 0.1:
				box(from - 0.03, from + 0.03, y, minf(high, shape[-1].y), -0.055, 0.055, c, ALL, true)
			for part: PackedVector2Array in _cut(shape, hole):
				for e: float in [-0.05, 0.05]:
					firm(Array(part).map(func(p): return Vector3(p.x, p.y, e)))))
	_tight.append(Rect2(mid - 0.55, z - 1.0, 1.1, 2.0))
	_shut(Rect2(from, z - 0.07, mid - 0.48 - from, 0.14))
	_shut(Rect2(mid + 0.48, z - 0.07, x1 - mid - 0.48, 0.14))
	_goals.append_array([Vector2(mid, z - 0.6), Vector2(mid, z + 0.6)])


## A long room becomes two: a wall across it with a doorway, where no window, door or stairs are. Returns the rooms.
func _part_room(area: Rect2, y: float, h: Dictionary, q: int, holes: Dictionary) -> Array:
	if area.size.x < 9.4 or h_low(q) or area.size.y < 2.6:
		return [area]
	var outer: String = "back" if area.position.y < _z0 + 0.5 else "front"
	for share: float in [0.5, 0.55, 0.45, 0.6, 0.4, 0.65, 0.35, 0.7, 0.3]:
		var x := lerpf(area.position.x, area.end.x, share)
		var strip := Rect2(x - 0.12, area.position.y, 0.24, area.size.y)
		if holes[outer].any(func(o): return absf(o.u - x) < o.w * 0.5 + 0.2) or _tight.any(func(r: Rect2): return r.intersects(strip)):
			continue
		var mid := area.get_center().y
		var a := area.position.y
		var b := area.end.y
		var linked := _linked()
		var was := _shut(Rect2(x - 0.07, a, 0.14, mid - 0.48 - a)) + _shut(Rect2(x - 0.07, mid + 0.48, 0.14, b - mid - 0.48))
		_goals.append_array([Vector2(x - 0.6, mid), Vector2(x + 0.6, mid)])
		if _linked() < linked + 2:
			_goals.resize(_goals.size() - 2)
			for cell in was:
				_grid.set_point_solid(cell, false)
			continue
		_tight.append(Rect2(x - 1.0, mid - 0.55, 2.0, 1.1))
		var c: Color = PAPERS[(hash(it.n) + 2) % PAPERS.size()]
		indoor(func():
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.0, 0.0)), func():
				# (Its x runs towards the back.)
				var hole := [{"x0": -mid - 0.48, "x1": -mid + 0.48, "y0": y, "y1": y + 2.02}]
				var shape := oblong(-b, -a, y, y + STORY - (SLAB if q < _floors - 1 else 0.02))
				panel(shape, hole, 0.05, true, c)
				panel(shape, hole, -0.05, false, c)
				for s: float in [-1.0, 1.0]:
					box(-mid + s * 0.52 - 0.05, -mid + s * 0.52 + 0.05, y, y + 2.10, -0.07, 0.07, WHITEWASH, ALL, true)
				box(-mid - 0.57, -mid + 0.57, y + 2.02, y + 2.12, -0.07, 0.07, WHITEWASH)
				for part: PackedVector2Array in _cut(shape, hole):
					for e: float in [-0.05, 0.05]:
						firm(Array(part).map(func(p): return Vector3(p.x, p.y, e)))))
		return [Rect2(area.position.x, a, x - 0.06 - area.position.x, b - a), Rect2(x + 0.06, a, area.end.x - x - 0.06, b - a)]
	return [area]


## The ways through a floor: from the doors, stairs and doorways to each other. No furniture may close them.
func _plan_ways(h: Dictionary, tr: float, q: int, holes: Dictionary, area: Rect2) -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, ceili(area.size.x / CELL), ceili(area.size.y / CELL))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_origin = area.position
	_goals = []
	for r: Rect2 in [Rect2(area.position, Vector2(area.size.x, 0.0)), Rect2(area.position, Vector2(0.0, area.size.y)), Rect2(area.position + Vector2(0.0, area.size.y), Vector2(area.size.x, 0.0)), Rect2(area.position + Vector2(area.size.x, 0.0), Vector2(0.0, area.size.y))]:
		_shut(r)
	if h.at is String and h.at != "front":
		_shut(Rect2(-tr, -tr, tr * 2.0, tr * 2.0))
	for f: Dictionary in _flights:
		if f.q == q:
			_shut(f.rect)
			_goals.append(f.end)
	for share: float in [0.3, 0.75]:
		_goals.append(Vector2(area.end.x - 1.0, lerpf(area.position.y, area.end.y, share)))
	if q == 0:
		for side_: String in holes:
			for o: Dictionary in holes[side_]:
				if o.has("door") or o.has("open"):
					_goals.append({"front": Vector2(o.u, area.end.y - 0.5), "back": Vector2(o.u, area.position.y + 0.5), "right": Vector2(area.end.x - 0.5, o.u), "left": Vector2(area.position.x + 0.5, o.u)}[side_])
		if h.at is String:
			match h.at:
				"mid": _goals.append(Vector2(0.0, tr + 0.5))
				"in", "corner": _goals.append(Vector2(0.0, -tr - 0.5))


func _spot_of(p: Vector2) -> Vector2i:
	return Vector2i(((p - _origin) / CELL).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


## Nobody's middle gets into this place. Returns the places that were free before.
func _shut(r: Rect2) -> Array[Vector2i]:
	var o := r.grow(0.37)
	var was: Array[Vector2i] = []
	var a := _spot_of(o.position)
	var b := _spot_of(o.end)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var c := Vector2i(x, y)
			if not _grid.is_point_solid(c) and o.has_point(_origin + (Vector2(c) + Vector2(0.5, 0.5)) * CELL):
				_grid.set_point_solid(c)
				was.append(c)
	return was


## How many of the places to keep open hang together.
func _linked() -> int:
	var ends: Array = _goals.map(func(p): return _spot_of(p)).filter(func(c): return not _grid.is_point_solid(c))
	return ends.filter(func(c): return c == ends[0] or not _grid.get_id_path(ends[0], c).is_empty()).size()


## Only the ends that hang together from the start count.
func _keep_ways() -> void:
	var ends: Array = _goals.map(func(p): return _spot_of(p)).filter(func(c): return not _grid.is_point_solid(c))
	_goals = ends.filter(func(c): return c == ends[0] or not _grid.get_id_path(ends[0], c).is_empty())


## Puts something down for good, unless it would close a way.
func _stays_open(r: Rect2) -> bool:
	var was := _shut(r)
	for q in _goals.size():
		if _grid.is_point_solid(_goals[q]) or q > 0 and _grid.get_id_path(_goals[0], _goals[q]).is_empty():
			for c in was:
				_grid.set_point_solid(c, false)
			return false
	return true


func _free(r: Rect2, area: Rect2) -> bool:
	if not area.grow(0.01).encloses(r):
		return false
	return not _tight.any(func(o: Rect2) -> bool: return o.intersects(r))


## Something from the catalog with its back at a wall of the room, where there is room for it.
func _against_wall(id: String, area: Rect2, y: float, h: Dictionary, q: int, holes: Dictionary) -> void:
	var d := FurnitureCatalog.design(id)
	var state := rng.state
	var size := FurnitureCatalog.size(rng, d)
	rng.state = state
	var low: bool = h.get("half", 0) and q == _floors - 1
	var ridge: String = h.get("ridge", "x")
	var sides := [0, 1, 2, 3]
	var first := hash("%s%s%d" % [it.n, id, q]) % 4
	for n in 4:
		var s: int = (first + n) % 4
		var along_x := s < 2
		if low and size.y > 1.0 and (ridge == "x") == along_x:
			continue
		var long := area.size.x if along_x else area.size.y
		var tries := int((long - size.x) / 0.15)
		for k in maxi(tries, 0) + 1:
			var u := (area.position.x if along_x else area.position.y) + size.x * 0.5 + 0.03 + k * 0.15
			var deep := size.z + 0.03
			var r: Rect2
			match s:
				0: r = Rect2(u - size.x * 0.5, area.position.y, size.x, deep)
				1: r = Rect2(u - size.x * 0.5, area.end.y - deep, size.x, deep)
				2: r = Rect2(area.position.x, u - size.x * 0.5, deep, size.x)
				3: r = Rect2(area.end.x - deep, u - size.x * 0.5, deep, size.x)
			if not _free(r, area):
				continue
			if size.y > 0.95 and _before_window(s, area, u, size.x, y, q, holes) or not _stays_open(r):
				continue
			_tight.append(r.grow(0.04))
			var p: Vector2 = [Vector2(u, area.position.y + 0.02), Vector2(u, area.end.y - 0.02), Vector2(area.position.x + 0.02, u), Vector2(area.end.x - 0.02, u)][s]
			piece(id, p.x, y, p.y, [0.0, 180.0, 90.0, -90.0][s])
			return


func _before_window(s: int, area: Rect2, u: float, wide: float, y: float, q: int, holes: Dictionary) -> bool:
	var side_: String = ["back", "front", "left", "right"][s]
	var at_wall: bool = [area.position.y < _z0 + 0.4, area.end.y > _z1 - 0.4, area.position.x < _x0 + 0.4, area.end.x > _x1 - 0.4][s]
	return at_wall and holes[side_].any(func(o): return absf(o.u - u) < (o.w + wide) * 0.5 and o.y0 < y + 2.2 and o.y1 > y + 0.4)


func _on_wall(id: String, area: Rect2, y: float, holes: Dictionary, q: int) -> void:
	if h_low(q) or not FurnitureCatalog.has(id):
		return
	for n in 14:
		var s := rng.randi() % 4
		var along_x := s < 2
		var from := area.position.x if along_x else area.position.y
		var to := area.end.x if along_x else area.end.y
		var u := rng.randf_range(from + 0.5, to - 0.5)
		var p: Vector2 = [Vector2(u, area.position.y + 0.01), Vector2(u, area.end.y - 0.01), Vector2(area.position.x + 0.01, u), Vector2(area.end.x - 0.01, u)][s]
		var r := Rect2(p, Vector2.ZERO).grow(0.45)
		if _tight.any(func(o: Rect2) -> bool: return o.intersects(r)) or _before_window(s, area, u, 1.0, y, q, holes):
			continue
		_tight.append(r)
		piece(id, p.x, y, p.y, [0.0, 180.0, 90.0, -90.0][s])
		return


func h_low(q: int) -> bool:
	return it.house.get("half", 0) and q == _floors - 1


## A table with chairs in the middle of the room, if there is one.
func _eat_at(area: Rect2, y: float) -> void:
	for id: String in ["dining_4", "dining_round"]:
		if not FurnitureCatalog.has(id):
			continue
		var state := rng.state
		var size := FurnitureCatalog.size(rng, FurnitureCatalog.design(id))
		rng.state = state
		for n in 60:
			var c := area.position + area.size * Vector2(rng.randf_range(0.3, 0.75), rng.randf_range(0.3, 0.75))
			var r := Rect2(c, Vector2.ZERO).grow_individual(size.x * 0.5, size.z * 0.5, size.x * 0.5, size.z * 0.5)
			if _free(r.grow(0.65), area) and _stays_open(r):
				_tight.append(r.grow(0.55))
				piece(id, c.x, y, c.y - size.z * 0.5)
				return
			rng.randf()
		rng.state = state


func _carpet(area: Rect2, y: float) -> void:
	var c := area.get_center() + Vector2(area.size.x * 0.12, 0.0)
	var s := Vector2(minf(area.size.x * 0.45, 2.6), minf(area.size.y * 0.5, 1.8)) * 0.5
	for r in _tight:
		if r.intersects(Rect2(c - s, s * 2.0)):
			return
	flat(c.x - s.x, c.x + s.x, c.y - s.y, c.y + s.y, y + 0.008, Color(0.46, 0.16, 0.14, K.CLOTH / 255.0))
	flat(c.x - s.x * 0.86, c.x + s.x * 0.86, c.y - s.y * 0.8, c.y + s.y * 0.8, y + 0.012, Color(0.68, 0.58, 0.40, K.CLOTH / 255.0))


## What made the air for the fog horn.
func _compressor(area: Rect2, y: float) -> void:
	var c := Color(0.16, 0.32, 0.25, K.ENAMEL / 255.0)
	for n in 80:
		var p := area.position + area.size * Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.2, 0.8))
		var r := Rect2(p - Vector2(0.95, 0.5), Vector2(1.9, 1.0))
		if not _free(r.grow(0.5), area) or not _stays_open(r):
			continue
		_tight.append(r.grow(0.6))
		inside(Transform3D(Basis.IDENTITY, Vector3(p.x, y, p.y)), func():
			box(-0.95, 0.95, 0.0, 0.16, -0.42, 0.42, CEMENT)
			box(-0.70, 0.35, 0.16, 0.72, -0.28, 0.28, c)
			for q in 3:
				turned(-0.50 + q * 0.32, 0.0, [Vector2(0.12, 0.72), Vector2(0.12, 0.98), Vector2(0.07, 1.02), Vector2(0.0, 1.02)], 8, _dim(c, 1.3))
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.56, 0.62, 0.0)), func(): turned(0, 0, [Vector2(0.0, -0.05), Vector2(0.42, -0.05), Vector2(0.42, 0.05), Vector2(0.0, 0.05)], 14, IRONWORK))
			turned(0.80, 0.0, [Vector2(0.14, 0.16), Vector2(0.14, 0.9), Vector2(0.0, 0.95)], 8, RUST)
			bar([Vector3(-0.60, 0.95, 0.20), Vector3(-0.60, 1.5, 0.30), Vector3(-0.60, STORY - 0.1, 0.30)], 0.05, RUST, 6)
			hold("diesel engine", 60, -0.70, 0.35, 0.16, 0.95, -0.28, 0.28, "crate_wood"))
		inside(Transform3D(Basis.IDENTITY, Vector3(p.x, y, p.y)), func(): bump(-0.95, 0.95, 0.0, 1.0, -0.42, 0.42))
		return
