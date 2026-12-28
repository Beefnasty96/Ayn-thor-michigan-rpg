class_name CampHuts
extends CampTrailers
## The buildings of a campground: vault toilets, bathhouses, mini cabins, camper cabins, log cabins, yurts, the contact station
## at the entrance, picnic shelters, the camp store. The DNR has built the same few plans all over the state, so each is one
## model with its inside. The front looks along z.

const ROOFS := Color(0.21, 0.29, 0.23, K.RIBBED / 255.0)
const SHINGLES := Color(0.30, 0.25, 0.21, K.PLANKS / 255.0)
const SIDING := Color(0.40, 0.28, 0.18, K.PLANKS / 255.0)
const LOG := Color(0.47, 0.33, 0.20, K.BARN / 255.0)
const BOARDS_IN := Color(0.66, 0.50, 0.33, K.PLANKS / 255.0)
const WOOD_FLOOR := Color(0.50, 0.37, 0.24, K.PLANKS / 255.0)
const TILED := Color(0.62, 0.62, 0.58, K.TILES / 255.0)
const DEEP := 1.1                        ## how far the foundation goes into the ground


## Four walls with a floor over a foundation. holes: "front", "back", "left", "right", each as wall() wants them, x as seen
## from outside with 0 in the middle of the building's own space. ridge: "x" or "z" (which way it runs), "": flat tops.
func hut(x0: float, x1: float, z0: float, z1: float, f: float, high: float, rise: float, ridge: String, holes: Dictionary, outside: Color, within: Color, trim: Color, floor_: Color, thick := 0.11, up := false) -> void:
	var top := f + high
	for w: Array in [["front", Vector3(0, 0, z1), 0.0, x0, x1, ridge == "z"], ["back", Vector3(0, 0, z0), 180.0, -x1, -x0, ridge == "z"],
			["right", Vector3(x1, 0, 0), 90.0, -z1, -z0, ridge == "x"], ["left", Vector3(x0, 0, 0), -90.0, z0, z1, ridge == "x"]]:
		turn(w[1].x, 0, w[1].z, w[2], func():
			wall(gabled(w[3], w[4], f, top, rise) if w[5] else oblong(w[3], w[4], f, top), holes.get(w[0], []), thick, outside, within, trim, up))
	box(x0 + 0.03, x1 - 0.03, -DEEP, f, z0 + 0.03, z1 - 0.03, CEMENT, SIDES)
	bump(x0, x1, -DEEP * 0.5, f, z0, z1)
	indoor(func():
		flat(x0, x1, z0, z1, f, floor_)
		if ridge == "x":
			ceiling(x0, x1, z0, z1, top, rise, within)
		elif ridge == "z":
			turn(0, 0, 0, 90.0, func(): ceiling(-z1, -z0, x0, x1, top, rise, within)))


## Round logs up a wall, in the same space as wall(), left out where the holes are.
func logs(x0: float, x1: float, y0: float, y1: float, holes: Array, c: Color, beyond := 0.22) -> void:
	if plain:
		panel(oblong(x0 - beyond, x1 + beyond, y0, y1), [], 0.13, true, c)
		_painted(holes, 0.14)
		return
	var r := 0.135
	var n := roundi((y1 - y0) / (r * 1.75))
	for q in n:
		var y := y0 + (q + 0.5) * (y1 - y0) / n
		var from := x0 - beyond
		var cuts := holes.filter(func(h): return float(h.y0) - 0.06 < y and float(h.y1) + 0.06 > y)
		cuts.sort_custom(func(a, b): return a.x0 < b.x0)
		var tone := _dim(c, 0.86 + 0.09 * ((q * 7) % 4))
		for h: Dictionary in cuts + [{"x0": x1 + beyond, "x1": 0.0}]:
			var to: float = float(h.x0) - (0.05 if h.x1 != 0.0 else 0.0)
			if to - from > 0.1:
				rod(Vector3(from, y, 0.02), Vector3(to, y, 0.02), r, tone, 7)
				for e: Array in [[from, -1.0], [to, 1.0]]:
					inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * float(e[1])), Vector3(e[0], y, 0.02)), func(): turned(0, 0, [Vector2(r, 0.001), Vector2(0.0, 0.001)], 7, CUT))
			from = float(h.x1) + 0.05


## A lamp under the ceiling.
func _bulb(x: float, y: float, z: float) -> void:
	turned(x, z, [Vector2(0.0, y - 0.10), Vector2(0.10, y - 0.08), Vector2(0.13, y)], 10, Color(0.92, 0.90, 0.82, K.PLASTIC / 255.0))


func _bench_log(x: float, z: float, degrees: float, y := 0.0, long := 1.5) -> void:
	turn(x, y, z, degrees, func():
		box(-long * 0.5, long * 0.5, 0.38, 0.45, -0.17, 0.17, CUT)
		for s: float in [-1.0, 1.0]:
			box(s * long * 0.36 - 0.05, s * long * 0.36 + 0.05, 0.0, 0.38, -0.14, 0.14, OLD, SIDES)
		bump(-long * 0.5, long * 0.5, 0.0, 0.45, -0.17, 0.17))


# ------------------------------------------------------------------ toilets

