class_name Airports
extends RefCounted
## Terminals, hangars, freight halls, museums and offices at the airports of Michigan (res://data/airports, tools/airports.py), built like
## the hospitals of their real wings: a set of Hospital's (see there how a site gets into the map), called SET. The ground they stand on
## and the planes outside are Airfields'. AirportRooms divides them, AirportFurnish furnishes them, AirportExterior builds what is outside:
## jet bridges one walks through to the planes, names, canopies. Control towers are models of AirportKit.
## "k" of a site: t terminal, g for private planes (FBO), h hangar, n row of small hangars, x freight, m museum, o office.

const SET := "airport"
const KIND := "airport"
const TOWERS := "res://data/airports/towers.json"
const GATE := "gate"               ## what an opening to a jet bridge leads to
const GATE_W := 1.7

## Walls, "l" in the data, see Hospital.LOOKS.
const LOOKS := {
	"glass": [[Surfaces.METAL_PANEL, Color(0.74, 0.76, 0.78)], [Surfaces.GRANITE, Color(0.42, 0.42, 0.44)], 0.3, Facade.CURTAIN],
	"panel": [[Surfaces.METAL_PANEL, Color(0.82, 0.81, 0.77)], [Surfaces.CMU_SPLIT, Color(0.58, 0.54, 0.48)], 0.9, Facade.OFFICE],
	"stone": [[Surfaces.LEDGESTONE, Color(0.62, 0.57, 0.49)], [Surfaces.LEDGESTONE, Color(0.52, 0.48, 0.42)], 1.1, Facade.OFFICE],
	"brick": [[Surfaces.BRICK, Color(0.60, 0.36, 0.27)], [Surfaces.CONCRETE_PANEL, Color(0.72, 0.69, 0.63)], 0.9, Facade.OFFICE],
	"wood": [[Surfaces.WOOD_CLADDING, Color(0.58, 0.42, 0.28)], [Surfaces.LEDGESTONE, Color(0.52, 0.48, 0.43)], 1.2, Facade.OFFICE],
	"metalwhite": [[Surfaces.BOX_RIB, Color(0.86, 0.86, 0.83)], [Surfaces.BOX_RIB, Color(0.28, 0.38, 0.52)], 1.0, Facade.PUNCHED],
	"metaltan": [[Surfaces.BOX_RIB, Color(0.77, 0.71, 0.59)], [Surfaces.BOX_RIB, Color(0.42, 0.31, 0.23)], 1.0, Facade.PUNCHED],
	"metalgray": [[Surfaces.BOX_RIB, Color(0.66, 0.68, 0.69)], [Surfaces.CMU_SPLIT, Color(0.54, 0.52, 0.49)], 1.0, Facade.PUNCHED],
	"metalgreen": [[Surfaces.BOX_RIB, Color(0.42, 0.54, 0.44)], [Surfaces.BOX_RIB, Color(0.80, 0.79, 0.74)], 1.0, Facade.PUNCHED],
	"metalblue": [[Surfaces.BOX_RIB, Color(0.36, 0.48, 0.62)], [Surfaces.BOX_RIB, Color(0.84, 0.84, 0.82)], 1.0, Facade.PUNCHED],
	"metalred": [[Surfaces.BOX_RIB, Color(0.56, 0.20, 0.16)], [Surfaces.BOX_RIB, Color(0.82, 0.81, 0.77)], 1.0, Facade.PUNCHED],
	"block": [[Surfaces.CMU_PAINTED, Color(0.82, 0.80, 0.74)], [Surfaces.CMU_PAINTED, Color(0.40, 0.46, 0.52)], 1.1, Facade.PUNCHED],
	"brickhangar": [[Surfaces.BRICK_OLD, Color(0.56, 0.33, 0.25)], [Surfaces.BRICK_OLD, Color(0.50, 0.29, 0.22)], 1.0, Facade.PUNCHED],
}
const ROOFS := {"metalwhite": Color(0.62, 0.64, 0.65), "metaltan": Color(0.42, 0.31, 0.23), "metalgray": Color(0.50, 0.52, 0.53), "metalgreen": Color(0.70, 0.71, 0.68), "metalblue": Color(0.70, 0.72, 0.73),
	"metalred": Color(0.66, 0.66, 0.64), "block": Color(0.46, 0.47, 0.47), "brickhangar": Color(0.40, 0.41, 0.41)}
