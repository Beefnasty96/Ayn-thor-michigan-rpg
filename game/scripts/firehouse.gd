class_name Firehouse
extends RefCounted
## Every real fire station in Michigan (res://data/fire, tools/fire_stations.py), built like the hospitals of its real wings: a set of
## Hospital's (see there how a site gets into the map), called SET. About 150 police stations that are fire stations too have the same
## hall for the engines ("e" in one of their wings). Here is what is special: the big doors, which engine stands behind each, walls
## and windows. FireRooms divides the rest, FireFurnish furnishes it, FireExterior builds what is outside.
## "k" of a site: c city, t township, a airport. A wing with "e" is the hall: [[wall, doors], ...], the first is the front.

const SET := "fire"
const KIND := "fire_station"

## Walls, "l" in the data, see Hospital.LOOKS.
const LOOKS := {
	"red": [[Surfaces.BRICK, Color(0.58, 0.30, 0.23)], [Surfaces.CONCRETE_PANEL, Color(0.74, 0.71, 0.66)], 0.8, Facade.PUNCHED],
	"brown": [[Surfaces.BRICK_BLEND, Color(0.50, 0.37, 0.29)], [Surfaces.CMU_SPLIT, Color(0.64, 0.58, 0.50)], 1.0, Facade.PUNCHED],
	"tan": [[Surfaces.BRICK, Color(0.76, 0.65, 0.51)], [Surfaces.BRICK, Color(0.52, 0.29, 0.22)], 1.0, Facade.PUNCHED],
	"stone": [[Surfaces.ASHLAR, Color(0.76, 0.71, 0.62)], [Surfaces.RUSTICATED, Color(0.62, 0.58, 0.52)], 1.0, Facade.PUNCHED],
	"block": [[Surfaces.CMU_SPLIT, Color(0.72, 0.65, 0.55)], [Surfaces.CMU_SPLIT, Color(0.52, 0.27, 0.21)], 1.2, Facade.PUNCHED],
	"white": [[Surfaces.CMU_PAINTED, Color(0.87, 0.86, 0.82)], [Surfaces.CMU_PAINTED, Color(0.60, 0.13, 0.11)], 1.0, Facade.PUNCHED],
	"oldred": [[Surfaces.BRICK_OLD, Color(0.55, 0.30, 0.23)], [Surfaces.RUSTICATED, Color(0.64, 0.59, 0.52)], 1.2, Facade.PUNCHED],
	"cream": [[Surfaces.BRICK, Color(0.80, 0.73, 0.58)], [Surfaces.RUSTICATED, Color(0.60, 0.55, 0.48)], 1.0, Facade.PUNCHED],
	"panel": [[Surfaces.CONCRETE_PANEL, Color(0.80, 0.78, 0.73)], [Surfaces.CMU_SPLIT, Color(0.60, 0.57, 0.52)], 1.0, Facade.OFFICE],
	"metal": [[Surfaces.BOX_RIB, Color(0.77, 0.74, 0.65)], [Surfaces.CMU_SPLIT, Color(0.58, 0.54, 0.48)], 1.1, Facade.PUNCHED],
	"metalred": [[Surfaces.BOX_RIB, Color(0.58, 0.15, 0.13)], [Surfaces.BOX_RIB, Color(0.80, 0.79, 0.75)], 1.0, Facade.PUNCHED],
	"metalwhite": [[Surfaces.BOX_RIB, Color(0.86, 0.86, 0.83)], [Surfaces.BOX_RIB, Color(0.58, 0.15, 0.13)], 1.0, Facade.PUNCHED],
}
const ROOFS := {"metal": Color(0.34, 0.28, 0.23), "metalred": Color(0.74, 0.73, 0.70), "metalwhite": Color(0.52, 0.14, 0.12)}
const SHINGLES := [Color(0.36, 0.33, 0.31), Color(0.42, 0.35, 0.29), Color(0.30, 0.31, 0.33), Color(0.45, 0.26, 0.21)]