## Two rooms over a tank, as rustic campgrounds have them.
func _c_vault() -> void:
	var f := 0.12
	var c := Color(0.58, 0.49, 0.37, K.BEAD / 255.0)
	var doors_ := [{"x0": -1.45, "x1": -0.55, "y0": f, "y1": f + 2.05, "door": "steel"}, {"x0": 0.55, "x1": 1.45, "y0": f, "y1": f + 2.05, "door": "steel", "right": true}]
	hut(-1.90, 1.90, -1.35, 1.35, f, 2.35, 0.55, "x", {"front": doors_, "left": [{"x0": -0.35, "x1": 0.35, "y0": 1.95, "y1": 2.30}], "right": [{"x0": -0.35, "x1": 0.35, "y0": 1.95, "y1": 2.30}]},
		c, Color(0.76, 0.75, 0.70, K.PAINT / 255.0), BROWN_PAINT, Color(0.50, 0.49, 0.46, K.PEBBLED / 255.0), 0.12, true)
	gable(-1.90, 1.90, -1.35, 1.35, f + 2.35, 0.55, 0.45, SHINGLES, BROWN_PAINT, 0.30)
	box(-2.1, 2.1, -0.5, f - 0.01, 1.35, 2.65, CEMENT, FRONT | TOP | LEFT | RIGHT)
	stairs(-2.1, 2.1, f - 0.01, 2.60, CEMENT, 0.35)
	bump(-2.1, 2.1, -0.4, f - 0.01, 1.3, 2.6)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * 1.15, 0.0, -1.52), Vector3(s * 1.15, 3.6, -1.52), 0.14, _dim(IRON, 0.8), 9)
	letters(Vector3(-0.27, f + 1.55, 1.37), "MEN", 0.075, 0.40, Color(0.29, 0.19, 0.12))
	letters(Vector3(0.27, f + 1.55, 1.37), "WOMEN", 0.075, 0.40, Color(0.29, 0.19, 0.12))
	indoor(func():
		for s: float in [-1.0, 1.0]:
			turn(s * 0.05, 0, 0, s * 90.0, func(): panel(gabled(-1.3, 1.3, f, f + 2.35, 0.55), [], 0.0, true, Color(0.76, 0.75, 0.70, K.PAINT / 255.0)))
		bump(-0.05, 0.05, f, f + 2.6, -1.3, 1.3)
		for s: float in [-1.0, 1.0]:
			_toilet_seat(s * 1.0, -1.23, 0.0, f)
			turn(s * 1.78, f, -0.55, -90.0 * s, func():
				rod(Vector3(-0.35, 0.80, 0.07), Vector3(0.35, 0.80, 0.07), 0.018, GALVANIZED, 7)
				soft(-0.62, -0.44, 0.60, 0.92, 0.0, 0.14, 0.02, GALVANIZED)
				hold("toilet paper holder", 3, -0.64, -0.42, 0.58, 0.94, 0.0, 0.16, "m_towels"))
			_bulb(s * 0.95, f + 2.56, 0.1))


## A shower with a curtain, its back at z = 0.
func _shower(w: float, c: Color) -> void:
	var tile := Color(0.68, 0.72, 0.70, K.TILES / 255.0)
	for x: float in [-w * 0.5, w * 0.5]:
		box(x - 0.02, x + 0.02, 0.10, 2.0, 0.0, 1.05, Color(0.62, 0.60, 0.54, K.PLASTIC / 255.0))
	bump(-w * 0.5 - 0.02, -w * 0.5 + 0.02, 0.0, 2.0, 0.0, 1.05)
	bump(w * 0.5 - 0.02, w * 0.5 + 0.02, 0.0, 2.0, 0.0, 1.05)
	front(-w * 0.5, w * 0.5, 0.0, 2.2, 0.012, tile)
	flat(-w * 0.5, w * 0.5, 0.0, 1.0, 0.012, _dim(tile, 0.8))
	turned(0, 0.5, [Vector2(0.06, 0.014), Vector2(0.0, 0.014)], 8, IRON)
	bar([Vector3(0, 1.05, 0.03), Vector3(0, 1.98, 0.03), Vector3(0, 2.02, 0.16)], 0.012, St.CHROME, 5)
	turned(0, 0.17, [Vector2(0.05, 1.96), Vector2(0.02, 2.02)], 8, St.CHROME)
	soft(-0.04, 0.04, 1.02, 1.10, 0.01, 0.06, 0.015, St.CHROME)
	rod(Vector3(-w * 0.5, 1.98, 1.02), Vector3(w * 0.5, 1.98, 1.02), 0.012, St.CHROME, 5)
	for q in 5:
		var x := -w * 0.5 + 0.03 + q * 0.075
		var s := 0.03 * (1.0 if q % 2 == 0 else -1.0)
		for n: float in [1.0, -1.0]:
			quad(Vector3(x, 0.25, 1.02 + s), Vector3(x + 0.075, 0.25, 1.02 - s), Vector3(x + 0.075, 1.96, 1.02 - s), Vector3(x, 1.96, 1.02 + s), Vector3(s * 10.0, 0, 1).normalized() * n, c, Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 1.7), Vector2(0, 1.7))


