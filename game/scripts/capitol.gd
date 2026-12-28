class_name Capitol
extends RefCounted
## The State Capitol in Lansing, built by hand after the real one of 1879 by Elijah E. Myers: where it stands, its outline, its
## storeys, its windows and doors. CapitolExterior draws it from outside, CapitolBuilder from inside, CapitolFurnish puts the
## furniture in. Plans are Vector2(east, north) in meters from the axis of the dome, heights are above the ground floor.
##
## Where from: the outline and all heights outside are measured in the USGS laser scan of Ingham County (2017), the rooms come from the descriptions of the
## Capitol's own tours, the National Register and the Society of Architectural Historians. What none of them say (where exactly a
## wall between two offices stands) is made up.

const S = preload("res://scripts/surfaces.gd")
const KIND := "capitol"
const NAME := "Michigan State Capitol"
const TILE := Vector2i(618, 243)             ## the map tile it stands on
const AXIS := Vector2(123.9, 418.1)          ## of the dome, on that tile
const TURN := 0.0118                         ## the building isn't quite in line with north
const Z := 262.0                             ## of the ground floor, above the sea
const GROUND := -0.12                        ## the lawn, seen from the ground floor
const PAD := 16.0                            ## level ground round it
const BANK := 14.0

## The floors: ground, first ... fourth, then the attic round the foot of the dome and the lantern.
const FLOORS := [0.0, 4.0, 10.2, 16.9, 23.9]
const ATTIC := 28.0
const PERISTYLE := 34.0
const LANTERN := 62.0
const CORNICE := 23.9                        ## of the wings,
const HIGH_CORNICE := 28.1                   ## and of the middle
const ROOF := 25.35
const HIGH_ROOF := 29.3
const WALL := 0.8                            ## thickness of the outside walls
const GLASS := 0.30                          ## so far behind their face are windows and doors

## Half of the outline, from the middle of the east front to that of the north front; mirrored for the rest.
const EAST := 27.7
const WEST := 31.3
const ARMS := {"east": [27.7, 26.7], "west": [31.3, 30.0]}       ## the gabled front and the walls beside it
const MIDDLE := 17.0
const WING := 12.4
const SHOULDER := 36.0
const PAVILION := 18.4
const FRONTS := [[18.4, 51.6], [13.0, 52.3], [7.8, 53.6]]        ## the steps of the north and south fronts: [half width, how far north]
const GABLE := 8.6                                               ## half the width of the gabled fronts

## Middles of the windows on every wall, by where the wall is: walls that run north to south, then east to west.
## Keys: decimeters from the axis.
const BAYS_NS := {277: [0.0, 2.65, 5.2], 313: [0.0, 2.65, 5.2], 267: [10.75, 14.55], 300: [10.75, 14.55], 124: [19.1, 22.85, 26.6, 30.35, 34.1], 184: [38.2, 41.9, 45.6, 49.3]}
const BAYS_EW := {170: [14.3, 17.8, 21.3, 24.75, 28.15], 360: [15.4], 516: [15.7], 523: [10.4], 536: [0.0, 2.65, 5.3]}
## The windows of each floor: width, sill and crown above the floor, rise of the arch, what is over them.
const WINDOWS := [
	{"w": 1.15, "sill": 1.00, "top": 3.00, "rise": 0.22, "over": "stone"},
	{"w": 1.30, "sill": 0.85, "top": 4.55, "rise": 0.0, "over": "keystone"},
	{"w": 1.30, "sill": 0.85, "top": 4.75, "rise": 0.0, "over": "pediment"},
	{"w": 1.30, "sill": 0.85, "top": 4.95, "rise": 0.65, "over": "arch"},
	{"w": 1.10, "sill": 0.85, "top": 2.75, "rise": 0.0, "over": "frame"},
]
## The doors: [side of the outline as wall_of() wants it, middle along it, floor, width, height of the hole, use]
const DOORS := [
	[Vector2(27.7, 0), 0.0, 1, 2.0, 4.4, "front"], [Vector2(27.7, 0), 2.65, 1, 2.0, 4.4, "front"], [Vector2(27.7, 0), -2.65, 1, 2.0, 4.4, "front"],
	[Vector2(0, 53.6), 0.0, 1, 2.0, 4.4, "north"], [Vector2(0, -53.6), 0.0, 1, 2.0, 4.4, "south"], [Vector2(-31.3, 0), 0.0, 1, 2.0, 4.4, "west"],
	[Vector2(26.7, 10.75), 10.75, 0, 2.0, 3.0, "ground"], [Vector2(26.7, -10.75), -10.75, 0, 2.0, 3.0, "ground"], [Vector2(0, 53.6), 5.3, 0, 2.0, 3.0, "ground"],
	[Vector2(0, -53.6), -5.3, 0, 2.0, 3.0, "ground"], [Vector2(-31.3, 0), 5.2, 0, 2.0, 3.0, "ground"],
	[Vector2(27.7, 0), 0.0, 2, 2.0, 4.4, "balcony"], [Vector2(27.7, 0), 0.0, 3, 2.0, 4.4, "balcony"], [Vector2(0, 53.6), 0.0, 2, 2.0, 4.4, "balcony"], [Vector2(0, -53.6), 0.0, 2, 2.0, 4.4, "balcony"],
	[Vector2(-31.3, 0), 0.0, 2, 2.0, 4.4, "balcony"],
]
const LEAF_WOOD := Color(0.30, 0.18, 0.10)