const NOSE := 1.15                 ## from the door to the bumper of an engine, if there is room
const BEHIND := 0.9                ## free behind it, the same
const MOST := 3                    ## engines at one station, at least one


## Is this the hall with the engines?
static func is_hall(b: Dictionary) -> bool:
	return Hospital.is_wing(b) and b.hosp.w.has("e")


## A number for one station, the same in every game.
static func luck(h: Dictionary, what: Variant) -> int:
	return absi(hash([h.x, h.y0, what]))


## The color of its engines, and with it of its doors and signs: red nearly everywhere.
static func paint(h: Dictionary) -> String:
	if h.k == "a":
		return "lime"
	var n := luck(h, "paint") % 100
	return "engine_red" if n < 80 else ("engine_white" if n < 87 else ("lime" if n < 94 else "engine_dark"))


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l, LOOKS.red).duplicate(true)
	var n := luck(h, "walls")
	var c: Color = out[0][1]
	out[0][1] = Color.from_hsv(fposmod(c.h + (n % 7 - 3) * 0.005, 1.0), clampf(c.s * (0.85 + (n / 7 % 5) * 0.08), 0.0, 1.0), clampf(c.v * (0.93 + (n / 35 % 6) * 0.025), 0.0, 1.0))
	return out


## Roof of a wing with a pitched one.
static func roof(b: Dictionary) -> Color:
	var h: Dictionary = b.hosp.h
	if ROOFS.has(h.l):
		return Surfaces.tint(Surfaces.ROOF_SEAM, ROOFS[h.l])
	var n := luck(h, "roof")
	return Surfaces.tint(Surfaces.ROOF_SEAM, Color(0.46, 0.15, 0.13)) if n % 5 == 0 else Surfaces.tint(Surfaces.SHINGLE_ARCH, SHINGLES[n / 5 % 4])


## The roof of a wing: its data has the whole building's rectangle where one roof lies over a building that was cut in two.
static func pitch(b: Dictionary, t: Dictionary) -> void:
	var w: Dictionary = b.hosp.w
	if w.has("gr"):
		b.g = []
		for q in [0, 2, 4, 6, 0]:
			var p := Hospital._local(t, b.hosp.h, Vector2(w.gr[q], w.gr[q + 1]))
			b.g.append_array([p.x, p.y])
	if w.has("eave"):
		var narrow := minf(Vector2(b.g[0], b.g[1]).distance_to(Vector2(b.g[2], b.g[3])), Vector2(b.g[2], b.g[3]).distance_to(Vector2(b.g[4], b.g[5])))
		b.e = float(b.hosp.z) + float(w.eave)
		b.t = float(b.e) + clampf(narrow * 0.21, 1.0, 3.4)


# ------------------------------------------------------------------ the big doors

## Doors along one wall: [how far along the wall each starts, how wide they are, how high].
static func openings(long: float, n: int, storey: float, most := Vector2(3.75, 3.75)) -> Array:
	var bw := (long - 2.0 * Facade.MARGIN) / n
	var wide := minf(most.x, bw - 0.65) if n > 1 else minf(most.x + 0.35, bw - 0.4)
	return [range(n).map(func(i): return Facade.MARGIN + (i + 0.5) * bw - wide * 0.5), wide, minf(most.y, storey - 0.45)]