## Men on the left, women on the right, the pipes between them. wide: half its width, deep: half its depth.
func _bathhouse(wide: float, deep: float, stalls: int, showers: int, sinks: int) -> void:
	var f := 0.14
	var c := Color(0.56, 0.46, 0.33, K.PLANKS / 255.0)
	var high := 2.60
	var chase := 0.55
	var ax := chase + 1.35
	var windows := []
	for q in maxi(2, int(deep)):
		var z := lerpf(-deep, deep, (q + 0.5) / maxi(2, int(deep)))
		windows.append({"x0": z - 0.42, "x1": z + 0.42, "y0": 2.12, "y1": 2.52})
	var back := []
	for s: float in [-1.0, 1.0]:
		for q in maxi(1, int(wide / 2.4)):
			var x := s * lerpf(chase, wide, (q + 0.5) / maxi(1, int(wide / 2.4)))
			back.append({"x0": x - 0.42, "x1": x + 0.42, "y0": 2.12, "y1": 2.52})
	hut(-wide, wide, -deep, deep, f, high, 1.35, "x", {"front": [{"x0": -ax - 0.48, "x1": -ax + 0.48, "y0": f, "y1": f + 2.08, "door": "steel", "in": true}, {"x0": ax - 0.48, "x1": ax + 0.48, "y0": f, "y1": f + 2.08, "door": "steel", "right": true, "in": true}],
		"back": back, "left": windows, "right": windows}, c, Color(0.76, 0.77, 0.72, K.TILES / 255.0), BROWN_PAINT, TILED, 0.16)
	# Stone up to the sills.
	for w: Array in [[-wide - 0.05, -ax - 0.60, 0.0, deep], [-ax + 0.60, ax - 0.60, 0.0, deep], [ax + 0.60, wide + 0.05, 0.0, deep]]:
		box(w[0], w[1], -0.4, f + 0.80, deep, deep + 0.05, Color(0.50, 0.47, 0.42, K.PEBBLED / 255.0), FRONT | TOP | LEFT | RIGHT)
	box(-wide, wide, -0.4, f + 0.80, -deep - 0.05, -deep, Color(0.50, 0.47, 0.42, K.PEBBLED / 255.0), BACK | TOP)
	for s: float in [-1.0, 1.0]:
		box(minf(s * wide, s * (wide + 0.05)), maxf(s * wide, s * (wide + 0.05)), -0.4, f + 0.80, -deep, deep, Color(0.50, 0.47, 0.42, K.PEBBLED / 255.0), LEFT | RIGHT | TOP)
	gable(-wide, wide, -deep, deep, f + high, 1.35, 0.70, ROOFS, BROWN_PAINT, 0.45)
	box(-ax - 1.0, ax + 1.0, -0.5, f - 0.01, deep, deep + 1.7, CEMENT, FRONT | TOP | LEFT | RIGHT)
	bump(-ax - 1.0, ax + 1.0, -0.4, f - 0.01, deep, deep + 1.7)
	stairs(-ax - 1.0, ax + 1.0, f - 0.01, deep + 1.65, CEMENT, 0.35)
	for s: float in [-1.0, 1.0]:
		letters(Vector3(s * (ax - 0.95), f + 1.62, deep + 0.02), "WOMEN" if s > 0.0 else "MEN", 0.10, 0.62, Color(0.29, 0.19, 0.12))
	# A drinking fountain and a bench between the doors.
	soft(-0.20, 0.20, f + 0.45, f + 0.92, deep + 0.05, deep + 0.42, 0.05, Color(0.62, 0.63, 0.64, K.BRUSHED / 255.0))
	bump(-0.2, 0.2, f, f + 0.92, deep, deep + 0.42)
	_bench_log(-ax - 1.55, deep + 0.35, 0.0, 0.0, 1.3)
	indoor(func():
		flat(-wide, wide, -deep, deep, f + high, Color(0.80, 0.79, 0.74, K.PAINT / 255.0), false)
		var tiles := Color(0.70, 0.72, 0.68, K.TILES / 255.0)
		for s: float in [-1.0, 1.0]:
			var men := s < 0.0
			side(s * chase, f, f + high, -deep, deep, tiles, s > 0.0)
			bump(minf(0.0, s * chase), maxf(0.0, s * chase), f, f + high, -deep, deep)
			var curtain := Color(0.40, 0.54, 0.56, K.CLOTH / 255.0) if men else Color(0.66, 0.56, 0.44, K.STRIPED / 255.0)
			var w := (wide - 0.16 - chase - 0.35) / stalls
			for q in stalls:
				piece("m_stall", s * (wide - 0.16 - (q + 0.5) * minf(w, 1.0)), f, -deep + 0.16, 0.0, minf(w, 1.0))
			var room := deep * 2.0 - 0.32 - 2.60             # (one has to get to the stalls)
			var sw := minf(room / showers, 1.10)
			for q in showers:
				turn(s * (wide - 0.16), f, -deep + 0.16 + 2.58 + (q + 0.5) * sw, -90.0 * s, func(): _shower(sw - 0.04, curtain))
			for q in sinks:
				var z := -deep + 2.35 + q * 0.98
				piece("m_washstand", s * chase, f, z, 90.0 * s, 0.86)
				piece("m_mirror", s * chase, f, z, 90.0 * s)
			if men:
				for q in maxi(1, sinks - 1):
					piece("m_urinal", -chase, f, -deep + 2.35 + sinks * 0.98 + q * 0.75, -90.0)
			piece("m_towels", s * (ax + 0.78), f, deep - 0.16, 180.0)
			piece("m_dryer", s * (ax + 1.25), f, deep - 0.16, 180.0)
			if wide > 5.0:
				_bench_log(s * (chase + 2.7), 0.6, 90.0, f, 1.8)
				_bulb(s * wide * 0.72, f + high, 0.0)
			_bulb(s * wide * 0.4, f + high, 0.2))


func _c_bath_small() -> void:
	_bathhouse(4.0, 2.7, 2, 2, 1)


func _c_bath_large() -> void:
	_bathhouse(6.7, 3.9, 5, 4, 3)


# ------------------------------------------------------------------ cabins

func _table_in(x: float, z: float, y: float, degrees := 0.0) -> void:
	turn(x, y, z, degrees, func():
		soft(-0.75, 0.75, 0.71, 0.76, -0.38, 0.38, 0.012, CUT)
		for a: float in [-0.66, 0.66]:
			for b: float in [-0.30, 0.30]:
				box(a - 0.035, a + 0.035, 0.0, 0.71, b - 0.035, b + 0.035, PINE, SIDES, true)
		bump(-0.75, 0.75, 0.0, 0.76, -0.38, 0.38)
		_bench_log(0, 0.62, 0.0, 0.0, 1.35)
		_bench_log(0, -0.62, 0.0, 0.0, 1.35))


## Bunks of timber: x along them. Two high, for one or two people each.
func _bunks(x: float, z: float, degrees: float, y: float, deep: float, cover: Color) -> void:
	turn(x, y, z, degrees, func():
		for a: float in [-1.02, 1.02]:
			for b: float in [0.05, deep - 0.05]:
				box(a - 0.045, a + 0.045, 0.0, 1.72, b - 0.045, b + 0.045, PINE, ALL & ~BOTTOM, true)
		for h: float in [0.38, 1.28]:
			box(-1.0, 1.0, h - 0.14, h, deep - 0.05, deep - 0.01, PINE)
			box(-1.0, 1.0, h - 0.14, h, 0.01, 0.05, PINE)
			for a: float in [-1.0, 0.96]:
				box(a, a + 0.04, h - 0.14, h, 0.05, deep - 0.05, PINE)
			flat(-1.0, 1.0, 0.03, deep - 0.03, h - 0.03, OLD, false)
			soft(-0.98, 0.98, h - 0.02, h + 0.12, 0.05, deep - 0.05, 0.03, Color(0.26, 0.34, 0.42, K.PLASTIC / 255.0))
		soft(-0.95, 0.35, 0.48, 0.58, 0.06, deep - 0.04, 0.04, cover)
		soft(0.55, 0.93, 0.49, 0.61, 0.12, deep - 0.12, 0.05, Color(0.84, 0.82, 0.76, K.CLOTH / 255.0))
		for q in 4:
			box(-0.92, -0.56, 0.30 + q * 0.30, 0.35 + q * 0.30, deep, deep + 0.05, PINE)
		bump(-1.05, 1.05, 0.0, 0.50, 0.0, deep)
		bump(-1.05, 1.05, 1.14, 1.40, 0.0, deep)
		hold("bunk bed", 60, -1.0, 1.0, 0.0, 0.6, 0.0, deep, "bed_twin_drawers"))