## The outline, counterclockwise.
static func outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	var quarter := func(arm: Array) -> Array:
		var a := [Vector2(arm[0], GABLE), Vector2(arm[1], GABLE), Vector2(arm[1], MIDDLE), Vector2(WING, MIDDLE), Vector2(WING, SHOULDER), Vector2(PAVILION, SHOULDER)]
		for k in FRONTS.size():
			a.append(Vector2(FRONTS[k][0], FRONTS[k][1]))
			if k < FRONTS.size() - 1:
				a.append(Vector2(FRONTS[k + 1][0], FRONTS[k][1]))
		return a
	var ne: Array = quarter.call(ARMS.east)
	var nw: Array = quarter.call(ARMS.west).map(func(p): return Vector2(-p.x, p.y))
	nw.reverse()
	out.append_array(ne + nw)
	var sw := nw.duplicate()
	sw.reverse()
	out.append_array(sw.map(func(p): return Vector2(p.x, -p.y)))
	var se := ne.duplicate()
	se.reverse()
	out.append_array(se.map(func(p): return Vector2(p.x, -p.y)))
	return out


## The outline of the middle, which is a storey higher than the wings.
static func middle() -> PackedVector2Array:
	return PackedVector2Array([Vector2(EAST, -GABLE), Vector2(EAST, GABLE), Vector2(ARMS.east[1], GABLE), Vector2(ARMS.east[1], MIDDLE), Vector2(-ARMS.west[1], MIDDLE), Vector2(-ARMS.west[1], GABLE),
		Vector2(-WEST, GABLE), Vector2(-WEST, -GABLE), Vector2(-ARMS.west[1], -GABLE), Vector2(-ARMS.west[1], -MIDDLE), Vector2(ARMS.east[1], -MIDDLE), Vector2(ARMS.east[1], -GABLE)])


## Middles of the windows of a wall from a to b, in meters from a.
static func bays(a: Vector2, b: Vector2) -> Array:
	var ns := absf(a.x - b.x) < 0.01
	var line := roundi(absf(a.x if ns else a.y) * 10.0)
	var list: Array = (BAYS_NS if ns else BAYS_EW).get(line, [])
	var from: float = a.y if ns else a.x
	var to: float = b.y if ns else b.x
	var out := []
	for c: float in list:
		for s: float in ([1.0, -1.0] if c != 0.0 else [1.0]):
			var x := c * s
			if x > minf(from, to) + 0.8 and x < maxf(from, to) - 0.8:
				out.append(absf(x - from))
	return out