const SHINGLES := [Color(0.36, 0.33, 0.31), Color(0.42, 0.35, 0.29), Color(0.30, 0.31, 0.33), Color(0.28, 0.36, 0.33)]

const SIGNS := [Color(0.10, 0.22, 0.44), Color(0.12, 0.34, 0.40), Color(0.44, 0.12, 0.14), Color(0.14, 0.34, 0.22), Color(0.22, 0.24, 0.28), Color(0.16, 0.30, 0.52)]

static var _towers := {}           ## tile -> [as in the file, ...]
static var _read := false
static var _lock := Mutex.new()


## A number for one site, the same in every game.
static func luck(h: Dictionary, what: Variant) -> int:
	return absi(hash([h.x, h.y0, what]))


## What is on floor k of a wing.
static func use_of(b: Dictionary, k: int) -> String:
	var u: Array = b.hosp.w.u
	return String(u[mini(k, u.size() - 1)])


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l, LOOKS.metalwhite).duplicate(true)
	var n := luck(h, "walls")
	var c: Color = out[0][1]
	out[0][1] = Color.from_hsv(fposmod(c.h + (n % 7 - 3) * 0.005, 1.0), clampf(c.s * (0.85 + (n / 7 % 5) * 0.08), 0.0, 1.0), clampf(c.v * (0.93 + (n / 35 % 6) * 0.025), 0.0, 1.0))
	if String(h.l).begins_with("metal") and n % 3 == 0:
		out[1] = out[0]                # painted in one color down to the ground
	return out


## The colors of its signs: [the first, the second].
static func colors(h: Dictionary) -> Array:
	return [SIGNS[absi(hash([h.c, "sign"])) % SIGNS.size()], Color(0.86, 0.86, 0.82)]


## Who flies from here: numbers in PlaneKit.AIRLINES. One at small airports, more where there are more gates.
static func airlines(h: Dictionary) -> Array:
	var all := [0, 3, 4, 5, 6, 7]
	var n: int = {"DTW": 6, "GRR": 6, "FNT": 3, "LAN": 3, "TVC": 4, "AZO": 2, "MBS": 2, "MQT": 2}.get(String(h.c), 1)
	var first := 0 if h.c == "DTW" else absi(hash([h.c, "airline"])) % all.size()
	var out := []
	for q in n:
		out.append(all[(first + q) % all.size()])
	return out


static func roof(b: Dictionary) -> Color:
	var h: Dictionary = b.hosp.h
	if ROOFS.has(h.l):
		return Surfaces.tint(Surfaces.ROOF_SEAM, ROOFS[h.l])
	return Surfaces.tint(Surfaces.ROOF_SEAM if h.l == "wood" else Surfaces.SHINGLE_ARCH, SHINGLES[luck(h, "roof") % 4])


static func class_of(bld: Dictionary) -> String:
	return "hangar" if bld.w.any(func(w): return w.has("e")) else "terminal"


# ------------------------------------------------------------------ the big doors

## The doors of hangars and freight halls: they say for themselves where they are. Some stand open.
static func hangar_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var out := []
	var h: Dictionary = b.hosp.h
	var fl: float = b.hosp.z
	var wall: Color = look(b)[0][1]
	var colors := [Color(0.84, 0.84, 0.81), wall.lightened(0.12), Color(0.60, 0.62, 0.64), wall.darkened(0.18), Color(0.80, 0.79, 0.74)]
	var leaf := Color(colors[luck(h, "doors") % 5], InteriorBuilder.DOOR_SECTIONS / 16.0)
	var often: int = {"h": 26, "n": 11, "x": 40, "m": 0}.get(String(h.k), 20)
	var all_up := luck(h, "all") % 100 < 40            # every leaf of one wide opening
	var e: Array = b.hosp.w.e
	for k in e.size():
		var q := int(e[k][0])
		if q >= ring.size():
			continue
		for i in int(e[k][1]):
			var d := InteriorBuilder._door_at(ring, area, q, e[k][4][i], fl, t, e[k][2])
			var behind: Vector2 = d.c - d["in"]
			if not Rect2(0, 0, Hospital.TILE, Hospital.TILE).has_point(behind):
				d.ground = fl - 0.10
				d["level"] = true
			d.merge({"use": "bays" if k == 0 else "back", "n": i, "w": float(e[k][2]), "h": float(e[k][3]), "bay": true, "stay": true, "look": leaf,
				"up": luck(h, [k, 0 if h.k == "h" and all_up else i, "up"]) % 100 < often})
			out.append(d)
	return out