func _porch(x0: float, x1: float, z0: float, z1: float, f: float, top: float, way: float, rails := true) -> void:
	box(x0, x1, f - 0.10, f - 0.01, z0, z1, WOOD_FLOOR, ALL & ~BOTTOM)
	box(x0 + 0.1, x1 - 0.1, -DEEP * 0.6, f - 0.10, z1 - 0.12, z1 - 0.08, OLD, FRONT, true)
	bump(x0, x1, -0.3, f - 0.01, z0, z1)
	for x: float in [x0 + 0.07, x1 - 0.07]:
		box(x - 0.06, x + 0.06, f, top, z1 - 0.13, z1 - 0.01, PINE, SIDES, true)
		bump(x - 0.06, x + 0.06, f, top, z1 - 0.13, z1 - 0.01)
	if rails:
		var sides := [[Vector3(x0 + 0.07, f, z0 + 0.05), Vector3(x0 + 0.07, f, z1 - 0.1)], [Vector3(x1 - 0.07, f, z0 + 0.05), Vector3(x1 - 0.07, f, z1 - 0.1)]]
		if way - 0.55 - x0 > 0.4:
			sides.append([Vector3(x0 + 0.1, f, z1 - 0.07), Vector3(way - 0.55, f, z1 - 0.07)])
		if x1 - way - 0.55 > 0.4:
			sides.append([Vector3(way + 0.55, f, z1 - 0.07), Vector3(x1 - 0.1, f, z1 - 0.07)])
		for e: Array in sides:
			for y: float in [0.16, 0.90]:
				beam(e[0] + Vector3(0, y, 0), e[1] + Vector3(0, y, 0), 0.05, 0.08, PINE)
			detail(true)
			var n := int((e[0] as Vector3).distance_to(e[1]) / 0.16)
			for q in n:
				var p: Vector3 = (e[0] as Vector3).lerp(e[1], (q + 0.5) / n)
				box(p.x - 0.018, p.x + 0.018, f + 0.18, f + 0.88, p.z - 0.018, p.z + 0.018, PINE, SIDES, true)
			detail(false)
			var a: Vector3 = (e[0] as Vector3).min(e[1])
			var b: Vector3 = (e[0] as Vector3).max(e[1])
			bump(a.x - 0.04, b.x + 0.04, f, f + 0.95, a.z - 0.04, b.z + 0.04)
	turn(way, 0, z1, 0.0, func(): stairs(-0.55, 0.55, f - 0.01, 0.0, OLD, 0.30))


## One room for four, with a porch: electric light, bunks, no water.
func _c_cabin_mini() -> void:
	var f := 0.42
	var holes := {"front": [{"x0": 0.25, "x1": 1.17, "y0": f, "y1": f + 2.02, "door": "boards", "right": true, "in": true}, {"x0": -1.45, "x1": -0.60, "y0": 1.30, "y1": 2.05, "bars": 2}],
		"left": [{"x0": -1.55, "x1": -0.75, "y0": 1.30, "y1": 2.05, "bars": 2}], "right": [{"x0": 0.10, "x1": 0.95, "y0": 1.30, "y1": 2.05, "bars": 2}]}
	hut(-2.10, 2.10, -2.70, 1.20, f, 2.30, 1.35, "z", holes, SIDING, BOARDS_IN, TAN, WOOD_FLOOR)
	turn(0, 0, 0, 90.0, func(): gable(-2.75, 2.70, -2.10, 2.10, f + 2.30, 1.35, 0.40, ROOFS, PINE, 0.25))
	_porch(-2.10, 2.10, 1.20, 2.70, f, f + 2.30, 0.71)
	box(-2.1, 2.1, f + 2.20, f + 2.32, 2.60, 2.70, PINE)
	_bench_log(-1.0, 1.55, 0.0, f - 0.01, 1.3)
	indoor(func():
		_bunks(-1.0, -2.56, 0.0, f, 0.95, Color(0.52, 0.18, 0.15, K.PLAID / 255.0))
		_bunks(1.98, -1.45, -90.0, f, 0.95, Color(0.22, 0.34, 0.26, K.PLAID / 255.0))
		turn(-1.98, f, 0.0, 90.0, func():
			soft(-0.55, 0.55, 0.71, 0.75, 0.02, 0.62, 0.012, CUT)
			for a: float in [-0.48, 0.48]:
				box(a - 0.03, a + 0.03, 0.0, 0.71, 0.55, 0.61, PINE, SIDES, true)
			bump(-0.55, 0.55, 0.0, 0.75, 0.0, 0.62))
		_gas_lamp(-1.70, f + 0.75, 0.25)
		_bulb(0.0, f + 3.2, -0.7)
		box(-1.95, -1.90, f + 1.35, f + 1.75, -0.2, 0.2, Color(0.85, 0.84, 0.80, K.PAINT / 255.0)))
	indoor(func(): piece("chair", -1.25, f, 0.35, 90.0))