## The holes in a wall from a to b on a floor: [x0, x1, foot, crown, rise], the fifth says whether it is a door.
static func holes(a: Vector2, b: Vector2, level: int) -> Array:
	var w: Dictionary = WINDOWS[level]
	var z: float = FLOORS[level]
	var out := []
	var gates := doors_in(a, b, level)
	for x: float in bays(a, b):
		if gates.any(func(d): return absf(d[0] - x) < 1.0):
			continue
		out.append([x - float(w.w) * 0.5, x + float(w.w) * 0.5, z + float(w.sill), z + float(w.top), w.rise, false])
	for d: Array in gates:
		out.append([d[0] - d[1] * 0.5, d[0] + d[1] * 0.5, z, z + d[2], 0.0, true])
	out.sort_custom(func(p, q): return p[0] < q[0])
	return out


## [middle along the wall, width, height, use] of the doors in a wall.
static func doors_in(a: Vector2, b: Vector2, level: int) -> Array:
	var out := []
	for d: Array in DOORS:
		if int(d[2]) != level:
			continue
		var p: Vector2 = d[0]
		var ns := absf(a.x - b.x) < 0.01
		if ns != (absf(p.x) > 0.01):
			continue
		var on := absf((a.x if ns else a.y) - (p.x if ns else p.y)) < 0.01
		var from: float = a.y if ns else a.x
		var to: float = b.y if ns else b.x
		if on and float(d[1]) > minf(from, to) and float(d[1]) < maxf(from, to):
			out.append([absf(float(d[1]) - from), d[3], d[4], d[5]])
	return out


# ------------------------------------------------------------------ on the map

static func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURN), Vector3(AXIS.x, Z, AXIS.y))


## From the plan to the tile's u and v.
static func to_tile(p: Vector2) -> Vector2:
	var q := transform() * CapitolKit.p3(p, 0.0)
	return Vector2(q.x, q.z)


static func to_plan(uv: Vector2) -> Vector2:
	var q := transform().affine_inverse() * Vector3(uv.x, Z, uv.y)
	return Vector2(q.x, -q.z)


static func is_here(t: Dictionary) -> bool:
	return int(t.i) == TILE.x and int(t.j) == TILE.y


## What it covers with its stairs and porches: outlines on the plan.
static func approaches() -> Array:
	return [CapitolKit.rect(EAST, 44.0, -8.0, 8.0), CapitolKit.rect(-43.0, -WEST, -4.6, 4.6), CapitolKit.rect(-4.4, 4.4, 53.6, 66.0), CapitolKit.rect(-4.4, 4.4, -66.0, -53.6)]


## Level lawn round it, and nothing growing under it. Works on a decoded tile, once.
static func level(t: Dictionary) -> void:
	if not is_here(t) or t.has("cap_ground") or t.get("open_water", false):
		return
	t["cap_ground"] = true
	var ring := outline()
	var side: float = t.s
	var w: int = int(t.n) + 1
	var h: PackedFloat32Array = t.h
	var z := Z + GROUND
	for r in w:
		for c in w:
			var far := Mall.away(to_plan(Vector2(c, r) * side), ring)
			if far < PAD + BANK:
				h[r * w + c] = lerpf(z, h[r * w + c], smoothstep(PAD, PAD + BANK, far))
	t.h = h
	var n: int = t.m
	var cell := McFatface.TILE / n
	var lc: PackedByteArray = t.lc
	var more := approaches()
	for r in n:
		for c in n:
			var uv := Vector2(c + 0.5, r + 0.5) * cell
			if uv.distance_to(AXIS) > 90.0 or lc[r * n + c] & 127 == GroundPaint.WATER:
				continue
			var p := to_plan(uv)
			if Mall.away(p, ring) < 3.0 or more.any(func(o): return Mall.away(p, o) < 1.0):
				lc[r * n + c] |= GroundPaint.NO_VEG
	t.lc = lc