## Where planes stand and come in, in the frame of the rooms: nothing else there. plan: with "planes" (see stand()).
static func lanes(plan: Dictionary, fr: InteriorBuilder.Frame) -> Array:
	var out := []
	for ring: PackedVector2Array in plan.get("planes", []):
		var r := Rect2(fr.to_f(ring[0]), Vector2.ZERO)
		for p in ring:
			r = r.expand(fr.to_f(p))
		out.append(r)
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") in ["bays", "back"]:
			var side: Vector2 = d.e * (float(d.w) * 0.5)
			var deep := 4.0 if float(d.w) < 5.0 else 2.4
			var r := Rect2(fr.to_f(d.c - side), Vector2.ZERO)
			for p: Vector2 in [d.c + side, d.c - side + d["in"] * deep, d.c + side + d["in"] * deep]:
				r = r.expand(fr.to_f(p))
			out.append(r)
	return out


## Gates of a wing on the floor of a room: [{"c", "in": in its frame, "ref"}, ...].
static func gates(plan: Dictionary, fr: InteriorBuilder.Frame, k: int) -> Array:
	return plan.get("links", []).filter(func(l): return l.has("gate") and int(l.k) == k).map(func(l): return {"c": fr.to_f(l.c), "in": fr.dir_f(l.in).normalized(), "ref": l.ref})


## The openings to jet bridges, for the links of a wing (Hospital._wing).
static func gate_links(h: Dictionary, bi: int, wi: int, ring: PackedVector2Array, at: Vector2i) -> Array:
	var out := []
	var o: Array = h.bld[bi].w[wi].o
	var turn := InteriorBuilder._signed_area(ring) > 0.0
	for n in h.gates.size():
		var g: Array = h.gates[n]
		if int(g[0]) != bi or int(g[1]) != wi:
			continue
		var hit := Hospital._on_wall(o, Vector2(g[2], g[3]))
		var q: int = hit[0]
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var seg := a.distance_to(b)
		if seg < GATE_W + 0.8:
			continue
		var e := (b - a).normalized()
		var s := clampf(float(hit[1]) - GATE_W * 0.5, 0.4, seg - GATE_W - 0.4)
		out.append({"q": q, "s": s, "w": GATE_W, "e": e, "in": Vector2(-e.y, e.x) if turn else Vector2(e.y, -e.x), "c": a + e * (s + GATE_W * 0.5), "k": int(g[5]), "n": 1, "first": true,
			"to": "%s_%d" % [GATE, n], "tile": at, "gate": n, "ref": String(g[10])})
	return out


## A side door where a jet bridge goes out on the same floor moves along the wall, as little as it can.
static func beside_gates(d: Dictionary, links: Array, ring: PackedVector2Array, area: float, fl: float, t: Dictionary) -> Dictionary:
	var ways := links.filter(func(l): return l.has("gate") and int(l.k) == 0 and l.q == d.q)
	var seg := ring[d.q].distance_to(ring[(int(d.q) + 1) % ring.size()])
	for n in 40:
		var s := float(d.s) + (n + 1) / 2 * (0.5 if n % 2 == 0 else -0.5)
		if s < 0.3 or s > seg - 1.3 or ways.any(func(l): return s < float(l.s) + float(l.w) + 1.6 and s + InteriorBuilder.DOOR_W > float(l.s) - 1.6):
			continue
		return d if n == 0 else InteriorBuilder._door_at(ring, area, d.q, s, fl, t)
	return d


# ------------------------------------------------------------------ what is a model: planes in the hangars, control towers