## Two rooms and a screened porch, with a small kitchen and heat.
func _c_cabin_camper() -> void:
	var f := 0.42
	var top := f + 2.45
	var holes := {"front": [{"x0": -0.46, "x1": 0.46, "y0": f, "y1": f + 2.04, "door": "boards", "in": true}, {"x0": 1.20, "x1": 2.20, "y0": 1.25, "y1": 2.15, "bars": 2}, {"x0": -2.20, "x1": -1.20, "y0": 1.25, "y1": 2.15, "bars": 2}],
		"back": [{"x0": -2.3, "x1": -1.2, "y0": 1.35, "y1": 2.15, "bars": 2}, {"x0": 1.2, "x1": 2.3, "y0": 1.35, "y1": 2.15, "bars": 2}],
		"left": [{"x0": -0.6, "x1": 0.6, "y0": 1.25, "y1": 2.15, "bars": 2}], "right": [{"x0": -0.6, "x1": 0.6, "y0": 1.25, "y1": 2.15, "bars": 2}, {"x0": 2.0, "x1": 2.9, "y0": 1.35, "y1": 2.15, "bars": 2}]}
	hut(-3.20, 3.20, -4.00, 1.80, f, 2.45, 1.55, "z", holes, Color(0.44, 0.33, 0.22, K.PLANKS / 255.0), BOARDS_IN, Color(0.28, 0.36, 0.28, K.PAINT / 255.0), WOOD_FLOOR, 0.14)
	turn(0, 0, 0, 90.0, func(): gable(-4.20, 4.0, -3.20, 3.20, top, 1.55, 0.50, ROOFS, PINE, 0.35))
	# The porch: posts with net between them.
	box(-3.2, 3.2, f - 0.10, f - 0.01, 1.8, 4.2, WOOD_FLOOR, ALL & ~BOTTOM)
	box(-3.1, 3.1, -DEEP * 0.6, f - 0.1, 4.08, 4.12, OLD, FRONT, true)
	bump(-3.2, 3.2, -0.3, f - 0.01, 1.8, 4.2)
	var bays := [[Vector3(-3.14, 0, 1.85), Vector3(-3.14, 0, 4.14)], [Vector3(3.14, 0, 1.85), Vector3(3.14, 0, 4.14)], [Vector3(-3.14, 0, 4.14), Vector3(-0.55, 0, 4.14)], [Vector3(0.55, 0, 4.14), Vector3(3.14, 0, 4.14)]]
	for e: Array in bays:
		for p: Vector3 in e:
			box(p.x - 0.06, p.x + 0.06, f, top, p.z - 0.06, p.z + 0.06, PINE, SIDES, true)
		for y: float in [f + 0.06, f + 0.80, top - 0.06]:
			beam(e[0] + Vector3(0, y, 0), e[1] + Vector3(0, y, 0), 0.06, 0.10, PINE)
		var a: Vector3 = (e[0] as Vector3).min(e[1])
		var b: Vector3 = (e[0] as Vector3).max(e[1])
		var flat_x := b.x - a.x > b.z - a.z
		box(a.x, b.x + (0.0 if flat_x else 0.01), f + 0.1, f + 0.78, a.z, b.z + (0.01 if flat_x else 0.0), Color(0.44, 0.33, 0.22, K.PLANKS / 255.0), SIDES, true)
		bump(a.x - 0.03, b.x + 0.03, f, top, a.z - 0.03, b.z + 0.03)
	beam(Vector3(-0.55, f + 2.12, 4.14), Vector3(0.55, f + 2.12, 4.14), 0.06, 0.10, PINE)
	turn(0, 0, 4.14, 0.0, func(): _hang_door({"x0": -0.48, "x1": 0.48, "y0": f, "y1": f + 2.04, "door": "screen"}, 0.0))
	turn(0, 0, 4.2, 0.0, func(): stairs(-0.7, 0.7, f - 0.01, 0.0, OLD, 0.30))
	_bench_log(-1.9, 2.1, 0.0, f - 0.01, 1.6)
	_bench_log(1.9, 2.1, 0.0, f - 0.01, 1.6)
	indoor(func():
		# A wall between the bedroom and the rest.
		turn(0, 0, -1.30, 0.0, func(): wall(gabled(-3.06, 3.06, f, top, 1.48), [{"x0": -0.60, "x1": 0.60, "y0": f, "y1": f + 2.02, "open": true}], 0.08, BOARDS_IN, BOARDS_IN, PINE))
		_bunks(-2.05, -3.86, 0.0, f, 1.35, Color(0.52, 0.18, 0.15, K.PLAID / 255.0))
		_bunks(3.05, -2.75, -90.0, f, 0.95, Color(0.24, 0.32, 0.44, K.PLAID / 255.0))
		_table_in(1.75, 0.35, f, 90.0)
		turn(-3.05, f, 0.35, 90.0, func(): _galley(-0.95, 0.95, 0.0, 0.0, 2.2))
		_icebox(-3.02, -2.42, f, -1.21, 0.95)
		_gas_lamp(1.75, f + 0.76, 0.5)
		for z: float in [0.3, -2.6]:
			_bulb(0.0, f + 3.4, z))
	indoor(func(): piece("bk_footlocker", 0.75, f, -3.84, 0.0))
	indoor(func(): piece("wall_shelf", -1.2, f, 1.66, 180.0))
	indoor(func(): piece("trash_open", -2.2, f, 1.5, 180.0))


## Logs, a wood stove, bunks and a table, far from any wire.
func _c_cabin_log() -> void:
	var f := 0.36
	var high := 2.50
	var top := f + high
	var x := 3.90
	var z0 := -3.40
	var z1 := 2.60
	var holes := {"front": [{"x0": -0.48, "x1": 0.48, "y0": f, "y1": f + 2.02, "door": "boards", "in": true}, {"x0": 1.55, "x1": 2.55, "y0": 1.15, "y1": 2.0, "bars": 2}, {"x0": -2.55, "x1": -1.55, "y0": 1.15, "y1": 2.0, "bars": 2}],
		"back": [{"x0": -0.5, "x1": 0.5, "y0": 1.25, "y1": 2.0, "bars": 2}], "left": [{"x0": 0.0, "x1": 0.9, "y0": 1.15, "y1": 2.0, "bars": 2}], "right": [{"x0": -0.9, "x1": 0.0, "y0": 1.15, "y1": 2.0, "bars": 2}]}
	hut(-x, x, z0, z1, f, high, 1.75, "x", holes, _dim(LOG, 0.55), Color(0.58, 0.42, 0.27, K.BARN / 255.0), PINE, WOOD_FLOOR, 0.14)
	turn(0, 0, z1, 0.0, func(): logs(-x, x, f, top, holes.front, LOG))
	turn(0, 0, z0, 180.0, func(): logs(-x, x, f, top, holes.back, LOG))
	turn(x, 0, 0, 90.0, func(): logs(-z1, -z0, f + 0.06, top, holes.right, LOG))
	turn(-x, 0, 0, -90.0, func(): logs(z0, z1, f + 0.06, top, holes.left, LOG))
	gable(-x, x, z0, z1, top, 1.75, 0.45, SHINGLES, PINE, 0.50)
	# The porch under its own slope.
	_porch(-2.6, 2.6, z1, z1 + 1.9, f, top - 0.38, 0.0, false)
	var a := Vector3(-2.8, top - 0.30, z1 + 2.15)
	for n: float in [1.0, -1.0]:
		var o := Vector3(0, 0.05 if n > 0.0 else 0.0, 0)
		quad(a + o, Vector3(2.8, a.y, a.z) + o, Vector3(2.8, top + 0.12, z1 - 0.1) + o, Vector3(-2.8, top + 0.12, z1 - 0.1) + o, Vector3(0, 1, 0.19) * n, SHINGLES if n > 0.0 else PINE, Vector2(0, 0), Vector2(0, 5.6), Vector2(2.2, 5.6), Vector2(2.2, 0))
	box(-2.7, 2.7, top - 0.45, top - 0.32, z1 + 1.78, z1 + 1.90, PINE)
	_bench_log(-1.6, z1 + 0.45, 0.0, f - 0.01, 1.5)
	# The stove's pipe.
	rod(Vector3(-2.9, top + 0.6, -1.6), Vector3(-2.9, top + 2.15, -1.6), 0.10, GALVANIZED, 9)
	turned(-2.9, -1.6, [Vector2(0.17, top + 2.15), Vector2(0.0, top + 2.28)], 9, GALVANIZED)
	indoor(func():
		box(-3.74, -2.2, f, f + 0.06, -2.45, -0.65, Color(0.42, 0.25, 0.20, K.TILES / 255.0), ALL & ~BOTTOM)
		_stove_wood(-2.9, f + 0.06, -1.42, 90.0)
		rod(Vector3(-3.08, f + 1.9, -1.42), Vector3(-3.08, top + 1.2, -1.42), 0.075, IRON, 9)
		_bunks(0.0 - 1.45, z0 + 0.15, 0.0, f, 0.98, Color(0.52, 0.18, 0.15, K.PLAID / 255.0))
		_bunks(2.65, z0 + 0.15, 0.0, f, 0.98, Color(0.22, 0.34, 0.26, K.PLAID / 255.0))
		_bunks(3.76, -0.95, -90.0, f, 0.98, Color(0.24, 0.32, 0.44, K.PLAID / 255.0))
		_table_in(0.55, 0.20, f)
		_gas_lamp(0.75, f + 0.76, 0.15)
		turn(-3.76, f, 1.35, 90.0, func():
			_built_in(-0.95, 0.95, 0.0, 0.88, 0.0, 0.52, 4, "cabin kitchen cupboard", 110, PINE)
			soft(-0.97, 0.97, 0.88, 0.92, 0.0, 0.55, 0.012, CUT)
			turned(-0.4, 0.28, [Vector2(0.18, 0.921), Vector2(0.20, 1.04), Vector2(0.17, 1.04), Vector2(0.15, 0.94), Vector2(0.0, 0.94)], 12, Color(0.80, 0.80, 0.76, K.ENAMEL / 255.0))
			box(-0.95, 0.95, 1.62, 1.66, 0.0, 0.26, PINE)
			for q in 6:
				turned(-0.8 + q * 0.31, 0.13, [Vector2(0.05, 1.661), Vector2(0.05, 1.80), Vector2(0.0, 1.80)], 8, _skin(FABRICS[q % 6], K.ENAMEL))
			hold("kitchen shelf", 20, -0.95, 0.95, 1.6, 1.85, 0.0, 0.28, "wall_shelf")))
	indoor(func(): piece("crate_wood", -3.4, f, -0.35, 90.0))
	indoor(func(): piece("slat_box", 2.3, f, 2.44, 180.0))