## All doors engines go through: those to the street, and at the back where they drive in.
static func engine_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var out := []
	var h: Dictionary = b.hosp.h
	var fl: float = b.hosp.z
	var police: bool = h.set == Justice.KIND
	var colors := [Color(0.66, 0.11, 0.09), Color(0.66, 0.11, 0.09), Color(0.86, 0.85, 0.81), Color(0.58, 0.60, 0.62), Color(0.30, 0.10, 0.09), Color(0.22, 0.23, 0.25)]
	if h.set == Military.SET:
		colors = Military.DOORS
	var leaf := Color(colors[luck(h, "doors") % 6], InteriorBuilder.DOOR_SECTIONS / 16.0)
	var e: Array = b.hosp.w.e
	for k in e.size():
		var q := int(e[k][0])
		if q >= ring.size():
			continue
		var o := openings(ring[q].distance_to(ring[(q + 1) % ring.size()]), int(e[k][1]), Hospital.storey(b), Vector2(b.hosp.w.get("dw", 3.75), b.hosp.w.get("dh", 3.75)))
		for i in int(e[k][1]):
			var d := InteriorBuilder._door_at(ring, area, q, o[0][i], fl, t, o[1])
			var behind: Vector2 = d.c - d["in"]
			if not Rect2(0, 0, Hospital.TILE, Hospital.TILE).has_point(behind):
				d.ground = fl - 0.16               # (level() brings it up)
				d["level"] = true
			elif k > 0 and absf(fl - float(d.ground)) > 0.8:
				continue
			d.merge({"use": "bays" if k == 0 else "back", "n": i, "w": o[1], "h": o[2], "bay": true, "stay": true, "look": leaf,
				"up": luck(h, [k, i, "up"]) % 100 < (34 if k == 0 else 12) and not police})
			out.append(d)
	return out


## How many engines a station has: one to three, more where there are more doors, and one door may be left empty.
static func count(h: Dictionary, doors: int) -> int:
	return clampi(mini(doors, MOST) - (1 if luck(h, "engines") % 100 < 35 else 0), 1, MOST)


## How far it is from a door to the wall across from it, INF if there is none.
static func depth(ring: PackedVector2Array, d: Dictionary) -> float:
	var into: Vector2 = d["in"]
	var side := Vector2(into.y, -into.x)
	var deep := INF
	for x: float in [-1.3, 0.0, 1.3]:
		for q in ring.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(d.c + side * x + into * 0.3, d.c + side * x + into * 80.0, ring[q], ring[(q + 1) % ring.size()])
			if hit != null:
				deep = minf(deep, (hit as Vector2).distance_to(d.c + side * x))
	return deep


## What stands behind the doors to the street: [{"kind", "at": its middle, "to": the way it looks, "deep", "wide"}, ...], in the tile.
static func engines(b: Dictionary, doors: Array) -> Array:
	var h: Dictionary = b.hosp.h
	var ring := InteriorBuilder._ring(b)
	var out := []
	var front: Array = doors.filter(func(d): return d.get("use", "") == "bays")
	# (The first engine is behind a door in the middle, the others beside it.)
	front.sort_custom(func(p, q): return absf(float(p.n) - (front.size() - 1) * 0.5) < absf(float(q.n) - (front.size() - 1) * 0.5))
	var had := {}
	var most := count(h, front.size())
	# (Where none fits: closer to the walls, and behind the doors at the back.)
	var tries := front.map(func(d): return [d, NOSE, BEHIND])
	for d: Dictionary in front + doors.filter(func(d): return d.get("use", "") == "back"):
		tries.append([d, 0.45, 0.35])
	for i in tries.size():
		if out.size() >= most or i >= front.size() and not out.is_empty():
			break
		var d: Dictionary = tries[i][0]
		var nose: float = tries[i][1]
		var into: Vector2 = d["in"]
		var deep := depth(ring, d)
		if deep == INF:
			continue
		var kind := _which(h, out.size(), deep - nose - float(tries[i][2]), d, had)
		if kind == "":
			continue
		had[kind] = int(had.get(kind, 0)) + 1
		var shape: Dictionary = CarCatalog.SHAPES[CarCatalog.ALL[kind].shape]
		out.append({"kind": kind, "at": d.c + into * (nose + float(shape.long) * 0.5), "to": -into, "deep": float(shape.long), "wide": float(shape.wide), "door": d, "n": i * 2})
	if out.is_empty() and not front.is_empty():
		# The hall is too small for any: it waits outside.
		var d: Dictionary = front[0]
		var shape: Dictionary = CarCatalog.SHAPES[CarCatalog.ALL.fire_brush.shape]
		out.append({"kind": "fire_brush", "at": d.c - d["in"] * (1.4 + float(shape.long) * 0.5), "to": -(d["in"] as Vector2), "deep": float(shape.long), "wide": float(shape.wide), "door": d, "n": 0, "outside": true})
	return out