static func _load_towers() -> void:
	_lock.lock()
	if not _read:
		_read = true
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TOWERS)) if FileAccess.file_exists(TOWERS) else null
		for e: Array in (d if d is Array else []):
			var k := Vector2i(floori(float(e[0]) / Hospital.TILE), floori(float(e[1]) / Hospital.TILE))
			if not _towers.has(k):
				_towers[k] = []
			_towers[k].append(e)
	_lock.unlock()


## The control towers on a tile, as in the file.
static func towers(k: Vector2i) -> Array:
	_load_towers()
	return _towers.get(k, [])


## The map's own building where one of our towers stands. Before the buildings get their numbers.
static func clear(t: Dictionary) -> void:
	if not t.vec.has("buildings") or t.has("hosp"):
		return
	for e: Array in towers(Vector2i(t.i, t.j)):
		if int(e[5]) == 1:
			var p := McFatface._local(t, e[0], e[1])
			var bi := McFatface._building_at(t.vec.buildings, p)
			if bi >= 0:
				t.vec.buildings.remove_at(bi)
	_raise_roofs(t)


## The map has the roofs over the drive before a terminal as solid blocks. Here they stand on posts (AirportExterior._drive_roof),
## which find them in t.drive_roofs: site -> buildings.
static func _raise_roofs(t: Dictionary) -> void:
	var out := {}
	for h: Dictionary in Hospital.near(Vector2i(t.i, t.j), 60.0, SET):
		if h.k != "t":
			continue
		var rings := []
		for bld: Dictionary in h.bld:
			for w: Dictionary in bld.w:
				rings.append(Hospital._outline(t, h, w))
		for b: Dictionary in t.vec.buildings:
			if not String(b.c) in ["roof", "canopy", "carport"] or b.has("sky"):
				continue
			var ring := InteriorBuilder._ring(b)
			if ring.size() < 3 or not rings.any(func(r): return _is_close(r, ring, 32.0)):
				continue
			b["sky"] = "canopy"
			b.t = maxf(float(b.t), float(b.b) + 4.2)
			b.b = float(b.t) - 0.75
			out.get_or_add(h.key, []).append(b)
	t["drive_roofs"] = out


## The outlines of those roofs.
static func roofed(t: Dictionary) -> Array:
	var out := []
	for list: Array in (t.get("drive_roofs", {}) as Dictionary).values():
		for b: Dictionary in list:
			out.append(InteriorBuilder._ring(b))
	return out


## Before the bridges are built: jet bridges are on the map as footbridges too, on wooden legs under ours.
static func clear_ways(t: Dictionary) -> void:
	if not t.vec.has("roads"):
		return
	var gates_ := []
	for h: Dictionary in Hospital.near(Vector2i(t.i, t.j), 60.0, SET):
		for g: Array in h.gates:
			gates_.append(Hospital._local(t, h, Vector2(g[2], g[3])))
	if gates_.is_empty():
		return
	t.vec.roads = (t.vec.roads as Array).filter(func(r: Dictionary) -> bool:
		if not r.has("br") or not String(r.c) in BridgeBuilder.FOOT or r.p.size() < 6:
			return true
		var ends := [Vector2(r.p[0], r.p[1]), Vector2(r.p[-3], r.p[-2])]
		return (ends[0] as Vector2).distance_to(ends[1]) > 70.0 or not gates_.any(func(g: Vector2) -> bool: return minf(g.distance_to(ends[0]), g.distance_to(ends[1])) < 14.0))


static func _is_close(a: PackedVector2Array, b: PackedVector2Array, far: float) -> bool:
	for p in b:
		for q in a.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a[q], a[(q + 1) % a.size()])) < far:
				return true
	return false


static func plane_name(type: int, look_: int, way := 0) -> String:
	var kind: String = PlaneKit.TYPES[type]
	return "air_%s_%d_%d" % [kind, look_ % PlaneKit.looks(kind), way]