## A round tent with a wooden floor, a lattice wall and a clear dome on top.
func _c_yurt() -> void:
	var f := 0.55
	var n := 14
	var r := 3.05
	var high := 2.12
	var cloth := Color(0.36, 0.45, 0.36, K.CLOTH / 255.0)
	var wide := 2.0 * r * tan(PI / n)
	turned(0, 0, [Vector2(3.9, -0.5), Vector2(3.9, f - 0.16), Vector2(3.95, f - 0.14), Vector2(3.95, f - 0.01), Vector2(0.0, f - 0.01)], 16, WOOD_FLOOR)
	for q in 16:
		var a := at * Vector3(cos(TAU * (q + 0.5) / 16) * 3.95, f - 0.01, sin(TAU * (q + 0.5) / 16) * 3.95)
		var b := at * Vector3(cos(TAU * (q + 1.5) / 16) * 3.95, f - 0.01, sin(TAU * (q + 1.5) / 16) * 3.95)
		var low := Vector3.UP * -1.0
		solid.append_array([at * Vector3(0, f - 0.01, 0), a, b, a, b, b + low, a, b + low, a + low])
	for q in n:
		var way := 360.0 * q / n
		var holes := []
		if q == 0:
			holes = [{"x0": -0.47, "x1": 0.47, "y0": f, "y1": f + 2.02, "door": "boards", "in": true}]
		elif q in [3, 6, 8, 11]:
			holes = [{"x0": -0.42, "x1": 0.42, "y0": 1.35, "y1": 2.10}]
		turn(sin(deg_to_rad(way)) * r, 0, cos(deg_to_rad(way)) * r, way, func():
			wall(oblong(-wide * 0.5, wide * 0.5, f, f + high), holes, 0.06, cloth, Color(0.78, 0.74, 0.64, K.CANE / 255.0), PINE, false, 0.05))
	# The roof, and its poles.
	var out := r / cos(PI / n)           # where two walls meet
	turned(0, 0, [Vector2(r + 0.32, f + high - 0.18), Vector2(r + 0.30, f + high + 0.02), Vector2(0.62, f + high + 1.32)], n, Color(0.76, 0.72, 0.62, K.CLOTH / 255.0))
	turned(0, 0, [Vector2(0.62, f + high + 1.32), Vector2(0.40, f + high + 1.50), Vector2(0.0, f + high + 1.56)], n, Color(0.66, 0.74, 0.78, K.PLASTIC / 255.0))
	for q in n:
		var a := TAU * (q + 0.5) / n
		var b := TAU * (q + 1.5) / n
		var p := [Vector3(cos(a) * out, f + high, sin(a) * out), Vector3(cos(b) * out, f + high, sin(b) * out), Vector3(cos(b) * 0.6, f + high + 1.28, sin(b) * 0.6), Vector3(cos(a) * 0.6, f + high + 1.28, sin(a) * 0.6)]
		var m := (a + b) * 0.5
		indoor(func():
			quad(p[0], p[1], p[2], p[3], Vector3(-cos(m) * 0.5, -1.0, -sin(m) * 0.5).normalized(), Color(0.82, 0.79, 0.70, K.CLOTH / 255.0), Vector2.ZERO, Vector2(1.3, 0), Vector2(0.9, 2.7), Vector2(0.4, 2.7))
			beam(p[0] + Vector3(0, -0.04, 0), p[3] + Vector3(0, -0.04, 0), 0.04, 0.06, PINE)
			fan([p[3], p[2], Vector3(0, f + high + 1.5, 0)], Vector3.DOWN, Color(0.90, 0.93, 0.95, K.PLASTIC / 255.0), [Vector2.ZERO, Vector2(0.3, 0), Vector2(0.15, 0.6)]))
		solid.append_array([at * p[0], at * p[1], at * p[2], at * p[0], at * p[2], at * p[3]])
	turn(0, 0, 3.90, 0.0, func(): stairs(-0.7, 0.7, f - 0.01, 0.0, OLD, 0.30))
	rod(Vector3(-2.05, 1.6, -2.0), Vector3(-2.05, 4.3, -2.0), 0.09, GALVANIZED, 8)
	indoor(func():
		turned(0, 0, [Vector2(r, f), Vector2(0.0, f)], n, WOOD_FLOOR)
		_bunks(0.35, -2.75, 0.0, f, 0.95, Color(0.52, 0.18, 0.15, K.PLAID / 255.0))
		_bunks(2.65, -0.10, -90.0, f, 0.95, Color(0.24, 0.32, 0.44, K.PLAID / 255.0))
		_stove_wood(-1.75, f, -1.75, 45.0, 0.62)
		_table_in(-0.35, 0.25, f, 0.0)
		_gas_lamp(-0.1, f + 0.76, 0.3))
	indoor(func(): piece("footlocker", -2.35, f, 0.95, 105.0))