static func _which(h: Dictionary, i: int, room: float, d: Dictionary, had: Dictionary) -> String:
	var city: bool = h.k == "c" or h.set == Justice.KIND
	var order: Array
	match i:
		0: order = ["fire_pumper"]
		1: order = ["fire_ladder", "fire_rescue"] if city else ["fire_tanker"]
		_: order = [["fire_rescue", "fire_brush", "fire_pumper"], ["fire_brush", "fire_rescue", "fire_brush"]][0 if city else 1].slice(luck(h, i) % 3)
	if i == 1 and city and had.has("fire_ladder"):
		order = ["fire_rescue"]
	for kind: String in order + ["fire_pumper", "fire_rescue", "fire_brush"]:
		var shape: Dictionary = CarCatalog.SHAPES[CarCatalog.ALL[kind].shape]
		if float(shape.long) <= room and float(shape.wide) + 0.35 <= float(d.w) and float(shape.high) + 0.05 <= float(d.h):
			return kind
	return ""


## Where the engines stand, in the frame of the rooms: no stairs and no furniture there. Also before doors without one.
static func lanes(plan: Dictionary, fr: InteriorBuilder.Frame) -> Array:
	var out := []
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if not d.get("bay", false) or not d.get("use", "") in ["bays", "back"]:
			continue
		var deep := 2.6 if d.use == "back" else 4.0
		for e: Dictionary in plan.get("engines", []):
			if not e.has("outside") and e.door.use == d.use and int(e.door.n) == int(d.n):
				deep = maxf(deep, (e.at as Vector2).distance_to(d.c) + float(e.deep) * 0.5 + 0.5)
		var side: Vector2 = d.e * (minf(float(d.w), 3.4) * 0.5)
		var r := Rect2(fr.to_f(d.c - side), Vector2.ZERO)
		for p: Vector2 in [d.c + side, d.c - side + d["in"] * deep, d.c + side + d["in"] * deep]:
			r = r.expand(fr.to_f(p))
		out.append(r)
	return out


# ------------------------------------------------------------------ windows and rooms

## The windows of each wall, for Facade.layout. Over the big doors one for each.
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var st: int = look(b)[3]
	var o: Array = b.o
	var n := o.size() / 2
	var out := []
	var hall_ := is_hall(b)
	for q in n:
		var seg := Vector2(o[q * 2], o[q * 2 + 1]).distance_to(Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1]))
		var n_ := luck(b.hosp.h, [b.hosp.id, q]) % 100
		if hall_:
			out.append([Facade.HIGH if seg > 6.0 and n_ < 55 else Facade.NONE, st])
		elif b.hosp.w.u[0] in ["store", "tower"]:
			out.append([Facade.NONE, st if n_ < 50 else Facade.NONE])
		else:
			out.append([st if seg > 9.0 or n_ < 55 else Facade.NONE, st])
	if hall_:
		for e: Array in b.hosp.w.e:
			if int(e[0]) < n:
				out[int(e[0])] = [Facade.NONE, st, int(e[1])]
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") == "main" and not hall_:
			out[d.q][0] = Facade.FRONT
	return out


## How floor k is divided, see InteriorBuilder.build.
static func style(b: Dictionary, region: Rect2, area: float, k: int) -> String:
	if k == 0 and is_hall(b):
		return "hall"
	return "corridor" if FloorPlanner.corridor_fits(region.size) and area > 110.0 else "rooms"


static func hall(region: Rect2, front: int) -> Array:
	return [FloorPlanner.cell(region, "fs_bay", front, {"hub": true, "big": true})]


static func class_of(_bld: Dictionary) -> String:
	return KIND