## Puts them into the plan of an airfield's tile (Airfields.plan).
static func stand(t: Dictionary, out: Dictionary, near: bool) -> void:
	var k := Vector2i(t.i, t.j)
	for e: Array in towers(k):
		var p := McFatface._local(t, e[0], e[1])
		var it := Campgrounds._put(t, out, "air_tower_%d_%d" % [roundi(float(e[3]) * 10.0), roundi(float(e[4]) * 10.0)], p, Hospital._way(e[2]), "tower/%s" % e[7], true)
		it.room = "control tower"
		it.tower = true
	if not near:
		return
	for h: Dictionary in Hospital.near(k, 0.0, SET):
		for n in h["in"].size():
			var e: Array = h["in"][n]
			var p := Hospital._local(t, h, Vector2(e[1], e[2]))
			if not Rect2(0, 0, Hospital.TILE, Hospital.TILE).has_point(p):
				continue
			var it := Campgrounds._put(t, out, plane_name(int(e[0]), int(e[4])), p, Hospital._way(e[3]), "%s/in%d" % [h.key, n], true)
			it.at.origin.y = float(e[5]) + 0.01
			it.room = "airplane"
			it.within = true


## The places of the planes inside a wing, for its plan: outlines in the tile.
static func planes_in(b: Dictionary, t: Dictionary) -> Array:
	var out := []
	var h: Dictionary = b.hosp.h
	var ring := InteriorBuilder._ring(b)
	for e: Array in h["in"]:
		var p := Hospital._local(t, h, Vector2(e[1], e[2]))
		if not Geometry2D.is_point_in_polygon(p, ring):
			continue
		var at := Transform3D(Campgrounds._facing(Hospital._way(e[3])), Vector3(p.x, 0.0, p.y))
		var box := CampModels.of(plane_name(int(e[0]), int(e[4]))).box.grow(0.15)
		var foot := PackedVector2Array()
		for c: Vector2 in [Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.position.z), Vector2(box.end.x, box.end.z), Vector2(box.position.x, box.end.z)]:
			var q := at * Vector3(c.x, 0.0, c.y)
			foot.append(Vector2(q.x, q.z))
		out.append(foot)
	return out


# ------------------------------------------------------------------ windows and rooms

## The windows of each wall, for Facade.layout: [street level, above].
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var st: int = look(b)[3]
	var o: Array = b.o
	var n := o.size() / 2
	var out := []
	var low := use_of(b, 0)
	var high := use_of(b, 1) if b.hosp.w.f > 1 else ""
	for q in n:
		var seg := Vector2(o[q * 2], o[q * 2 + 1]).distance_to(Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1]))
		var n_ := luck(h, [b.hosp.id, q]) % 100
		out.append([_window(low, st, seg, n_, h.k == "t"), _window(high, st, seg, n_, h.k == "t") if high != "" else Facade.NONE])
	if b.hosp.w.has("e"):
		for e: Array in b.hosp.w.e:
			if int(e[0]) < n:
				out[int(e[0])][0] = Facade.NONE
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") == "main" and h.k in ["t", "g", "m"]:
			out[d.q][0] = Facade.CURTAIN if st == Facade.CURTAIN else Facade.FRONT
	return out


## `hall`: at a terminal, whose halls have glass from wall to wall.
static func _window(use: String, st: int, seg: float, n: int, hall := false) -> int:
	match use:
		"front", "land", "whole", "gates", "lounge", "food", "claim", "security":
			if use in ["claim", "security"] and st != Facade.CURTAIN:
				return st if n < 50 else Facade.NONE
			return Facade.CURTAIN if st == Facade.CURTAIN or seg > 9.0 and hall else Facade.FRONT if seg > 7.0 else st
		"ramp", "freight": return Facade.HIGH if seg > 9.0 and n < 55 else Facade.NONE
		"hangar": return Facade.HIGH if seg > 14.0 and n < 45 else Facade.NONE
		"museum": return Facade.HIGH if seg > 14.0 and n < 40 else Facade.NONE
		"row", "ap_store": return Facade.NONE
	return st if seg > 8.0 or n < 60 else Facade.NONE


## How floor k is divided, see InteriorBuilder.build.
static func style(b: Dictionary, region: Rect2, area: float, k: int) -> String:
	if AirportRooms.HALLS.has(use_of(b, k)):
		return "hall"
	return "corridor" if FloorPlanner.corridor_fits(region.size) and area > 110.0 else "rooms"