# ------------------------------------------------------------------ at the entrance

## Where one pays and gets a site: glass all round, a window to talk through on both sides.
func _c_office() -> void:
	var f := 0.16
	var w := 2.60
	var top := f + 2.55
	var big := [{"x0": -2.0, "x1": -0.15, "y0": 1.05, "y1": 2.25, "bars": 2}, {"x0": 0.15, "x1": 2.0, "y0": 1.05, "y1": 2.25, "bars": 2}]
	hut(-w, w, -w, w, f, 2.55, 0.0, "", {"front": [{"x0": -2.05, "x1": -1.13, "y0": f, "y1": f + 2.05, "door": "boards", "in": true}, {"x0": -0.75, "x1": 0.70, "y0": 1.05, "y1": 2.25, "bars": 2}, {"x0": 0.95, "x1": 2.15, "y0": 1.05, "y1": 2.25, "bars": 2}],
		"left": big, "right": big, "back": [{"x0": -0.6, "x1": 0.6, "y0": 1.4, "y1": 2.2, "bars": 2}]}, SIDING, Color(0.74, 0.68, 0.56, K.PAINT / 255.0), TAN, FLOORING, 0.13)
	for s: float in [0.0, 90.0, 180.0, 270.0]:
		turn(0, 0, 0, s, func():
			if s == 0.0:
				box(-1.0, w + 0.05, -0.4, 0.95, w, w + 0.05, Color(0.50, 0.47, 0.42, K.PEBBLED / 255.0), FRONT | TOP | LEFT | RIGHT)
			else:
				box(-w - 0.05, w + 0.05, -0.4, 0.95, w, w + 0.05, Color(0.50, 0.47, 0.42, K.PEBBLED / 255.0), FRONT | TOP | LEFT | RIGHT)
			if s in [90.0, 270.0]:
				box(-0.9, 0.9, 0.98, 1.03, w, w + 0.30, CUT))
	hip(-w, w, -w, w, top, 1.45, 0.75, ROOFS, PINE)
	turn(-1.59, 0, w, 0.0, func(): stairs(-0.7, 0.7, f, 0.0, CEMENT, 0.40))
	letters(Vector3(0, top - 0.14, w + 0.02), "CONTACT STATION", 0.13, 2.4, Color(0.29, 0.19, 0.12))
	indoor(func():
		flat(-w, w, -w, w, top - 0.01, Color(0.82, 0.80, 0.74, K.PAINT / 255.0), false)
		for s: float in [-1.0, 1.0]:
			turn(s * (w - 0.13), f, 0.2 if s > 0.0 else -0.55, -90.0 * s, func():
				_built_in(-1.3, 1.3, 0.0, 0.84, 0.0, 0.55, 4, "contact station counter", 90)
				soft(-1.33, 1.33, 0.84, 0.88, 0.0, 0.60, 0.012, LIGHT)
				soft(-0.25, 0.22, 0.88, 1.16, 0.12, 0.42, 0.03, Color(0.24, 0.24, 0.25, K.PLASTIC / 255.0))
				front(-0.20, 0.17, 0.93, 1.12, 0.421, print_of(K.KEYBOARD))
				hold("cash register", 12, -0.25, 0.22, 0.88, 1.18, 0.1, 0.44, "file_box")
				box(0.5, 0.95, 0.88, 1.10, 0.1, 0.4, Color(0.60, 0.46, 0.30, K.OAK / 255.0))
				print_front(0.53, 0.92, 0.90, 1.08, 0.402, print_of(K.MAIL)))
		print_front(-2.3, -1.0, 1.0, 2.0, -w + 0.12, print_of(K.MAP))
		print_front(1.0, 2.2, 1.2, 2.0, -w + 0.12, print_of(K.PINBOARD))
		_bulb(0, top - 0.01, 0))
	indoor(func(): piece("file_4", 0.35, f, -w + 0.13, 0.0))
	indoor(func(): piece("key_cabinet", -0.7, f, -w + 0.13, 0.0))
	indoor(func(): piece("office_chair", 0.9, f, 0.9, 200.0))