## Take the map's own Capitol away, and the skylights of Heritage Hall beside it, which are a building there too.
static func uncover(t: Dictionary) -> void:
	if not is_here(t) or t.has("cap") or not t.vec.has("buildings"):
		return
	var ring := outline()
	t.vec.buildings = (t.vec.buildings as Array).filter(func(b):
		var o := InteriorBuilder._ring(b)
		if o.size() < 3:
			return true
		var c := Vector2.ZERO
		for p in o:
			c += p / o.size()
		var q := to_plan(c)
		if q.length() > 90.0:
			return true
		return Mall.away(q, ring) > 2.0 and not HERITAGE.grow(3.0).has_point(q))


const HERITAGE := Rect2(-52.0, 10.0, 12.0, 53.0)       ## where the underground visitors' hall has its skylights


## Put it on its tile.
static func prepare(t: Dictionary) -> void:
	if not is_here(t) or t.has("cap") or t.get("open_water", false):
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var o := []
	for p in outline():
		var q := to_tile(p)
		o.append_array([q.x, q.y])
	var ring := InteriorBuilder._ring({"o": o})
	t["cap"] = t.vec.buildings.size()
	t.vec.buildings.append({"o": o, "i": [], "c": "government", "b": Z - 1.0, "t": Z + HIGH_ROOF, "r": McFatface._flat_roof(ring), "cap": true})


## No signs of offices on it: it has its own.
static func rename(buildings: Array, listings: Dictionary) -> void:
	for bi in buildings.size():
		if buildings[bi].has("cap"):
			listings.erase(bi)


## The plan InteriorBuilder.plan_building() gives a building: the doors, two leaves each.
static func plan_doors(t: Dictionary, ring: PackedVector2Array, area: float) -> Dictionary:
	var out := []
	for q in ring.size():
		var a := to_plan(ring[q])
		var c := to_plan(ring[(q + 1) % ring.size()])
		for level_ in FLOORS.size():
			for d: Array in doors_in(a.snapped(Vector2(0.05, 0.05)), c.snapped(Vector2(0.05, 0.05)), level_):
				for leaf in 2:
					var e := InteriorBuilder._door_at(ring, area, q, float(d[0]) - InteriorBuilder.DOOR_W + leaf * InteriorBuilder.DOOR_W, Z + float(FLOORS[level_]), t)
					e.a += e["in"] * GLASS
					e.c += e["in"] * GLASS
					e["use"] = "in"
					e["gate"] = d[3]
					e["ground"] = Z + (float(FLOORS[level_]) if level_ > 0 else GROUND)
					e["level"] = true
					e["look"] = Color(LEAF_WOOD, (InteriorBuilder.DOOR_HALF_GLASS + 8) / 16.0)
					if leaf == 1:
						# Hinged on the other side: a pair opens in the middle.
						e.a += e.e * InteriorBuilder.DOOR_W
						e.e = -e.e
					out.append(e)
	if out.is_empty():
		return {}
	var order := ["front", "north", "south", "west", "ground", "balcony"]
	out.sort_custom(func(x, y): return order.find(x.gate) < order.find(y.gate))
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	plan["cap"] = true
	return plan


## What Facade.plan() says about a building, but there are no windows of Facade's in it.
static func look(ring: PackedVector2Array, plan: Dictionary, id: float) -> Dictionary:
	var walls := []
	for q in ring.size():
		walls.append({"n": 0, "bw": 1.0, "g": Facade.NONE, "u": Facade.NONE, "seg": ring[q].distance_to(ring[(q + 1) % ring.size()]), "from": 0, "first": 0})
	var stone := S.tint(S.SANDSTONE, Color(0.80, 0.74, 0.62))
	var out := {"id": id, "kind": KIND, "floor": Z, "floors": 5, "storey": 6.0, "rnd": 1, "masonry": true, "top": HIGH_ROOF, "walls": walls,
		"finish": {"wall": stone, "base": stone, "base_h": 0.0, "roof": S.tint(S.ROOF_COPPER, Color(0.4, 0.4, 0.36)), "gable": stone}}
	if not plan.is_empty():
		plan["facade"] = out
	return out