## The camp store: ice, firewood, marshmallows.
func _c_store() -> void:
	var f := 0.16
	var top := f + 2.75
	hut(-4.0, 4.0, -3.0, 3.0, f, 2.75, 1.5, "x", {"front": [{"x0": -0.50, "x1": 0.50, "y0": f, "y1": f + 2.08, "door": "boards", "in": true}, {"x0": 1.10, "x1": 3.20, "y0": 1.0, "y1": 2.3, "bars": 3}, {"x0": -3.20, "x1": -1.10, "y0": 1.0, "y1": 2.3, "bars": 3}],
		"left": [{"x0": -0.6, "x1": 0.6, "y0": 1.7, "y1": 2.4, "bars": 2}], "right": [{"x0": -0.6, "x1": 0.6, "y0": 1.7, "y1": 2.4, "bars": 2}]}, SIDING, BOARDS_IN, TAN, WOOD_FLOOR, 0.14)
	gable(-4.0, 4.0, -3.0, 3.0, top, 1.5, 0.80, ROOFS, PINE, 0.45)
	box(-4.0, 4.0, -0.5, f - 0.01, 3.0, 4.9, CEMENT, FRONT | TOP | LEFT | RIGHT)
	bump(-4.0, 4.0, -0.4, f - 0.01, 3.0, 4.9)
	stairs(-4.0, 4.0, f - 0.01, 4.85, CEMENT, 0.4)
	letters(Vector3(0, top - 0.12, 3.02), "CAMP STORE", 0.20, 3.0, Color(0.29, 0.19, 0.12))
	turn(-2.2, f - 0.01, 3.55, 0.0, func(): _c_woodpile())
	turn(-3.3, f - 0.01, 3.55, 0.0, func(): _c_woodpile())
	turn(2.3, f - 0.01, 3.1, 0.0, func():
		soft(-0.85, 0.85, 0.0, 1.55, 0.0, 0.78, 0.04, Color(0.86, 0.88, 0.90, K.ENAMEL / 255.0))
		for s: float in [-0.42, 0.42]:
			box(s - 0.38, s + 0.38, 0.35, 1.42, 0.78, 0.80, Color(0.78, 0.82, 0.86, K.ENAMEL / 255.0), FRONT | SIDES)
		letters(Vector3(-0.42, 0.95, 0.82), "ICE", 0.22, 0.6, Color(0.14, 0.32, 0.56))
		letters(Vector3(0.42, 0.95, 0.82), "ICE", 0.22, 0.6, Color(0.14, 0.32, 0.56))
		bump(-0.85, 0.85, 0.0, 1.55, 0.0, 0.80)
		hold("ice freezer", 300, -0.85, 0.85, 0.0, 1.55, 0.0, 0.82, "freezer_chest"))
	indoor(func():
		flat(-4.0, 4.0, -3.0, 3.0, top - 0.01, BOARDS_IN, false)
		var goods := [K.G_CANS, K.G_CHIPS, K.G_CANDY, K.G_SODA, K.G_BREAD, K.G_JARS, K.G_SPORTS, K.G_PAPER]
		var shelf := func(n: int):
			box(-0.95, 0.95, 0.0, 0.12, 0.0, 0.42, PINE, ALL & ~BOTTOM)
			box(-0.97, -0.93, 0.0, 1.75, 0.0, 0.42, PINE)
			box(0.93, 0.97, 0.0, 1.75, 0.0, 0.42, PINE)
			box(-0.93, 0.93, 0.0, 1.75, 0.0, 0.02, PINE, FRONT)
			for q in 4:
				var y := 0.12 + q * 0.42
				box(-0.93, 0.93, y, y + 0.02, 0.0, 0.40, PINE)
				var skin: int = goods[(n * 3 + q) % goods.size()]
				if q < 3 or n % 2 == 0:
					box(-0.90, 0.62 if (n + q) % 3 == 0 else 0.90, y + 0.02, y + 0.30, 0.04, 0.36, Color(0.5, 0.5, 0.5, skin / 255.0), FRONT | LEFT | RIGHT | TOP)
			bump(-0.97, 0.97, 0.0, 1.75, 0.0, 0.42)
			hold("store shelf", 120, -0.95, 0.95, 0.1, 1.75, 0.0, 0.42, "bakers_rack")
		for n in 3:
			turn(-2.6 + n * 2.15, f, -2.86, 0.0, func(): shelf.call(n))
		for n in 2:
			turn(-3.86, f, -1.35 + n * 2.1, 90.0, func(): shelf.call(n + 3))
			turn(-1.9 + n * 2.6, f, -0.25, 90.0 if n == 0 else -90.0, func(): shelf.call(n + 5))
		turn(2.45, f, 0.75, 90.0, func():
			_built_in(-1.1, 1.1, 0.0, 0.92, 0.0, 0.55, 4, "store counter", 80)
			soft(-1.13, 1.13, 0.92, 0.96, -0.02, 0.60, 0.012, CUT)
			soft(-0.2, 0.25, 0.96, 1.26, 0.1, 0.42, 0.03, Color(0.24, 0.24, 0.25, K.PLASTIC / 255.0))
			hold("cash register", 12, -0.2, 0.25, 0.96, 1.28, 0.1, 0.44, "file_box"))
		for x: float in [-2.0, 2.0]:
			_bulb(x, top - 0.01, 0.2))
	indoor(func(): piece("fridge_drinks", 3.5, f, -2.86, 0.0))


## A roof on posts over tables.
func _c_pavilion() -> void:
	var x := 6.5
	var z := 3.8
	var f := 0.10
	var top := 2.75
	box(-x, x, -0.8, f, -z, z, CEMENT, ALL & ~BOTTOM)
	bump(-x, x, -0.5, f, -z, z)
	stairs(-x, x, f, z - 0.05, CEMENT, 0.4)
	turn(0, 0, 0, 180.0, func(): stairs(-x, x, f, z - 0.05, CEMENT, 0.4))
	for q in 5:
		var a := lerpf(-x + 0.35, x - 0.35, q / 4.0)
		for s: float in [-1.0, 1.0]:
			box(a - 0.10, a + 0.10, f, top, s * (z - 0.35) - 0.10, s * (z - 0.35) + 0.10, OLD, SIDES, true)
			bump(a - 0.10, a + 0.10, f, top, s * (z - 0.35) - 0.10, s * (z - 0.35) + 0.10)
			for w: float in [-1.0, 1.0]:
				if absf(a + w * 0.7) < x:
					beam(Vector3(a, top - 0.7, s * (z - 0.35)), Vector3(a + w * 0.65, top - 0.05, s * (z - 0.35)), 0.10, 0.10, OLD)
		beam(Vector3(a, top + 0.02, -z + 0.2), Vector3(a, top + 0.02, z - 0.2), 0.12, 0.18, OLD)
		beam(Vector3(a, top + 0.02, 0), Vector3(a, top + 1.5, 0), 0.12, 0.12, OLD)
	for s: float in [-1.0, 1.0]:
		beam(Vector3(-x + 0.1, top, s * (z - 0.35)), Vector3(x - 0.1, top, s * (z - 0.35)), 0.14, 0.22, OLD)
	gable(-x, x, -z, z, top + 0.10, 1.65, 0.55, ROOFS, PINE, 0.45)
	for q in 4:
		for s: float in [-1.0, 1.0]:
			turn(-4.6 + q * 3.05, f, s * 1.75, 90.0, func(): _picnic(GALVANIZED, _dim(OLD, 1.1), 2.4))
	# A grill on a post beside it.
	turn(x + 1.4, 0, 1.5, -90.0, func():
		rod(Vector3(0, -0.2, 0), Vector3(0, 0.80, 0), 0.04, IRON, 7)
		box(-0.26, 0.26, 0.80, 0.84, -0.2, 0.2, IRON)
		for e: Array in [[-0.26, -0.24, -0.2, 0.2], [0.24, 0.26, -0.2, 0.2], [-0.24, 0.24, -0.2, -0.18]]:
			box(e[0], e[1], 0.84, 1.04, e[2], e[3], IRON)
		bump(-0.26, 0.26, 0.0, 1.04, -0.2, 0.2))
	piece("garbage_plastic", x - 0.9, f, -z + 0.7, 0.0)
