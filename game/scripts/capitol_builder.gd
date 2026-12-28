class_name CapitolBuilder
extends CapitolKit
## The inside of the State Capitol: the rotunda with its floor of glass, its galleries and the dome over it, the grand stairs, the chambers
## of the House and the Senate, the Governor's rooms, the old Supreme Court, the State Library, offices, the ground floor, and the way up
## between the two shells of the dome to the lantern. What stands in the rooms is CapitolFurnish's work, room by room.
##
## Every floor is a list of rooms (room()) and of openings between them (way()); a room finds the windows and doors in its own walls.
## Outlines are counterclockwise, "s" is 1 for the north and -1 for the south. Safe on worker threads.

const P = preload("res://scripts/capitol_pics.gd")
const FL := Capitol.FLOORS
const TOPS := [3.65, 9.85, 16.55, 23.4, 27.9]      ## ceilings of the floors
const WELL := 6.78                                 ## radius of the rotunda: 44 1/2 feet across
const RING := 9.2                                  ## of the wall round its galleries
const BLOCK := 10.0                                ## half the square block it is cut out of
const GATES := [[3.0, 2.85, 0.5], [3.6, 4.9, 1.8], [3.6, 4.9, 1.8], [3.6, 4.9, 1.8], [3.0, 3.1, 0.6]]     ## openings in it: width, height, rise
const FINE := 26.0                                 ## how far small things are drawn
const WHITE := Color(1, 1, 1, 0)

const WOOD := Color(0.84, 0.78, 0.74, P.T_WOOD / 255.0)
const PALE_WOOD := Color(0.62, 0.46, 0.32, S.F_WOOD / 255.0)
const CREAM := Color(0.97, 0.92, 0.80, P.T_PLASTER / 255.0)
const MARBLE := Color(0.86, 0.84, 0.79, S.MARBLE / 255.0)
const RED := Color(1.0, 1.0, 1.0, P.T_MARBLE_RED / 255.0)
const GREEN := Color(1.0, 1.0, 1.0, P.T_MARBLE_GREEN / 255.0)
const GOLD := Color(0.74, 0.60, 0.36, S.F_METAL / 255.0)
const IRON := Color(0.17, 0.16, 0.16, S.F_METAL / 255.0)
const CAST := Color(0.44, 0.30, 0.21, S.F_METAL / 255.0)                ## cast iron, painted like bronze
const RAW := Color(0.62, 0.44, 0.36, S.BRICK_COMMON / 255.0)            ## walls nobody was meant to see
const BOARDS := Color(0.52, 0.42, 0.32, S.OLD_PLANKS / 255.0)
const GLOW := Color(1.0, 0.95, 0.82, S.F_PLASTIC / 255.0)

## How rooms look: "floor", "wall" and "crown" colors, "skirt" [picture, height, width] at the foot of the walls, "frieze" [picture, upper or lower
## band, height] under the ceiling, "ceil" a color or [picture, size], "light".
const STYLES := {
	"hall": {"floor": Color(1, 1, 1, P.T_CHECKER / 255.0), "skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(1, 1, 1, P.T_WALL_HALL / 255.0), "frieze": [P.BAND_HALL, 0, 0.75], "ceil": [P.CEIL_HALL, 2.2], "crown": Color(0.80, 0.42, 0.30, P.T_PLASTER / 255.0), "trim": WOOD, "light": 0.95},
	"entry": {"floor": Color(1, 1, 1, P.T_CHECKER / 255.0), "skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(0.97, 0.88, 0.74, P.T_PLASTER / 255.0), "frieze": [P.BAND_HALL, 1, 0.75], "ceil": [P.CEIL_SUN, 2.8], "crown": GOLD, "trim": WOOD, "light": 1.0},
	"ground": {"floor": Color(0.60, 0.60, 0.58, S.TILE_LARGE / 255.0), "wall": Color(1.0, 0.95, 0.84, P.T_SANDPAINT / 255.0), "ceil": CREAM, "crown": Color(0.72, 0.60, 0.44, P.T_PLASTER / 255.0), "trim": WOOD, "light": 0.82},
	"stairs": {"floor": Color(1, 1, 1, P.T_CHECKER / 255.0), "skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(0.93, 0.80, 0.62, P.T_PLASTER / 255.0), "frieze": [P.BAND_ROTUNDA, 0, 0.6], "ceil": [P.CEIL_SUN, 3.1], "crown": GOLD, "trim": WOOD, "light": 0.92},
	"back": {"floor": Color(0.55, 0.52, 0.48, S.TERRAZZO / 255.0), "wall": Color(0.88, 0.86, 0.74, P.T_PLASTER / 255.0), "ceil": CREAM, "trim": WOOD, "light": 0.80},
	"office_a": {"floor": Color(0.46, 0.34, 0.31, S.CARPET / 255.0), "skirt": [P.PANEL, 0.95, 1.1], "wall": Color(0.80, 0.83, 0.70, P.T_PLASTER / 255.0), "frieze": [P.BAND_LIBRARY, 0, 0.5], "ceil": CREAM, "crown": CREAM, "trim": WOOD, "light": 0.92},
	"office_b": {"floor": Color(0.36, 0.40, 0.46, S.CARPET / 255.0), "skirt": [P.PANEL, 0.95, 1.1], "wall": Color(0.94, 0.83, 0.62, P.T_PLASTER / 255.0), "frieze": [P.BAND_HALL, 1, 0.5], "ceil": CREAM, "crown": CREAM, "trim": WOOD, "light": 0.92},
	"office_c": {"floor": Color(0.60, 0.44, 0.30, S.PARQUET / 255.0), "skirt": [P.PANEL, 0.95, 1.1], "wall": Color(0.82, 0.60, 0.50, P.T_PLASTER / 255.0), "frieze": [P.BAND_HOUSE, 1, 0.5], "ceil": CREAM, "crown": GOLD, "trim": WOOD, "light": 0.92},
	"office_d": {"floor": Color(0.31, 0.38, 0.30, S.CARPET / 255.0), "skirt": [P.PANEL, 0.95, 1.1], "wall": Color(0.70, 0.78, 0.84, P.T_PLASTER / 255.0), "frieze": [P.BAND_SENATE, 1, 0.5], "ceil": CREAM, "crown": CREAM, "trim": WOOD, "light": 0.92},
	"attic_office": {"floor": Color(0.58, 0.45, 0.32, S.PINE_FLOOR / 255.0), "wall": Color(0.92, 0.88, 0.76, P.T_PLASTER / 255.0), "ceil": CREAM, "crown": CREAM, "trim": WOOD, "light": 0.88},
	"exhibit": {"floor": Color(0.60, 0.60, 0.58, S.TILE_LARGE / 255.0), "wall": Color(0.36, 0.42, 0.50, P.T_PLASTER / 255.0), "ceil": Color(0.86, 0.84, 0.78, P.T_PLASTER / 255.0), "crown": CREAM, "trim": WOOD, "light": 0.85},
	"gov": {"floor": Color(1, 1, 1, P.T_CARPET_GOV / 255.0), "skirt": [P.PANEL, 1.20, 1.3], "wall": Color(1, 1, 1, P.T_WALL_GOV / 255.0), "frieze": [P.BAND_LIBRARY, 1, 0.8], "ceil": [P.CEIL_LIBRARY, 2.6], "crown": GOLD, "trim": WOOD, "light": 1.0, "curtains": true},
	"court": {"floor": Color(1, 1, 1, P.T_CARPET_COURT / 255.0), "skirt": [P.PANEL, 1.60, 1.7], "wall": Color(1, 1, 1, P.T_WALL_COURT / 255.0), "frieze": [P.BAND_COURT, 0, 1.0], "ceil": [P.CEIL_COURT, 3.1], "crown": GOLD, "trim": WOOD, "light": 1.0, "curtains": true},
	"library": {"floor": Color(0.62, 0.45, 0.30, S.HERRINGBONE / 255.0), "skirt": [P.PANEL, 1.20, 1.3], "wall": Color(0.86, 0.84, 0.70, P.T_PLASTER / 255.0), "frieze": [P.BAND_LIBRARY, 1, 0.9], "ceil": [P.CEIL_LIBRARY, 3.3], "crown": GOLD, "trim": WOOD, "light": 0.95},
	"house": {"floor": Color(1, 1, 1, P.T_CARPET_HOUSE / 255.0), "skirt": [P.PANEL, 1.60, 1.7], "wall": Color(1, 1, 1, P.T_WALL_HOUSE / 255.0), "frieze": [P.BAND_HOUSE, 0, 1.2], "crown": GOLD, "trim": WOOD, "light": 1.0, "curtains": true},
	"senate": {"floor": Color(1, 1, 1, P.T_CARPET_SENATE / 255.0), "skirt": [P.PANEL, 1.60, 1.7], "wall": Color(1, 1, 1, P.T_WALL_SENATE / 255.0), "frieze": [P.BAND_SENATE, 0, 1.2], "crown": GOLD, "trim": WOOD, "light": 1.0, "curtains": true},
	"round0": {"wall": RAW, "ceil": CREAM, "light": 0.70},
	"round1": {"skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(0.93, 0.80, 0.62, P.T_PLASTER / 255.0), "frieze": [P.BAND_ROTUNDA, 0, 0.8], "light": 1.0},
	"round2": {"skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(0.80, 0.86, 0.78, P.T_PLASTER / 255.0), "frieze": [P.BAND_ROTUNDA, 1, 0.8], "light": 1.0},
	"round3": {"skirt": [P.WAINSCOT, 1.40, 1.55], "wall": Color(0.95, 0.76, 0.62, P.T_PLASTER / 255.0), "frieze": [P.BAND_HOUSE, 1, 0.8], "light": 1.0},
	"round4": {"skirt": [P.WAINSCOT, 1.20, 1.35], "wall": Color(0.90, 0.84, 0.68, P.T_PLASTER / 255.0), "frieze": [P.BAND_ROTUNDA, 0, 0.6], "light": 0.95},
}

var parts := []                    ## [Part, how far it is drawn or 0]
var rooms := []                    ## what CapitolFurnish furnishes, see room()
var ways := []                     ## openings on the floor that is being built, see way()
var _outer := []                   ## [corner, next corner, the way out, along it] of the building's outline


## Everything the streamer wants to know, see WorldStreamer._collect_interiors().
static func build(_b: Dictionary, _t: Dictionary, _plan: Dictionary) -> Dictionary:
	var x := CapitolBuilder.new()
	x.at = Capitol.transform()
	x.all()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(x.solid)
	var meshes := []
	for p: Array in x.parts:
		var m: ArrayMesh = (p[0] as Part).mesh()
		if m != null:
			meshes.append([m, 0.0 if p[1] <= 0.0 else p[1] + m.get_aabb().size.length() * 0.5])
	return {"mesh": null, "capitol": meshes, "shape": shape, "glass": null, "floors": FL.size(), "homes": CapitolFurnish.entries(x), "over": null, "windows": []}


func all() -> void:
	var out := Capitol.outline()
	for q in out.size():
		var a := out[q]
		var c := out[(q + 1) % out.size()]
		_outer.append([a, c, _right(a, c), (c - a).normalized()])
	for level in FL.size():
		ways = []
		_ways_of(level)
		begin()
		_rotunda(level)
		for s: float in [1.0, -1.0]:
			begin()
			_stair_hall(s, level)
		begin()
		_east(level)
		begin()
		_west(level)
		if level < 4:
			for s: float in [1.0, -1.0]:
				begin()
				_wing(s, level)
		begin()
		_draw_ways()
	for s: float in [1.0, -1.0]:
		begin()
		_chamber(s)
	begin()
	_dome()
	begin()
	_climb()
	rooms.append({"poly": circle(2.9, 12), "z": PLATFORM, "top": PLATFORM + 5.0, "level": FL.size(), "use": "cp_dome", "ways": [], "outer": []})


## What is drawn from here on goes into meshes of its own.
func begin() -> void:
	main = Part.new()
	fine = Part.new()
	_p = main
	hang()
	light = 1.0
	parts.append([main, 0.0])
	parts.append([fine, FINE])


# ------------------------------------------------------------------ rooms

static func mir(poly: PackedVector2Array, sx: float, sn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(Vector2(p.x * sx, p.y * sn))
	if sx * sn < 0.0:
		out.reverse()
	return out


## Openings in the walls between the rooms of a floor. c: the middle of the wall it goes through; ns: that wall runs from north to south; t: how
## thick it is. o: "rise" of its arch; "leaf": 1 or -1, doors that stand open to the east or north, or to the other side; "sign": [picture, row].
func way(c: Vector2, ns: bool, t: float, w: float, h: float, level: int, o := {}) -> void:
	var d := {"c": c, "ns": ns, "t": t, "w": w, "h": h, "z": FL[level], "rise": 0.0}
	d.merge(o, true)
	ways.append(d)


## A room: walls, floor, ceiling. o: "z", "top" if it isn't as high as its floor; "levels": the floors whose windows it has;
## "no": which of "floor", "ceil" and "crown" it has none of; "use": what CapitolFurnish makes of it, with "more".
func room(poly: PackedVector2Array, level: int, style: String, o := {}) -> void:
	var st: Dictionary = STYLES[style]
	var z0: float = o.get("z", FL[level])
	var z1: float = o.get("top", TOPS[level])
	var no: Array = o.get("no", [])
	light = st.light
	if InteriorBuilder._signed_area(poly) < 0.0:
		poly.reverse()
	for q in poly.size():
		var a := poly[q]
		var b := poly[(q + 1) % poly.size()]
		var holes := []
		for l: int in o.get("levels", [level]):
			holes.append_array(_windows(a, b, l))
		for h: Array in holes:
			_inside_window(h, st)
		holes.append_array(openings(a, b, z0, z1))
		_papered(a, b, -_right(a, b), z0, z1, st, holes)
	if not no.has("floor"):
		flat(poly, z0, true, st.floor, true)
	if not no.has("ceil"):
		ceiling(poly, z1, st.ceil)
	if st.has("crown") and not no.has("crown"):
		var k := clampf((z1 - z0) / 6.0, 0.55, 1.4)
		var in_ := poly.duplicate()
		in_.reverse()
		sweep(in_, true, [Vector2(0.0, z1 - 0.36 * k), Vector2(0.06, z1 - 0.34 * k), Vector2(0.06, z1 - 0.26 * k), Vector2(0.20 * k, z1 - 0.08 * k), Vector2(0.28 * k, z1 - 0.07 * k), Vector2(0.28 * k, z1)], st.crown)
	if o.has("use"):
		var r := {"poly": poly, "z": z0, "top": z1, "level": level, "use": o.use, "ways": ways, "outer": _outer}
		r.merge(o.get("more", {}))
		rooms.append(r)


## The windows and doors to the outside in a room's wall from a to b: holes for wall(), then the outline's wall and its own hole.
func _windows(a: Vector2, b: Vector2, level: int) -> Array:
	var out := []
	var e := (b - a).normalized()
	for o: Array in _outer:
		if (o[2] as Vector2).dot(_right(a, b)) < 0.99 or absf((a - (o[0] as Vector2)).dot(o[2]) + Capitol.WALL) > 0.03:
			continue
		for h: Array in Capitol.holes(o[0], o[1], level):
			var half: float = (h[1] - h[0]) * 0.5
			var x := ((o[0] as Vector2) + (o[3] as Vector2) * (float(h[0]) + half) - a).dot(e)
			if x > half and x < a.distance_to(b) - half:
				out.append([x - half, x + half, h[2], h[3], h[4], o, h])
	return out


func openings(a: Vector2, b: Vector2, z0: float, z1: float) -> Array:
	var out := []
	var e := (b - a).normalized()
	var ns := absf(e.x) < 0.01
	for d: Dictionary in ways:
		var c: Vector2 = d.c
		if d.ns != ns or absf(absf(a.x - c.x if ns else a.y - c.y) - float(d.t) * 0.5) > 0.06 or float(d.z) < z0 - 0.01 or float(d.z) >= z1:
			continue
		var x := (c - a).dot(e)
		if x > 0.0 and x < a.distance_to(b):
			out.append([x - float(d.w) * 0.5, x + float(d.w) * 0.5, d.z, float(d.z) + float(d.h), d.rise])
	return out


## The inner half of a window's or a door's niche, and the casing round it.
func _inside_window(h: Array, st: Dictionary) -> void:
	var o: Array = h[5]
	var side: Vector2 = o[2]
	var hole: Array = h[6]
	reveal(o[0], o[1], side, hole, Capitol.GLASS + 0.06, Capitol.WALL - Capitol.GLASS - 0.06, CREAM if not hole[5] else MARBLE, hole[5])
	var a := (o[0] as Vector2) - side * Capitol.WALL
	var e: Vector2 = o[3]
	trim(a, a + e, -side, hole, 0.17, 0.045, st.trim, 6)
	var c: Vector2 = a + e * (float(hole[0]) + float(hole[1])) * 0.5
	var w: float = hole[1] - hole[0]
	if not hole[5]:
		box(c - side * 0.07, e, w + 0.44, 0.14, float(hole[2]) - 0.07, hole[2], st.trim, false, true)
	if st.has("curtains"):
		var cloth := Color(1, 1, 1, P.T_CURTAIN / 255.0)
		for s: float in [-1.0, 1.0]:
			var m := c + e * s * (w * 0.5 + 0.12)
			box(m - side * 0.13, e, 0.44, 0.13, float(hole[2]) - (0.55 if not hole[5] else 0.0), float(hole[3]) + 0.12, cloth)
		box(c - side * 0.15, e, w + 0.80, 0.18, float(hole[3]) + 0.05, float(hole[3]) + 0.42, Color(0.92, 0.80, 0.55, P.T_CURTAIN / 255.0), false, true)


## A wall as a room's style wants it: skirting, wall, frieze, and rails between them.
func _papered(a: Vector2, b: Vector2, out: Vector2, z0: float, z1: float, st: Dictionary, holes: Array) -> void:
	var y := z0
	var top := z1
	if st.has("skirt"):
		var k: Array = st.skirt
		y = z0 + float(k[1])
		hang(k[0], k[2], y, k[1])
		wall(a, b, z0, y, out, WHITE, holes, true)
		hang()
		_rail(a, b, out, y, 0.07, holes, st.trim)
	if st.has("frieze"):
		var k: Array = st.frieze
		top = z1 - float(k[2])
		hang(k[0], float(k[2]) * 2.0, z1, k[2], k[1])
		wall(a, b, top, z1, out, WHITE, holes, true)
		hang()
		_rail(a, b, out, top, 0.06, holes, st.get("crown", st.trim))
	wall(a, b, y, top, out, st.wall, holes, true)
	if not st.has("skirt"):
		_rail(a, b, out, z0 + 0.16, 0.16, holes, st.trim)


## A strip along a wall between its holes; y: its upper edge.
func _rail(a: Vector2, b: Vector2, out: Vector2, y: float, high: float, holes: Array, col: Color) -> void:
	var l := a.distance_to(b)
	var e := (b - a) / l
	var x := 0.0
	var list := holes.filter(func(h): return h[2] < y and h[3] > y - high)
	list.sort_custom(func(p, q): return p[0] < q[0])
	list.append([l, l])
	for h: Array in list:
		var x1 := clampf(h[0], 0.0, l)
		if x1 - x > 0.05:
			var c := a + e * (x + x1) * 0.5 + out * 0.03
			var half := (x1 - x) * 0.5
			face(c - e * half + out * 0.02, c + e * half + out * 0.02, y - high, y, out, col)
			quad(p3(c - e * half - out * 0.03, y), p3(c + e * half - out * 0.03, y), p3(c + e * half + out * 0.02, y), p3(c - e * half + out * 0.02, y), Vector3.UP, col, Vector2.ZERO, Vector2(half * 2, 0), Vector2(half * 2, 0.05), Vector2(0, 0.05))
			quad(p3(c - e * half - out * 0.03, y - high), p3(c + e * half - out * 0.03, y - high), p3(c + e * half + out * 0.02, y - high), p3(c - e * half + out * 0.02, y - high), Vector3.DOWN, col, Vector2.ZERO, Vector2(half * 2, 0), Vector2(half * 2, 0.05), Vector2(0, 0.05))
		x = maxf(x, h[1])


## look: a color, or [picture, meters].
func ceiling(poly: PackedVector2Array, y: float, look: Variant, collide := false) -> void:
	if look is Color:
		flat(poly, y, false, look, collide)
		return
	var box_ := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box_ = box_.expand(p)
	var c := box_.get_center()
	# As many whole squares as fit, one in the middle or a joint, whichever leaves more at the walls.
	var size: float = look[1]
	var shift := Vector2(0.5 if int(box_.size.x / size) % 2 == 1 else 0.0, 0.5 if int(box_.size.y / size) % 2 == 1 else 0.0) * size
	hang(look[0], size, c.y + shift.y, size, -1, c.x - shift.x)
	flat(poly, y, false, WHITE, collide)
	hang()


## The openings themselves: what is seen of the wall in them, casings, doors.
func _draw_ways() -> void:
	light = 0.92
	for d: Dictionary in ways:
		var e := Vector2(0, 1) if d.ns else Vector2(1, 0)
		var s := Vector2(1, 0) if d.ns else Vector2(0, 1)
		var c: Vector2 = d.c
		var t: float = d.t
		var w: float = d.w
		var z: float = d.z
		var h: float = d.h
		var hole := [0.0, w, z, z + h, d.rise]
		var a := c + s * t * 0.5 - e * w * 0.5
		var stone: bool = not d.has("leaf")
		reveal(a, a + e * w, s, hole, 0.0, t, CREAM if stone else WOOD, true, false)
		if not d.has("round"):
			flat(PackedVector2Array([c - e * w * 0.5 - s * t * 0.5, c + e * w * 0.5 - s * t * 0.5, c + e * w * 0.5 + s * t * 0.5, c - e * w * 0.5 + s * t * 0.5]) if not d.ns else rect(c.x - t * 0.5, c.x + t * 0.5, c.y - w * 0.5, c.y + w * 0.5), z, true, MARBLE if stone else WOOD, true)
		for f: float in [-1.0, 1.0]:
			var k := c + s * f * t * 0.5
			trim(k - e * w * 0.5, k + e * w * 0.5, s * f, hole, 0.30 if stone else 0.17, 0.05, d.get("trim", GOLD if stone and h > 4.0 else (CREAM if stone else WOOD)))
			if stone:
				continue
			box(k + s * f * 0.08, e, w + 0.62, 0.16, z + h + 0.17, z + h + 0.30, WOOD, false, true)
			if d.has("sign"):
				sign_(k + s * f * 0.06, s * f, z + h + 0.32, d.sign[0], d.sign[1])
		if d.has("leaf"):
			_leaves(c, e, s, d)


## A painted name, 1.6 m wide, from height y up. row: which one of the eight in the picture.
func sign_(c: Vector2, out: Vector2, y: float, pic: int, row: int, wide := 1.7) -> void:
	var e := out.orthogonal()
	var high := wide / 8.0
	box(c, e, wide + 0.08, 0.10, y, y + high + 0.08, WOOD, false, true)
	var f := c + out * 0.055
	picture(f - e * wide * 0.5, f + e * wide * 0.5, y + 0.04, y + 0.04 + high, out, pic, Color.WHITE, Vector2(1.0, 0.125), Vector2(0.0, row * 0.125))


## Two leaves that stand open, and frosted glass over them.
func _leaves(c: Vector2, e: Vector2, s: Vector2, d: Dictionary) -> void:
	var w: float = d.w
	var z: float = d.z
	var top := minf(2.45, float(d.h))
	var to := s * float(d.leaf)
	for f: float in [-1.0, 1.0]:
		var foot := c + to * float(d.t) * 0.5 + e * f * (w * 0.5 + 0.01)
		var tip := foot + (to * 0.985 + e * f * 0.17) * w * 0.5
		var side := (tip - foot).orthogonal().normalized() * 0.025
		for g: float in [-1.0, 1.0]:
			picture(foot + side * g, tip + side * g, z + 0.02, z + top, side.normalized() * g, P.DOOR)
		face(tip - side, tip + side, z + 0.02, z + top, (tip - foot).normalized(), WOOD)
		quad(p3(foot - side, z + top), p3(tip - side, z + top), p3(tip + side, z + top), p3(foot + side, z + top), Vector3.UP, WOOD, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.05), Vector2(0, 0.05))
		block4(p3(foot, z), p3(tip, z), p3(tip, z + top), p3(foot, z + top))
	if float(d.h) > top + 0.3:
		box(c, e, w, 0.12, z + top, z + top + 0.10, WOOD, false, true)
		for g: float in [-1.0, 1.0]:
			picture(c - e * w * 0.5 + s * 0.02 * g, c + e * w * 0.5 + s * 0.02 * g, z + top + 0.10, z + float(d.h), s * g, P.ETCHED, Color(1, 1, 1), Vector2(maxf(1.0, roundf(w / (float(d.h) - top))), 1.0))


## A door that is never opened, on a wall.
func closed_door(c: Vector2, out: Vector2, z: float, w := 1.1, h := 2.45, pic := P.DOOR) -> void:
	var e := out.orthogonal()
	for k in 2 if w > 1.3 else 1:
		var n := 2.0 if w > 1.3 else 1.0
		var a := c - e * w * 0.5 + e * w * k / n + out * 0.02
		picture(a, a + e * w / n, z, z + h, out, pic)
	trim(c - e * w * 0.5, c + e * w * 0.5, out, [0.0, w, z, z + h, 0.0], 0.15, 0.05, WOOD)


# ------------------------------------------------------------------ the plan: which rooms there are

## All openings of a floor.
func _ways_of(level: int) -> void:
	var g: Array = GATES[level]
	var arch_ := {"rise": g[2], "round": true}
	for s: float in [1.0, -1.0]:
		way(Vector2(s * 9.7, 0), true, 1.4, g[0], g[1], level, arch_)
		way(Vector2(0, s * 9.5), false, 1.0, g[0], g[1], level, arch_)
	var low := level in [0, 4]
	var tall := 2.45 if low else 3.3
	# East and west.
	match level:
		0, 1:
			for s: float in [1.0, -1.0]:
				way(Vector2(15.0, s * 2.4), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_3, 4] if level == 0 else [P.SIGNS_3, 7]})
				way(Vector2(23.9, s * 4.3), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 2] if level == 0 else [P.SIGNS_4, 6]})
				way(Vector2(19.45, s * 12.0), true, 0.4, 1.0, 2.45, level, {"leaf": 1.0})
				way(Vector2(-15.0, s * 2.4), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 3] if level == 0 else [P.SIGNS_3, 1 if s > 0 else 2]})
				way(Vector2(-22.3, s * 2.4), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 3] if level == 0 else [P.SIGNS_2, 4]})
			way(Vector2(21.1, 0), true, 0.4, 3.4, 3.2 if low else 4.6, level, {"rise": 0.5 if low else 1.7})
			way(Vector2(-25.1, 0), true, 0.4, 3.4, 3.2 if low else 4.6, level, {"rise": 0.5 if low else 1.7})
		2:
			way(Vector2(19.45, 0), true, 0.4, 1.8, 3.4, level, {"leaf": 1.0, "sign": [P.SIGNS_1, 5]})
			for s: float in [1.0, -1.0]:
				way(Vector2(15.0, s * 2.4), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_3, 0] if s > 0 else [P.SIGNS_1, 4]})
				way(Vector2(23.4, s * 4.3), false, 0.4, 1.5, tall, level, {"leaf": s, "sign": [P.SIGNS_1, 4]})
				way(Vector2(19.45, s * 12.0), true, 0.4, 1.0, 2.45, level, {"leaf": 1.0})
				way(Vector2(-13.0, s * 2.4), false, 0.4, 1.3, tall, level, {"leaf": s})
			way(Vector2(-15.9, 0), true, 0.4, 2.0, 3.6, level, {"leaf": -1.0, "sign": [P.SIGNS_1, 3]})
		3:
			way(Vector2(14.4, 0), true, 0.4, 1.8, 3.4, level, {"leaf": 1.0, "sign": [P.SIGNS_1, 2]})
			way(Vector2(22.0, -8.0), false, 0.4, 1.2, tall, level, {"leaf": -1.0})
			for s: float in [1.0, -1.0]:
				way(Vector2(12.3, s * 8.0), false, 0.4, 1.4, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 4]})
				way(Vector2(-13.0, s * 2.4), false, 0.4, 1.3, tall, level, {"leaf": s})
			way(Vector2(-15.9, 0), true, 0.4, 1.4, 2.6, level, {"leaf": 1.0, "sign": [P.SIGNS_1, 3]})
		4:
			for s: float in [1.0, -1.0]:
				way(Vector2(12.3, s * 8.0), false, 0.4, 1.3, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 4]})
				way(Vector2(-15.0, s * 2.4), false, 0.4, 1.3, tall, level, {"leaf": s})
				way(Vector2(-22.3, s * 2.4), false, 0.4, 1.3, tall, level, {"leaf": s})
			way(Vector2(-25.1, 0), true, 0.4, 3.0, 3.2, level, {"rise": 0.5})
	if level == 4:
		return
	# North and south.
	for s: float in [1.0, -1.0]:
		var h: bool = s > 0.0
		var end := wing_end(s)
		if level < 2:
			way(Vector2(0, s * 16.6), false, 0.8, 3.4, 3.0 if low else 4.6, level, {"rise": 0.5 if low else 1.7})
			for m: float in [1.0, -1.0]:
				for n: float in [20.8, 28.4, 34.4, 40.0]:
					way(Vector2(m * 2.2, s * n), true, 0.4, 1.4, tall, level, {"leaf": m, "sign": [P.SIGNS_4, (0 if h else 3) + (1 if n > 30.0 else 0)]} if n != 34.4 else {"leaf": m})
				way(Vector2(m * 10.5, s * 46.5), false, 0.4, 1.4, tall, level, {"leaf": s})
			way(Vector2(0, s * 43.7), false, 0.4, 3.4, 3.0 if low else 4.6, level, {"rise": 0.5 if low else 1.7})
			way(Vector2(0, s * 46.5), false, 0.4, 3.4, 3.0 if low else 4.6, level, {"rise": 0.5 if low else 1.7})
		else:
			if level == 2:
				way(Vector2(0, s * 16.6), false, 0.8, 2.4, 3.8, level, {"leaf": s, "sign": [P.SIGNS_1, 0 if h else 1]})
				way(Vector2(6.4, s * 16.6), false, 0.8, 1.4, 3.3, level, {"leaf": s})
				for m: float in [1.0, -1.0]:
					way(Vector2(m * 9.0, s * (end + 0.2)), false, 0.4, 1.3, 2.7, level, {"leaf": s})
			else:
				way(Vector2(0, s * 16.6), false, 0.8, 1.6, 2.7, level, {"leaf": -s, "sign": [P.SIGNS_2, 0]})
				way(Vector2(6.4, s * 16.6), false, 0.8, 1.4, 2.7, level, {"leaf": -s})
				for m: float in [1.0, -1.0]:
					way(Vector2(m * 10.1, s * (end + 0.2)), false, 0.4, 1.1, 2.5, level, {"leaf": s})
			way(Vector2(0, s * 43.7), false, 0.4, 2.0, tall, level, {"leaf": -s, "sign": [P.SIGNS_1, 6 if h else 7]})
			way(Vector2(0, s * 46.5), false, 0.4, 1.8, tall, level, {"leaf": s, "sign": [P.SIGNS_1, 6 if h else 7]} if level == 2 else {"leaf": s, "sign": [P.SIGNS_3, 3]})
			for m: float in [1.0, -1.0]:
				way(Vector2(m * 11.0, s * 46.5), false, 0.4, 1.4, tall, level, {"leaf": s, "sign": [P.SIGNS_2, 5]})
		way(Vector2(14.8, s * 43.7), false, 0.4, 5.5, TOPS[level] - FL[level] - 0.45, level)
		way(Vector2(-14.8, s * 43.7), false, 0.4, 1.3, tall, level, {"leaf": -s})


## How far the chambers go: the House has more members.
static func wing_end(s: float) -> float:
	return 38.4 if s > 0.0 else 36.4


func _east(level: int) -> void:
	match level:
		0, 1:
			var hall := "ground" if level == 0 else "hall"
			room(rect(10.4, 20.9, -2.2, 2.2), level, hall, {"use": "cp_hall"})
			room(rect(21.3, 26.9, -4.1, 4.1), level, "ground" if level == 0 else "entry", {"use": "cp_entry"})
			for s: float in [1.0, -1.0]:
				var style := ("ground" if s > 0.0 else "exhibit") if level == 0 else ("office_b" if s > 0.0 else "office_a")
				room(mir(rect(10.4, 19.25, 2.6, 16.2), 1, s), level, style, {"use": ("cp_shop" if s > 0 else "cp_exhibit") if level == 0 else "cp_committee"})
				room(mir(PackedVector2Array([Vector2(19.65, 4.5), Vector2(26.9, 4.5), Vector2(26.9, 7.8), Vector2(25.9, 7.8), Vector2(25.9, 16.2), Vector2(19.65, 16.2)]), 1, s), level, "ground" if level == 0 else "office_c",
					{"use": "cp_visitors" if level == 0 else "cp_office"})
			if level == 1:
				_lamps([Vector2(14.0, 0), Vector2(18.2, 0)], level, 0.5)
				_lamps([Vector2(24.1, 0)], level, 0.75)
				_pilasters_hall(10.4, 20.9, 2.2, level)
			else:
				_globes([Vector2(13.0, 0), Vector2(17.5, 0), Vector2(24.1, 0)], level)
		2:
			room(rect(10.4, 19.25, -2.2, 2.2), level, "hall", {"use": "cp_hall"})
			_lamps([Vector2(12.6, 0), Vector2(17.0, 0)], level, 0.5)
			room(rect(19.65, 26.9, -4.1, 4.1), level, "gov", {"use": "cp_parlor"})
			_lamps([Vector2(23.2, 0)], level, 0.8)
			_fireplace(Vector2(20.4, -4.1), Vector2(0, 1), FL[2])
			for s: float in [1.0, -1.0]:
				room(mir(rect(10.4, 19.25, 2.6, 16.2), 1, s), level, "office_a" if s > 0 else "office_d", {"use": "cp_office"})
				room(mir(PackedVector2Array([Vector2(19.65, 4.5), Vector2(26.9, 4.5), Vector2(26.9, 7.8), Vector2(25.9, 7.8), Vector2(25.9, 16.2), Vector2(19.65, 16.2)]), 1, s), level, "gov", {"use": "cp_governor" if s > 0 else "cp_parlor"})
				_lamps([Vector2(22.8, s * 10.6)], level, 0.7)
				_fireplace(Vector2(19.65, s * 8.4), Vector2(1, 0), FL[2])
				for m: float in [-1.0, 1.0]:
					_flag(Vector2(22.8 + m * 1.55, s * 15.75), Vector2(0, -s), FL[2], P.FLAG_USA if m < 0.0 else P.FLAG_STATE)
		3:
			room(rect(10.4, 14.2, -7.8, 7.8), level, "hall", {"use": "cp_lobby"})
			_lamps([Vector2(12.3, -4.6), Vector2(12.3, 0), Vector2(12.3, 4.6)], level, 0.5)
			room(rect(14.6, 26.9, -7.8, 7.8), level, "court", {"levels": [3, 4], "top": 27.3, "use": "cp_court"})
			_court()
			for s: float in [1.0, -1.0]:
				room(mir(rect(10.4, 25.9, 8.2, 16.2), 1, s), level, "office_c" if s > 0 else "office_b", {"use": "cp_committee"})
		4:
			room(rect(10.4, 14.2, -7.8, 7.8), level, "hall", {"use": "cp_lobby"})
			_globes([Vector2(12.3, -4.6), Vector2(12.3, 0), Vector2(12.3, 4.6)], level)
			for s: float in [1.0, -1.0]:
				room(mir(rect(10.4, 25.9, 8.2, 16.2), 1, s), level, "attic_office", {"use": "cp_office"})


func _west(level: int) -> void:
	match level:
		0, 1, 4:
			var hall: String = "ground" if level == 0 else "hall"
			room(rect(-24.9, -10.4, -2.2, 2.2), level, hall, {"use": "cp_hall"})
			room(rect(-30.5, -25.3, -4.1, 4.1), level, "entry" if level == 1 else hall, {"use": "cp_entry" if level == 1 else "cp_lobby"})
			for s: float in [1.0, -1.0]:
				var style: String = ["exhibit", "office_a" if s > 0 else "office_d", "", "", "attic_office"][level]
				room(mir(rect(-19.25, -10.4, 2.6, 16.2), 1, s), level, style, {"use": ["cp_exhibit", "cp_office", "", "", "cp_office"][level]})
				room(mir(PackedVector2Array([Vector2(-19.65, 2.6), Vector2(-19.65, 16.2), Vector2(-29.2, 16.2), Vector2(-29.2, 7.8), Vector2(-30.5, 7.8), Vector2(-30.5, 4.5), Vector2(-24.9, 4.5), Vector2(-24.9, 2.6)]), 1, s), level,
					["exhibit", "office_b", "", "", "attic_office"][level], {"use": ["cp_exhibit" if s > 0 else "cp_store", "cp_committee", "", "", "cp_office" if s > 0 else "cp_store"][level]})
			if level == 1:
				_lamps([Vector2(-14.0, 0), Vector2(-18.2, 0), Vector2(-22.4, 0)], level, 0.5)
				_lamps([Vector2(-27.9, 0)], level, 0.75)
				_pilasters_hall(-24.9, -10.4, 2.2, level)
			else:
				_globes([Vector2(-13.0, 0), Vector2(-17.5, 0), Vector2(-22.0, 0), Vector2(-27.9, 0)], level)
		2, 3:
			room(rect(-15.7, -10.4, -2.2, 2.2), level, "hall", {"use": "cp_hall"})
			_lamps([Vector2(-13.0, 0)], level, 0.5)
			for s: float in [1.0, -1.0]:
				room(mir(rect(-15.7, -10.4, 2.6, 16.2), 1, s), level, "office_b" if s > 0 else "office_c", {"use": "cp_office"})
			if level == 2:
				room(PackedVector2Array([Vector2(-16.1, -16.2), Vector2(-16.1, 16.2), Vector2(-29.2, 16.2), Vector2(-29.2, 7.8), Vector2(-30.5, 7.8), Vector2(-30.5, -7.8), Vector2(-29.2, -7.8), Vector2(-29.2, -16.2)]), 2, "library",
					{"levels": [2, 3], "top": TOPS[3], "use": "cp_library"})
			else:
				_library()


func _wing(s: float, level: int) -> void:
	var h := s > 0.0
	var hall: String = "ground" if level == 0 else "hall"
	var end := wing_end(s)
	room(mir(rect(-17.6, 17.6, 43.9, 46.3), 1, s), level, hall, {"use": "cp_hall"})
	_globes([Vector2(-14.0, s * 45.1), Vector2(-7.0, s * 45.1), Vector2(0, s * 45.1), Vector2(7.0, s * 45.1), Vector2(14.0, s * 45.1)], level)
	room(mir(rect(-17.6, -12.0, 36.8, 43.5), 1, s), level, "ground" if level == 0 else ("office_c" if h else "office_a"), {"use": "cp_store" if level == 0 else "cp_office"})
	_back_stairs(s, level)
	if level < 2:
		room(mir(rect(-2.0, 2.0, 17.0, 43.5), 1, s), level, hall, {"use": "cp_hall"})
		room(mir(rect(-4.0, 4.0, 46.7, 52.8), 1, s), level, "ground" if level == 0 else "entry", {"use": "cp_entry"})
		for m: float in [1.0, -1.0]:
			var k := 0 if m > 0.0 else 1
			var looks: Array = ["ground", "ground", "back", "ground", "ground"] if level == 0 else [["office_a", "office_b", "back", "office_c", "office_d"], ["office_d", "office_c", "back", "office_a", "office_b"]][k if h else 1 - k]
			var uses: Array = ["cp_break", "cp_store", "cp_store", "cp_office", "cp_office"] if level == 0 else ["cp_office", "cp_committee", "cp_restroom", "cp_office", "cp_committee"]
			room(mir(rect(2.4, 11.6, 17.0, 24.5), m, s), level, looks[0], {"use": uses[0]})
			room(mir(rect(2.4, 11.6, 24.9, 32.0), m, s), level, looks[1], {"use": uses[1]})
			room(mir(rect(2.4, 11.6, 32.4, 36.4), m, s), level, looks[2], {"use": uses[2]})
			room(mir(rect(2.4, 11.6, 36.8, 43.5), m, s), level, looks[3], {"use": uses[3]})
			room(mir(PackedVector2Array([Vector2(4.4, 46.7), Vector2(17.6, 46.7), Vector2(17.6, 50.8), Vector2(12.2, 50.8), Vector2(12.2, 51.5), Vector2(7.0, 51.5), Vector2(7.0, 52.8), Vector2(4.4, 52.8)]), m, s), level, looks[4], {"use": uses[4]})
		if level == 1:
			_lamps(range(6).map(func(k): return Vector2(0, s * (19.2 + k * 4.4))), level, 0.5)
			_lamps([Vector2(0, s * 49.8)], level, 0.75)
			_pilasters_hall(17.0, 43.5, 2.0, level, s)
		else:
			_globes(range(6).map(func(k): return Vector2(0, s * (19.2 + k * 4.4))), level)
		return
	room(mir(rect(-11.6, 11.6, end + 0.4, 43.5), 1, s), level, "house" if h else "senate", {"no": ["ceil"], "use": "cp_lounge" if level == 2 else "cp_press"})
	ceiling(mir(rect(-11.6, 11.6, end + 0.4, 43.5), 1, s), TOPS[level], [P.CEIL_HOUSE if h else P.CEIL_SENATE, 2.5])
	_lamps([Vector2(-6.0, s * (end + 43.9) * 0.5), Vector2(6.0, s * (end + 43.9) * 0.5)], level, 0.6)
	room(mir(rect(-7.0, 7.0, 46.7, 52.8), 1, s), level, "gov" if level == 2 else "office_a", {"use": "cp_governor" if level == 2 else "cp_committee"})
	for m: float in [1.0, -1.0]:
		room(mir(PackedVector2Array([Vector2(7.4, 46.7), Vector2(17.6, 46.7), Vector2(17.6, 50.8), Vector2(12.2, 50.8), Vector2(12.2, 51.5), Vector2(7.4, 51.5)]), m, s), level, "office_d" if (m > 0.0) == h else "office_b", {"use": "cp_office"})


## Red columns along a corridor. s: 0 for one that runs from east to west, else it goes north or south.
func _pilasters_hall(from: float, to: float, half: float, level: int, s := 0.0) -> void:
	light = 0.95
	var n := maxi(2, roundi((to - from) / 4.4))
	for k in n + 1:
		var x := lerpf(from + 0.35, to - 0.35, float(k) / n)
		for q: float in [-1.0, 1.0]:
			var p := Vector2(x, q * half) if s == 0.0 else Vector2(q * half, s * x)
			var out := Vector2(0, -q) if s == 0.0 else Vector2(-q, 0)
			if ways.any(func(d): return (d.c as Vector2).distance_to(p) < float(d.w) * 0.5 + 0.55 and absf(float(d.z) - float(FL[level])) < 0.1):
				continue
			pilaster(p, out, FL[level], TOPS[level] - 0.36, 0.42, 0.12, "corinthian", RED, GOLD)


# ------------------------------------------------------------------ lamps

## Chandeliers under a ceiling: a stem, a crown with the shield, arms and globes. k: how big.
func _lamps(where: Array, level: int, k: float, top := 0.0) -> void:
	for c: Vector2 in where:
		chandelier(c, top if top > 0.0 else TOPS[level], k)


func chandelier(c: Vector2, top: float, k: float, rings := 1, drop := 1.5) -> void:
	var keep := light
	light = 1.0
	turned(c, [Vector2(0.0, top - 0.10 * k), Vector2(0.26 * k, top - 0.06 * k), Vector2(0.30 * k, top)], 10, GOLD)
	var y := top - drop * k
	rod(p3(c, top), p3(c, y), 0.025 * k, GOLD, 5)
	turned(c, [Vector2(0.0, y - 0.32 * k), Vector2(0.10 * k, y - 0.24 * k), Vector2(0.05 * k, y - 0.12 * k), Vector2(0.20 * k, y), Vector2(0.24 * k, y + 0.10 * k), Vector2(0.08 * k, y + 0.28 * k), Vector2(0.05 * k, y + 0.5 * k)], 9, GOLD)
	for q in rings:
		var r := (0.62 + q * 0.55) * k
		var h := y + 0.05 * k + q * 0.42 * k
		var n := 6 + q * 4
		for i in n:
			var w := round_((i + 0.5 * (q % 2)) / n, 1.0)
			var tip := c + w * r
			detail(true)
			rod(p3(c + w * 0.10 * k, h - 0.02 * k), p3(c + w * r * 0.6, h - 0.10 * k), 0.022 * k, GOLD, 4)
			rod(p3(c + w * r * 0.6, h - 0.10 * k), p3(tip, h + 0.04 * k), 0.022 * k, GOLD, 4)
			detail(false)
			light = 1.4
			turned(tip, [Vector2(0.05 * k, h + 0.06 * k), Vector2(0.13 * k, h + 0.16 * k), Vector2(0.13 * k, h + 0.26 * k), Vector2(0.0, h + 0.36 * k)], 7, GLOW, false, 0.0, 1.0, false, true)
			light = 1.0
		if q == 0:
			# The shield and the elk: a plate on four sides.
			detail(true)
			for i in 4:
				var w := round_(i / 4.0, 1.0)
				var e := w.orthogonal() * 0.13 * k
				quad(p3(c + w * 0.26 * k - e, y + 0.02 * k), p3(c + w * 0.26 * k + e, y + 0.02 * k), p3(c + w * 0.26 * k + e, y + 0.28 * k), p3(c + w * 0.26 * k - e, y + 0.28 * k), d3(w), Color.WHITE, Vector2(0.14, 0.86), Vector2(0.86, 0.86), Vector2(0.86, 0.14), Vector2(0.14, 0.14), P.ARMS)
			detail(false)
	light = keep


## Plain globes on short stems.
func _globes(where: Array, level: int) -> void:
	for c: Vector2 in where:
		var top: float = TOPS[level]
		var y := top - (0.42 if top - float(FL[level]) < 4.2 else 1.4)
		light = 1.0
		rod(p3(c, top), p3(c, y), 0.018, GOLD, 5)
		turned(c, [Vector2(0.0, top - 0.05), Vector2(0.11, top)], 8, GOLD)
		light = 1.4
		turned(c, [Vector2(0.0, y - 0.26), Vector2(0.12, y - 0.22), Vector2(0.17, y - 0.12), Vector2(0.13, y - 0.02), Vector2(0.05, y)], 9, GLOW, false, 0.0, 1.0, false, true)
	light = 1.0


# ------------------------------------------------------------------ the rotunda

func _rotunda(level: int) -> void:
	var z0: float = FL[level]
	var z1: float = TOPS[level]
	var g: Array = GATES[level]
	var st: Dictionary = STYLES["round%d" % level]
	light = st.light
	var gates := []
	for k in 4:
		gates.append([k / 4.0, g[0], z0, z0 + float(g[1]), g[2]])
	if level == 4:
		gates.append([CLIMB_DOOR, 0.9, z0, z0 + 2.15, 0.0])
	_round_papered(RING, z0, z1, st, gates)
	# The floor of the openings, to where the next room begins.
	for k in 4:
		var w := round_(k / 4.0, 1.0)
		var e := w.orthogonal() * -1.0
		var half: float = g[0] * 0.5
		var far := 10.4 if k % 2 == 0 else BLOCK
		var poly := PackedVector2Array([w * far - e * half, w * far + e * half])
		for q in 7:
			var n := lerpf(half, -half, q / 6.0)
			poly.append(w * sqrt(RING * RING - n * n) + e * n)
		if InteriorBuilder._signed_area(poly) < 0.0:
			poly.reverse()
		flat(poly, z0, true, MARBLE if level > 0 else st.wall, true)
	if level == 0:
		_crypt()
		return
	if level == 1:
		ring(Vector2.ZERO, WELL + 0.35, RING, z0, true, 48, STYLES.hall.floor, true)
		ring(Vector2.ZERO, WELL, WELL + 0.35, z0, true, 48, IRON, true)
		_glass_floor(z0, true)
		_flag_cases()
	else:
		ring(Vector2.ZERO, WELL, RING, z0, true, 48, STYLES.hall.floor, true)
		_gallery_edge(z0)
	if level > 0:
		# What is over the heads of those who stand here.
		light = st.light * 0.92
		var under: Array = [0, P.CEIL_HALL, P.CEIL_HOUSE, P.CEIL_COURT, P.CEIL_HALL]
		turned(Vector2.ZERO, [Vector2(WELL + 0.02, z1), Vector2(RING, z1)], 48, WHITE, false, 0.0, 1.0, false, false, under[level], Vector2(24.0, 1.0))
		light = st.light
	if level in [2, 3]:
		# Governors of Michigan, two between every pair of openings.
		for k in 8:
			var w := round_((k + 0.5) / 8.0 + (0.012 if k % 2 == 0 else -0.012), RING - 0.05)
			var c := w
			var out := -w.normalized()
			var e := out.orthogonal()
			var n := (k + (level - 2) * 5) % 10
			box(c, e, 1.26, 0.08, z0 + 1.62, z0 + 3.12, GOLD, false, true)
			picture(c + out * 0.045 - e * 0.60, c + out * 0.045 + e * 0.60, z0 + 1.66, z0 + 3.08, out, P.PORTRAIT_1 + n)
	# Pilasters beside the openings.
	for k in 4:
		for s: float in [-1.0, 1.0]:
			var t := k / 4.0 + s * (asin((float(g[0]) * 0.5 + 0.62) / RING) / TAU)
			var w := round_(t, RING - 0.02)
			pilaster(w, -w.normalized(), z0, z1 - float(st.frieze[2]) + 0.04, 0.46, 0.14, "corinthian", RED if level % 2 == 1 else GREEN, GOLD)


func _round_papered(r: float, z0: float, z1: float, st: Dictionary, holes: Array) -> void:
	var y := z0
	var top := z1
	var n := 48
	if st.has("skirt"):
		var k: Array = st.skirt
		y = z0 + float(k[1])
		hang(k[0], TAU * r / roundf(TAU * r / float(k[2])), y, k[1])
		round_wall(Vector2.ZERO, r, z0, y, true, n, WHITE, holes, true)
		hang()
	if st.has("frieze"):
		var k: Array = st.frieze
		top = z1 - float(k[2])
		hang(k[0], TAU * r / roundf(TAU * r / float(k[2]) * 0.5), z1, k[2], k[1])
		round_wall(Vector2.ZERO, r, top, z1, true, n, WHITE, holes, true)
		hang()
		turned(Vector2.ZERO, [Vector2(r, top - 0.05), Vector2(r - 0.05, top - 0.03), Vector2(r - 0.05, top + 0.02), Vector2(r, top + 0.03)], n, GOLD, true)
	round_wall(Vector2.ZERO, r, y, top, true, n, st.wall, holes, true)


## The edge of a gallery and its railing.
func _gallery_edge(z: float) -> void:
	var n := 48
	turned(Vector2.ZERO, [Vector2(WELL + 0.55, z - 0.62), Vector2(WELL + 0.42, z - 0.58), Vector2(WELL + 0.30, z - 0.46), Vector2(WELL + 0.04, z - 0.40), Vector2(WELL + 0.04, z - 0.36)], n, GOLD, true)
	turned(Vector2.ZERO, [Vector2(WELL + 0.02, z - 0.36), Vector2(WELL + 0.02, z - 0.06)], n, WHITE, true, 0.0, 1.0, false, false, P.BAND_ROTUNDA, Vector2(56.0, 0.5))
	turned(Vector2.ZERO, [Vector2(WELL + 0.02, z - 0.06), Vector2(WELL - 0.06, z - 0.03), Vector2(WELL - 0.06, z + 0.02), Vector2(WELL + 0.05, z + 0.03)], n, GOLD, true)
	# Brackets that carry it.
	for k in 24:
		var w := round_((k + 0.5) / 24.0, 1.0)
		var e := w.orthogonal()
		box(w * (WELL + 0.55), e, 0.16, 0.95, z - 0.60, z - 0.35, GOLD, false, true)
		box(w * (WELL + 0.80), e, 0.14, 0.45, z - 0.82, z - 0.60, GOLD, false, true)
	var line := circle(WELL + 0.16, n)
	for k in n:
		var a := line[k]
		var b := line[(k + 1) % n]
		var e := (b - a).normalized()
		var l := a.distance_to(b)
		var m := (a + b) * 0.5
		box(m, e, l + 0.02, 0.22, z, z + 0.14, RED)
		box(m, e, l + 0.02, 0.24, z + 0.92, z + 1.06, WOOD, false, true)
		block4(p3(a, z), p3(b, z), p3(b, z + 1.06), p3(a, z + 1.06))
		if k % 4 == 0:
			box(a, e, 0.28, 0.28, z, z + 1.10, RED)
		detail(true)
		for q in 2:
			baluster(a.lerp(b, 0.3 + q * 0.45), z + 0.14, z + 0.92, 0.075, GOLD, 5)
		detail(false)


## 976 panes in an iron frame: twelve rings of 64, five of 32 and three of 16. They get smaller towards the middle, which makes
## the floor look like a bowl to people who stand on the galleries.
func _glass_floor(z: float, up: bool) -> void:
	light = 1.12 if up else 1.45
	var r := WELL
	for band: Array in [[64, 12, 2.75], [32, 5, 1.15], [16, 3, 0.0]]:
		var n: int = band[0]
		var count: int = band[1]
		var from := r
		for k in count:
			# Every ring a little narrower than the one before.
			var f := float(k + 1) / count
			var r1 := lerpf(from, band[2], f * (1.25 - 0.25 * f))
			for q in n:
				var a := round_(float(q) / n, 1.0)
				var b := round_(float(q + 1) / n, 1.0)
				quad(p3(a * r, z), p3(b * r, z), p3(b * r1, z), p3(a * r1, z), Vector3.UP if up else Vector3.DOWN, Color(1, 1, 1) if (q + k) % 7 != 0 else Color(0.90, 0.94, 0.93), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), P.GLASS_TILE)
			r = r1
	if up:
		var o := circle(WELL, 32)
		for q in 32:
			solid.append_array([at * p3(Vector2.ZERO, z), at * p3(o[q], z), at * p3(o[(q + 1) % 32], z)])
	light = 1.0


## The ground floor under the glass: iron columns and beams, walls of brick.
func _crypt() -> void:
	light = 0.85
	turned(Vector2.ZERO, [Vector2(0.0, 0.0), Vector2(RING, 0.0)].map(func(p): return Vector2(RING - p.x, 0.0)), 48, STYLES.ground.floor, false, 0.0, 1.0, true)
	hang(P.BRONZE_SEAL, 3.0, 1.5, 3.0, -1, -1.5)
	flat(circle(1.46, 32), 0.012, true, WHITE)
	hang()
	ring(Vector2.ZERO, WELL, RING, 3.65, false, 48, CREAM)
	_glass_floor(FL[1] - 0.10, false)
	light = 0.8
	turned(Vector2.ZERO, [Vector2(WELL, 3.65), Vector2(WELL, FL[1] - 0.08)], 48, IRON, true)
	for k in 12:
		var w := round_((k + 0.5) / 12.0, 1.0)
		column(w * 5.6, 0.0, 3.62, 0.13, "corinthian", CAST, GOLD, 10)
		var e := w.orthogonal()
		box(w * (WELL + 0.4) * 0.5, w, WELL, 0.12, 3.62, 3.86, CAST, false, true)
		box(w * 5.6, e, 3.0, 0.12, 3.62, 3.80, CAST, false, true)
	# The display cases between the openings are boards on the wall.
	for k in 4:
		var w := round_((k + 0.5) / 4.0, RING - 0.06)
		var out := -w.normalized()
		var e := out.orthogonal()
		box(w, e, 1.9, 0.10, 0.75, 2.45, WOOD, false, true)
		picture(w + out * 0.055 - e * 0.86, w + out * 0.055 + e * 0.86, 0.84, 2.36, out, P.EXHIBIT_1 + k)


## The regiments' flags of the Civil War, in eight tall cases along the wall of the first floor.
func _flag_cases() -> void:
	var z: float = FL[1]
	for k in 8:
		var t := (k + 0.5) / 8.0 + (0.010 if k % 2 == 0 else -0.010)
		var w := round_(t, RING - 0.36)
		var out := -w.normalized()
		var e := out.orthogonal()
		box(w, e, 1.70, 0.66, z, z + 0.62, WOOD, true)
		box(w - out * 0.28, e, 1.62, 0.06, z + 0.62, z + 2.95, Color(0.20, 0.08, 0.08, S.F_FABRIC / 255.0))
		picture(w - out * 0.02 - e * 0.74, w - out * 0.02 + e * 0.74, z + 0.72, z + 2.80, out, P.FLAG_CASE_1 + k % 3)
		for s: float in [-1.0, 1.0]:
			box(w + e * s * 0.80 + out * 0.27, e, 0.09, 0.10, z + 0.62, z + 2.95, WOOD)
			box(w + e * s * 0.80 - out * 0.05, e, 0.05, 0.56, z + 0.62, z + 2.95, WOOD)
			block4(p3(w + e * s * 0.83 - out * 0.3, z), p3(w + e * s * 0.83 + out * 0.32, z), p3(w + e * s * 0.83 + out * 0.32, z + 3.2), p3(w + e * s * 0.83 - out * 0.3, z + 3.2))
		block4(p3(w - e * 0.83 + out * 0.32, z), p3(w + e * 0.83 + out * 0.32, z), p3(w + e * 0.83 + out * 0.32, z + 3.2), p3(w - e * 0.83 + out * 0.32, z + 3.2))
		box(w, e, 1.84, 0.72, z + 2.95, z + 3.12, WOOD, false, true)
		box(w, e, 1.60, 0.56, z + 3.12, z + 3.24, GOLD)


# ------------------------------------------------------------------ stairs

const WELL_X := -2.4               ## west of it the stair halls are open from the ground to the roof
const LANDING_X := -7.8


## One of the two halls beside the rotunda with the grand stairs in its western half.
func _stair_hall(s: float, level: int) -> void:
	var z0: float = FL[level]
	var z1: float = TOPS[level]
	var st: Dictionary = STYLES.stairs if level > 0 else STYLES.ground
	var all_ := mir(rect(-BLOCK, BLOCK, BLOCK, 16.2), 1, s)
	room(all_, level, "stairs" if level > 0 else "ground", {"no": ["floor", "ceil", "crown"], "use": "cp_stairs"})
	var here := mir(rect(WELL_X, BLOCK, BLOCK, 16.2), 1, s)
	flat(here if level > 0 else all_, z0, true, st.floor, true)
	ceiling(here if level < 4 else all_, z1, st.ceil)
	# The elevators.
	var lift := Vector2(BLOCK, s * 13.1)
	for q: float in [-1.0, 1.0]:
		var c := lift + Vector2(0, q * 1.15)
		face(c - Vector2(0.02, 0.62), c - Vector2(0.02, -0.62), z0, z0 + 2.3, Vector2.LEFT, Color(0.72, 0.58, 0.34, S.F_METAL / 255.0))
		box(c - Vector2(0.03, 0), Vector2(0, 1), 0.02, 0.03, z0, z0 + 2.3, IRON)
		trim(c - Vector2(0, 0.62), c + Vector2(0, 0.62), Vector2.LEFT, [0.0, 1.24, z0, z0 + 2.3, 0.0], 0.16, 0.06, WOOD)
	sign_(lift - Vector2(0.06, 0), Vector2.LEFT, z0 + 2.62, P.SIGNS_2, 7)
	if level == 4:
		return
	var up: float = FL[level + 1]
	# Round the open part the walls go on past the floor above.
	for w: Array in [[Vector2(-BLOCK, 16.2), Vector2(-BLOCK, BLOCK), Vector2.RIGHT], [Vector2(WELL_X, 16.2), Vector2(-BLOCK, 16.2), Vector2(0, -1)], [Vector2(-BLOCK, BLOCK), Vector2(WELL_X, BLOCK), Vector2(0, 1)]]:
		wall(w[0] * Vector2(1, s), w[1] * Vector2(1, s), z1, up, w[2] * Vector2(1, s), Color(0.84, 0.66, 0.50, P.T_PLASTER / 255.0), [], true)
	face(Vector2(WELL_X, s * BLOCK), Vector2(WELL_X, s * 16.2), z1, up, Vector2.LEFT, GOLD)
	var mid := (z0 + up) * 0.5
	var n := roundi((mid - z0) / 0.172)
	var run := WELL_X - LANDING_X
	flight(Vector2(WELL_X, s * 11.3), Vector2.LEFT, 1.3, z0, mid, n, run / n, CAST, P.CEIL_SUN)
	flight(Vector2(LANDING_X, s * 14.9), Vector2.RIGHT, 1.3, mid, up, n, run / n, CAST, P.CEIL_SUN)
	var l := mir(rect(-BLOCK, LANDING_X, BLOCK, 16.2), 1, s)
	flat(l, mid, true, st.floor, true)
	ceiling(l, mid - 0.22, [P.CEIL_SUN, 2.2], true)
	face(Vector2(LANDING_X, s * BLOCK), Vector2(LANDING_X, s * 16.2), mid - 0.22, mid, Vector2.RIGHT, CAST)
	# Railings: along the inner sides, across the gap between the flights, and at the edge of the floors.
	slope_rail(Vector2(WELL_X, s * 12.55), z0, Vector2(LANDING_X, s * 12.55), mid)
	slope_rail(Vector2(LANDING_X, s * 13.65), mid, Vector2(WELL_X, s * 13.65), up)
	slope_rail(Vector2(LANDING_X - 0.05, s * 12.55), mid, Vector2(LANDING_X - 0.05, s * 13.65), mid)
	slope_rail(Vector2(WELL_X + 0.05, s * 12.55), up, Vector2(WELL_X + 0.05, s * 13.65), up)
	if level == 3:
		slope_rail(Vector2(WELL_X + 0.05, s * 10.05), up, Vector2(WELL_X + 0.05, s * 12.55), up)
	# Newel posts with a lamp at the foot of the first flight of every floor.
	for p: Vector2 in [Vector2(WELL_X + 0.05, s * 12.55)]:
		box(p, Vector2.RIGHT, 0.26, 0.26, z0, z0 + 1.25, CAST, true)
		turned(p, [Vector2(0.10, z0 + 1.25), Vector2(0.05, z0 + 1.45), Vector2(0.05, z0 + 1.95), Vector2(0.10, z0 + 2.0)], 8, GOLD)
		light = 1.4
		turned(p, [Vector2(0.07, z0 + 2.0), Vector2(0.17, z0 + 2.12), Vector2(0.17, z0 + 2.24), Vector2(0.0, z0 + 2.38)], 9, GLOW, false, 0.0, 1.0, false, true)
		light = 0.92


## A flight of iron steps up along `way` from the middle of its foot. under: the picture on its underside.
func flight(foot: Vector2, way_: Vector2, half: float, y0: float, y1: float, n: int, tread: float, col: Color, under := -1) -> void:
	var e := way_.orthogonal()
	var up := (y1 - y0) / n
	for k in n:
		var a := foot + way_ * k * tread
		var b := a + way_ * tread
		var y := y0 + up * (k + 1)
		face(a - e * half, a + e * half, y - up, y - 0.03, -way_, col)
		var o := a - way_ * 0.03
		face(o - e * half, o + e * half, y - 0.03, y, -way_, GOLD)
		quad(p3(o - e * half, y), p3(o + e * half, y), p3(b + e * half, y), p3(b - e * half, y), Vector3.UP, Color(0.42, 0.40, 0.38, S.MARBLE / 255.0), Vector2(0, 0), Vector2(half * 2.0, 0), Vector2(half * 2.0, tread), Vector2(0, tread))
	var top := foot + way_ * n * tread
	var thick := 0.30
	for s: float in [-1.0, 1.0]:
		var o := e * half * s
		quad(p3(foot + o, y0 - thick * 0.0), p3(foot + o, y0 + up), p3(top + o, y1 + up * 0.0), p3(top + o, y1 - thick), d3(e * s), col, Vector2(0, 0), Vector2(0, up), Vector2(n * tread, y1 - y0), Vector2(n * tread, y1 - y0 - thick))
		quad(p3(foot + o, y0 + up), p3(foot + o, y0 + up + 0.04), p3(top + o, y1 + 0.04), p3(top + o, y1), d3(e * s), GOLD, Vector2.ZERO, Vector2(0, 0.04), Vector2(5, 0.04), Vector2(5, 0))
	var l := foot.distance_to(top)
	var nrm := (d3(way_) * (y1 - y0) - Vector3.UP * l).normalized()
	var t := roundf(l / (half * 2.0))
	quad(p3(foot - e * half, y0), p3(foot + e * half, y0), p3(top + e * half, y1 - thick), p3(top - e * half, y1 - thick), nrm, WHITE if under >= 0 else col, Vector2(0, 0), Vector2(1, 0), Vector2(1, t), Vector2(0, t), under, true)
	block4(p3(foot - e * half, y0), p3(foot + e * half, y0), p3(top + e * half, y1), p3(top - e * half, y1))


## A railing from a at height y0 to b at height y1: rail, uprights, and scrolls between them.
func slope_rail(a: Vector2, y0: float, b: Vector2, y1: float, high := 1.02, col := CAST) -> void:
	var l := a.distance_to(b)
	var e := (b - a) / l
	var s := e.orthogonal() * 0.045
	for r: Array in [[high - 0.07, high, WOOD, 1.0], [0.08, 0.13, col, 0.5]]:
		var o: Vector2 = s * r[3]
		for f: float in [-1.0, 1.0]:
			quad(p3(a + o * f, y0 + r[0]), p3(b + o * f, y1 + r[0]), p3(b + o * f, y1 + r[1]), p3(a + o * f, y0 + r[1]), d3(s.normalized() * f), r[2], Vector2(0, 0), Vector2(l, 0), Vector2(l, 0.07), Vector2(0, 0.07))
		quad(p3(a - o, y0 + r[1]), p3(b - o, y1 + r[1]), p3(b + o, y1 + r[1]), p3(a + o, y0 + r[1]), Vector3.UP, r[2], Vector2(0, 0), Vector2(l, 0), Vector2(l, 0.09), Vector2(0, 0.09))
	var n := maxi(1, roundi(l / 0.34))
	for k in n + 1:
		var f := float(k) / n
		var p := a.lerp(b, f)
		var y := lerpf(y0, y1, f)
		if k % 4 == 0:
			rod(p3(p, y), p3(p, y + high), 0.028, GOLD, 5)
		detail(true)
		if k % 4 != 0:
			rod(p3(p, y + 0.1), p3(p, y + high - 0.06), 0.014, col, 4)
		if k < n:
			var q := a.lerp(b, (k + 0.5) / n)
			var h := lerpf(y0, y1, (k + 0.5) / n) + high * 0.55
			for i in 6:
				var t0 := TAU * i / 6.0
				var t1 := TAU * (i + 1) / 6.0
				rod(p3(q + e * cos(t0) * 0.12, h + sin(t0) * 0.12), p3(q + e * cos(t1) * 0.12, h + sin(t1) * 0.12), 0.010, col, 3)
		detail(false)
	block4(p3(a, y0), p3(b, y1), p3(b, y1 + high), p3(a, y0 + high))


## The stairs in the end of a wing, from the ground to the third floor.
func _back_stairs(s: float, level: int) -> void:
	var z0: float = FL[level]
	var z1: float = TOPS[level]
	var poly := mir(rect(12.0, 17.6, 36.8, 43.5), 1, s)
	room(poly, level, "back", {"no": ["floor", "ceil", "crown"]})
	light = 0.85
	if level == 0:
		flat(poly, z0, true, STYLES.back.floor, true)
	if level == 3:
		ceiling(poly, z1, CREAM)
		slope_rail(Vector2(12.0, s * 43.45), z0, Vector2(13.9, s * 43.45), z0)
		return
	var up: float = FL[level + 1]
	for q in 4:
		var a := poly[q]
		var b := poly[(q + 1) % 4]
		wall(a, b, z1, up, -_right(a, b), STYLES.back.wall, [], true)
	var mid := (z0 + up) * 0.5
	var n := roundi((mid - z0) / 0.176)
	var run := 5.4
	flight(Vector2(12.95, s * 43.5), Vector2(0, -s), 0.95, z0, mid, n, run / n, CAST)
	flight(Vector2(16.65, s * 38.1), Vector2(0, s), 0.95, mid, up, n, run / n, CAST)
	var l := mir(rect(12.0, 17.6, 36.8, 38.1), 1, s)
	flat(l, mid, true, STYLES.back.floor, true)
	flat(l, mid - 0.2, false, CREAM, true)
	face(Vector2(12.0, s * 38.1), Vector2(17.6, s * 38.1), mid - 0.2, mid, Vector2(0, s), CAST)
	slope_rail(Vector2(13.9, s * 43.5), z0, Vector2(13.9, s * 38.1), mid)
	slope_rail(Vector2(15.7, s * 38.1), mid, Vector2(15.7, s * 43.5), up)
	slope_rail(Vector2(13.9, s * 38.05), mid, Vector2(15.7, s * 38.05), mid)
	slope_rail(Vector2(13.9, s * 43.55), up, Vector2(15.7, s * 43.55), up)


# ------------------------------------------------------------------ the great rooms

## A fireplace of marble with a mirror over it; c: on the wall.
func _fireplace(c: Vector2, out: Vector2, z: float) -> void:
	var e := out.orthogonal()
	light = 1.0
	box(c + out * 0.20, e, 1.70, 0.40, z, z + 0.02, MARBLE)
	for s: float in [-1.0, 1.0]:
		box(c + e * s * 0.66 + out * 0.16, e, 0.30, 0.32, z, z + 1.12, GREEN, true)
	box(c + out * 0.16, e, 1.62, 0.32, z + 0.92, z + 1.18, GREEN, false, true)
	box(c + out * 0.20, e, 1.90, 0.42, z + 1.18, z + 1.26, MARBLE, true, true)
	face(c - e * 0.52 + out * 0.03, c + e * 0.52 + out * 0.03, z, z + 0.92, out, Color(0.06, 0.05, 0.05, S.F_PAINTED / 255.0), true)
	for k in 3:
		rod(p3(c + e * (k - 1) * 0.16 - e * 0.3 + out * 0.16, z + 0.12 + k * 0.03), p3(c + e * (k - 1) * 0.16 + e * 0.25 + out * 0.14, z + 0.16 + k * 0.05), 0.05, Color(0.34, 0.24, 0.17, S.F_WOOD / 255.0), 6)
	box(c + out * 0.05, e, 1.50, 0.10, z + 1.40, z + 3.10, GOLD, false, true)
	face(c - e * 0.66 + out * 0.105, c + e * 0.66 + out * 0.105, z + 1.50, z + 3.00, out, Color(0.66, 0.70, 0.72, S.F_METAL / 255.0))


## The old courtroom of the Supreme Court: the bench of the justices, 18 feet long, on a platform before a screen of walnut.
func _court() -> void:
	light = 1.0
	var z: float = FL[3]
	var c := Vector2(20.7, 7.8)
	# (as if one looked north at it)
	box(c - Vector2(0, 1.6), Vector2.RIGHT, 8.4, 3.2, z, z + 0.36, WOOD, true)
	box(c - Vector2(0, 3.35), Vector2.RIGHT, 8.4, 0.30, z, z + 0.18, WOOD, true)
	hang(P.PANEL, 1.1, z + 1.48, 1.12)
	for q: float in [-1.0, 0.0, 1.0]:
		var m := c + Vector2(q * 1.95, -2.55 + absf(q) * 0.30)
		var e := Vector2(1.0, -q * 0.30).normalized()
		box(m, e, 1.98, 0.62, z + 0.36, z + 1.48, WHITE, true)
	hang()
	for q: float in [-1.0, 0.0, 1.0]:
		var m := c + Vector2(q * 1.95, -2.55 + absf(q) * 0.30)
		box(m, Vector2(1.0, -q * 0.30).normalized(), 2.10, 0.76, z + 1.48, z + 1.56, WOOD, false, true)
	# The screen behind it with its columns and gable.
	for x: float in [-3.6, -1.2, 1.2, 3.6]:
		column(c + Vector2(x, -0.30), z + 0.36, z + 4.3, 0.15, "corinthian", WOOD, GOLD, 10)
	hang(P.PANEL, 1.3, z + 4.3, 1.3)
	face(c + Vector2(-3.9, -0.12), c + Vector2(3.9, -0.12), z + 0.36, z + 4.3, Vector2(0, -1), WHITE)
	hang()
	box(c - Vector2(0, 0.30), Vector2.RIGHT, 8.2, 0.60, z + 4.3, z + 4.75, WOOD, false, true)
	tri(p3(c + Vector2(-2.2, -0.45), z + 4.75), p3(c + Vector2(2.2, -0.45), z + 4.75), p3(c + Vector2(0, -0.45), z + 5.65), d3(Vector2(0, -1)), WOOD, Vector2(-2.2, 0), Vector2(2.2, 0), Vector2(0, 0.9))
	picture(c + Vector2(-0.85, -0.14), c + Vector2(0.85, -0.14), z + 2.2, z + 3.9, Vector2(0, -1), P.ARMS)
	for m: float in [-1.0, 1.0]:
		_flag(c + Vector2(m * 4.55, -0.55), Vector2(0, -1), z, P.FLAG_USA if m < 0.0 else P.FLAG_STATE)
	# The bar between the court and the public.
	for x: Array in [[14.7, 19.8], [21.6, 26.8]]:
		slope_rail(Vector2(x[0], -1.9), z, Vector2(x[1], -1.9), z, 0.95, GOLD)
	for x: float in [18.0, 23.5]:
		chandelier(Vector2(x, 0.4), 27.3, 1.25, 2, 3.4)
	# The tall clock.
	var k := Vector2(15.0, 5.6)
	box(k, Vector2.RIGHT, 0.50, 0.66, z, z + 2.5, PALE_WOOD, true)
	box(k, Vector2.RIGHT, 0.60, 0.80, z + 2.5, z + 2.65, PALE_WOOD, false, true)
	picture(k + Vector2(0.256, -0.27), k + Vector2(0.256, 0.27), z + 1.85, z + 2.39, Vector2.RIGHT, P.CLOCK)
	for q in 3:
		picture(Vector2(14.61, -5.3 + q * 5.3 - 0.65), Vector2(14.61, -5.3 + q * 5.3 + 0.65), z + 4.6, z + 6.15, Vector2.RIGHT, P.PORTRAIT_1 + q * 3)


## The upper floor of the State Library: iron galleries along its walls, with books behind them, and an iron stair up to them.
func _library() -> void:
	light = 0.95
	var z: float = FL[3]
	var y := z - 0.16
	var deep := 1.55
	# The gallery's floor: the room without its middle.
	var all_ := PackedVector2Array([Vector2(-16.1, -16.2), Vector2(-16.1, 16.2), Vector2(-29.2, 16.2), Vector2(-29.2, 7.8), Vector2(-30.5, 7.8), Vector2(-30.5, -7.8), Vector2(-29.2, -7.8), Vector2(-29.2, -16.2)])
	if InteriorBuilder._signed_area(all_) < 0.0:
		all_.reverse()
	var hole := rect(-29.2 + deep, -16.1 - deep, -16.2 + deep, 16.2 - deep)
	flat(all_, z, true, Color(0.42, 0.40, 0.38, S.F_METAL / 255.0), true, [hole])
	flat(all_, y, false, Color(0.80, 0.74, 0.58, P.T_PLASTER / 255.0), true, [hole])
	for q in 4:
		var a := hole[q]
		var b := hole[(q + 1) % 4]
		face(a, b, y, z, _right(a, b) * -1.0, GOLD)
	# Railing, open where the stair comes up.
	var top := Vector2(-17.65, 13.0)
	for r: Array in [[hole[0], hole[1]], [hole[1], Vector2(hole[1].x, top.y - 0.50)], [Vector2(hole[2].x, top.y + 0.95), hole[2]], [hole[2], hole[3]], [hole[3], hole[0]]]:
		slope_rail(r[0], z, r[1], z, 1.05, IRON)
	# Iron columns under its edge.
	for n: float in [-14.65, -9.8, -4.9, 0.0, 4.9, 9.8]:
		for x: float in [-27.65, -17.65]:
			column(Vector2(x, n), FL[2], y, 0.09, "corinthian", IRON, GOLD, 8)
	# The stair winds three times round its post: any steeper and nobody gets up.
	var c := top + Vector2(-1.46, 0.0)
	rod(p3(c, FL[2]), p3(c, z + 1.2), 0.09, IRON, 8)
	winding(c, [[-2.67, FL[2], 0.09, 1.36], [-0.05, z - 0.02, 0.09, 1.36]], CAST, IRON, 0.20, 0.06)
	winding_rail(c, [[-2.60, FL[2] + 0.2, 1.36], [-0.05, z, 1.36]])
	var step := PackedVector2Array([c, c + round_(-0.05, 1.36), Vector2(top.x, c.y - 0.42), Vector2(top.x, c.y + 0.95)])         # (no farther round, or heads would bump into it from below)
	flat(step, z - 0.02, true, CAST, true)
	flat(step, z - 0.08, false, IRON, true)
	for q in [1, 3]:
		face(step[q], step[(q + 1) % 4], z - 0.08, z - 0.02, _right(step[q], step[(q + 1) % 4]), IRON)
	slope_rail(Vector2(top.x, c.y + 0.95), z, c + Vector2(0.10, 0.07), z, 1.05, IRON)
	var shelves := func(a: Vector2, b: Vector2, z0: float, high: float) -> void:
		var out := -_right(a, b)
		var e := (b - a).normalized()
		var m := (a + b) * 0.5 + out * 0.17
		var l := a.distance_to(b)
		box(m, e, l, 0.34, z0, z0 + high, WOOD, true)
		hang(P.BOOKS_2, 1.35, z0 + high - 0.06, 1.55)
		face(a + out * 0.345 + e * 0.05, b + out * 0.345 - e * 0.05, z0 + 0.12, z0 + high - 0.06, out, WHITE)
		hang()
		box(m, e, l + 0.06, 0.40, z0 + high, z0 + high + 0.08, WOOD)
	for s: float in [-1.0, 1.0]:
		for x: Array in [[-17.0, -16.2], [-20.4, -18.6], [-23.9, -22.1], [-27.4, -25.6]]:
			var a := Vector2(x[0], s * 16.2)
			var b := Vector2(x[1], s * 16.2)
			if s < 0.0:
				shelves.call(a, b, z, 2.6)
			else:
				shelves.call(b, a, z, 2.6)
		shelves.call(Vector2(-16.1, s * 8.7 - 6.0), Vector2(-16.1, s * 8.7 + 6.0), z, 2.6)
		for n: Array in [[11.6, 13.7], [8.0, 9.9]]:
			var a := Vector2(-29.2, s * n[0])
			var b := Vector2(-29.2, s * n[1])
			if (b - a).y > 0.0:
				shelves.call(b, a, z, 2.6)
			else:
				shelves.call(a, b, z, 2.6)
	for n: float in [-10.0, 0.0, 10.0]:
		chandelier(Vector2(-22.6, n), TOPS[3], 1.1, 2, 4.0)


## Railing along a winding stair: [turn, height, radius] at both ends.
func winding_rail(c: Vector2, path: Array, high := 1.0, col := IRON) -> void:
	for k in path.size() - 1:
		var a: Array = path[k]
		var b: Array = path[k + 1]
		var n := maxi(1, ceili(absf(float(b[0]) - float(a[0])) * 24.0))
		for q in n:
			var f0 := float(q) / n
			var f1 := float(q + 1) / n
			var p := c + round_(lerpf(a[0], b[0], f0), lerpf(a[2], b[2], f0))
			var r := c + round_(lerpf(a[0], b[0], f1), lerpf(a[2], b[2], f1))
			var y0 := lerpf(a[1], b[1], f0)
			var y1 := lerpf(a[1], b[1], f1)
			rod(p3(p, y0 + high), p3(r, y1 + high), 0.022, col, 5)
			rod(p3(p, y0 + high * 0.5), p3(r, y1 + high * 0.5), 0.012, col, 4)
			rod(p3(p, y0), p3(p, y0 + high), 0.014, col, 4)
			block4(p3(p, y0), p3(r, y1), p3(r, y1 + high), p3(p, y0 + high))


## The chamber of the House (north) or the Senate (south): two storeys high, galleries on three sides, a ceiling of ruby glass.
func _chamber(s: float) -> void:
	var h := s > 0.0
	var end := wing_end(s)
	var z: float = FL[2]
	var g: float = FL[3]
	var top := 22.9
	ways = []
	for level in [2, 3]:
		_ways_of(level)
	var poly := mir(rect(-11.6, 11.6, 17.0, end), 1, s)
	room(poly, 2, "house" if h else "senate", {"levels": [2, 3], "top": top, "no": ["ceil", "crown"], "use": "cp_chamber", "more": {"s": s, "end": end}})
	light = 1.0
	var paint := Color(0.40, 0.62, 0.58, P.T_PLASTER / 255.0) if h else Color(0.36, 0.46, 0.68, P.T_PLASTER / 255.0)
	var metal := GOLD if h else Color(0.80, 0.82, 0.86, S.F_METAL / 255.0)
	# The galleries: in the back, and along both sides.
	var back := 20.9
	var side := 8.5
	var u := mir(PackedVector2Array([Vector2(-11.6, 17.0), Vector2(11.6, 17.0), Vector2(11.6, end), Vector2(side, end), Vector2(side, back), Vector2(-side, back), Vector2(-side, end), Vector2(-11.6, end)]), 1, s)
	flat(u, g, true, STYLES["house" if h else "senate"].floor, true)
	var low := g - 0.45
	for r: PackedVector2Array in [rect(-11.6, 11.6, 17.0, back), rect(side, 11.6, back, end), rect(-11.6, -side, back, end)]:
		ceiling(mir(r, 1, s), low, [P.CEIL_HOUSE if h else P.CEIL_SENATE, 1.55], true)
	var edge := PackedVector2Array([Vector2(side, end), Vector2(side, back), Vector2(-side, back), Vector2(-side, end)])
	if not h:
		edge = PackedVector2Array([Vector2(-side, -end), Vector2(-side, -back), Vector2(side, -back), Vector2(side, -end)])
	for k in 3:
		var a := edge[k]
		var b := edge[k + 1]
		var out := _right(a, b)
		hang(P.BAND_HOUSE if h else P.BAND_SENATE, 0.9, g, 0.45, 1)
		face(a, b, low, g, out, WHITE, true)
		hang()
	sweep(edge, false, [Vector2(0.0, low), Vector2(0.10, low + 0.02), Vector2(0.10, low + 0.08), Vector2(0.0, low + 0.10)], metal)
	sweep(edge, false, [Vector2(0.0, g - 0.05), Vector2(0.14, g), Vector2(0.14, g + 0.10), Vector2(0.05, g + 0.12), Vector2(0.05, g + 0.70), Vector2(0.10, g + 0.72), Vector2(0.10, g + 0.80), Vector2(-0.10, g + 0.80), Vector2(-0.10, g)], paint, true)
	for k in 3:
		slope_rail(edge[k], g + 0.80, edge[k + 1], g + 0.80, 0.24, metal)
	# Columns under the galleries' edge, and pilasters over them.
	var spots := []
	for m: float in [1.0, -1.0]:
		for n: float in [back, 24.7, 28.5, 32.2, minf(end - 0.6, 36.0)]:
			spots.append(Vector2(m * side, s * n))
		spots.append(Vector2(m * 2.9, s * back))
	for p: Vector2 in spots:
		column(p, z, low, 0.17, "corinthian", RED if h else Color(0.86, 0.86, 0.84, S.MARBLE / 255.0), metal, 12)
	for m: float in [1.0, -1.0]:
		for n: float in [17.35, 21.0, 24.7, 28.5, 32.2, 35.9]:
			if n < end - 0.3:
				pilaster(Vector2(m * 11.6, s * n), Vector2(-m, 0), g, top - 1.2, 0.5, 0.14, "corinthian", paint, metal)
	# Benches for the public, on steps.
	var bench := func(c: Vector2, e: Vector2, out: Vector2, l: float, y: float) -> void:
		box(c, e, l, 0.42, y + 0.38, y + 0.44, PALE_WOOD, false, true)
		box(c - out * 0.22, e, l, 0.05, y + 0.44, y + 0.92, PALE_WOOD)
		for q: float in [-0.5, 0.0, 0.5]:
			box(c + e * q * (l - 0.1), e, 0.05, 0.42, y, y + 0.38, PALE_WOOD)
		block4(p3(c - e * l * 0.5 - out * 0.22, y + 0.92), p3(c + e * l * 0.5 - out * 0.22, y + 0.92), p3(c + e * l * 0.5 + out * 0.2, y + 0.44), p3(c - e * l * 0.5 + out * 0.2, y + 0.44))
		block4(p3(c - e * l * 0.5 + out * 0.2, y), p3(c + e * l * 0.5 + out * 0.2, y), p3(c + e * l * 0.5 + out * 0.2, y + 0.44), p3(c - e * l * 0.5 + out * 0.2, y + 0.44))
	for m: float in [1.0, -1.0]:
		for n: float in [23.4, 27.2, 31.0] + ([34.6] if h else []):
			for q in 2:
				bench.call(Vector2(m * (9.35 + q * 0.95), s * n), Vector2(0, 1), Vector2(-m, 0), 2.7, g)
		for q in 2:
			bench.call(Vector2(m * 5.0, s * (20.1 - q * 0.95)), Vector2.RIGHT, Vector2(0, s), 5.0 if m < 0.0 or q == 0 else 1.6, g)
	_chamber_ceiling(s, end, top, metal)
	_rostrum(s, end, z, metal)
	var lamps := [Vector2(-4.6, 23.6), Vector2(4.6, 23.6), Vector2(-4.6, 28.6), Vector2(4.6, 28.6), Vector2(-4.6, 33.6), Vector2(4.6, 33.6)] if h else [Vector2(-4.6, 23.6), Vector2(4.6, 23.6), Vector2(-4.6, 30.6), Vector2(4.6, 30.6)]
	for p: Vector2 in lamps:
		chandelier(Vector2(p.x, p.y * s), top - 0.4, 1.35, 2, 3.4)


## Beams that cross, and in every field a pane with a state's coat of arms.
func _chamber_ceiling(s: float, end: float, top: float, metal: Color) -> void:
	var h := s > 0.0
	var nx := 8
	var nn := 7 if h else 6
	var dx := 23.2 / nx
	var dn := (end - 17.0) / nn
	var y := top - 0.42
	var paint := Color(0.72, 0.38, 0.27, P.T_PLASTER / 255.0) if h else Color(0.20, 0.28, 0.50, P.T_PLASTER / 255.0)
	for i in nx:
		for j in nn:
			var c := Vector2(-11.6 + (i + 0.5) * dx, s * (17.0 + (j + 0.5) * dn))
			var a := Vector2(dx, dn) * 0.5 - Vector2(0.17, 0.17)
			var pane := Vector2(0.86, 0.86) * minf(a.x, a.y)
			light = 1.0
			# The sides of the field, then a border, then the glass with the daylight of the skylight behind it.
			var o := rect(c.x - a.x, c.x + a.x, c.y - a.y, c.y + a.y)
			for q in 4:
				face(o[q], o[(q + 1) % 4], y, top, -_right(o[q], o[(q + 1) % 4]), paint)
			hang(P.CEIL_HOUSE if h else P.CEIL_SENATE, a.x * 2.0, c.y + a.y, a.y * 2.0, -1, c.x - a.x)
			flat(o, top, false, WHITE)
			hang()
			light = 1.35
			var g := rect(c.x - pane.x, c.x + pane.x, c.y - pane.y, c.y + pane.y)
			hang(P.SEAL_1 + (i * 3 + j) % 4, pane.x * 2.0, c.y + pane.y, pane.y * 2.0, -1, c.x - pane.x)
			flat(g, top - 0.03, false, WHITE)
			hang()
	light = 1.0
	for i in nx + 1:
		var x := -11.6 + i * dx
		flat(mir(rect(maxf(x - 0.17, -11.6), minf(x + 0.17, 11.6), 17.0, end), 1, s), y, false, metal)
	for j in nn + 1:
		var n := 17.0 + j * dn
		flat(mir(rect(-11.6, 11.6, maxf(n - 0.17, 17.0), minf(n + 0.17, end)), 1, s), y - 0.004, false, metal)
	var in_ := mir(rect(-11.6, 11.6, 17.0, end), 1, s)
	in_.reverse()
	sweep(in_, true, [Vector2(0.0, y - 0.30), Vector2(0.10, y - 0.28), Vector2(0.12, y - 0.16), Vector2(0.34, y - 0.04), Vector2(0.34, y)], metal)


## Where the Speaker or the President of the Senate sits: three curved steps of walnut before a gate of columns.
func _rostrum(s: float, end: float, z: float, metal: Color) -> void:
	var h := s > 0.0
	light = 1.0
	var c := Vector2(0, s * end)
	# Turns that look into the room: from west over the middle to east.
	var from := 0.5 if h else 0.0
	var to := from + 0.5
	for q: Array in [[4.6, 0.0, 0.20], [3.3, 0.20, 0.56]]:
		hang(P.PANEL, 1.0, z + q[2], q[2] - q[1])
		turned(c, [Vector2(q[0], z + q[1]), Vector2(q[0], z + q[2])], 20, WHITE, false, from, to, true)
		hang()
		turned(c, [Vector2(q[0] + 0.04, z + q[2] - 0.03), Vector2(q[0] + 0.04, z + q[2]), Vector2(0.0, z + q[2])], 20, STYLES["house" if h else "senate"].floor, false, from, to, true)
	# The clerks' desk, curved, and the high desk behind it.
	for q: Array in [[3.95, 3.40, 0.20, 1.10, 0.08], [2.35, 1.75, 0.56, 1.75, 0.10]]:
		var a := from + q[4] as float
		var b := to - q[4] as float
		hang(P.PANEL, 1.0, z + q[3], q[3] - q[2])
		turned(c, [Vector2(q[0], z + q[2]), Vector2(q[0], z + q[3])], 16, WHITE, false, a, b, true)
		turned(c, [Vector2(q[1], z + q[2]), Vector2(q[1], z + q[3])], 16, WHITE, true, a, b, true)
		for t: float in [a, b]:
			var w := round_(t, 1.0)
			face(c + w * q[1], c + w * q[0], z + q[2], z + q[3], w.orthogonal() * (1.0 if t == a else -1.0), WHITE, true)
		hang()
		turned(c, [Vector2(q[0] + 0.07, z + q[3]), Vector2(q[0] + 0.07, z + q[3] + 0.05), Vector2(q[1] - 0.05, z + q[3] + 0.05), Vector2(q[1] - 0.05, z + q[3])], 16, WOOD, false, a, b, true)
	# The gate with the coat of arms, and the boards that show how everybody voted.
	var out := Vector2(0, -s)
	for x: float in [-1.75, 1.75]:
		column(c + Vector2(x, -s * 0.35), z + 0.56, z + 4.6, 0.19, "corinthian", WOOD, metal, 12)
	hang(P.PANEL, 1.3, z + 4.6, 1.4)
	face(c + Vector2(-2.0, -s * 0.10), c + Vector2(2.0, -s * 0.10), z + 0.56, z + 4.6, out, WHITE)
	hang()
	box(c + out * 0.35, Vector2.RIGHT, 4.4, 0.70, z + 4.6, z + 5.05, WOOD, false, true)
	tri(p3(c + out * 0.60 + Vector2(-2.2, 0), z + 5.05), p3(c + out * 0.60 + Vector2(2.2, 0), z + 5.05), p3(c + out * 0.60, z + 5.95), d3(out), WOOD, Vector2(-2.2, 0), Vector2(2.2, 0), Vector2(0, 0.9))
	for m: float in [-1.0, 1.0]:
		var foot := c + out * 0.66 + Vector2(m * 2.3, 0)
		quad(p3(foot, z + 5.05), p3(c + out * 0.66, z + 6.0), p3(c + out * 0.05, z + 6.0), p3(foot - out * 0.61, z + 5.05), (Vector3.UP * 2.2 + Vector3(m, 0, 0) * 0.9).normalized(), metal, Vector2.ZERO, Vector2(2.4, 0), Vector2(2.4, 0.6), Vector2(0, 0.6))
	picture(c + Vector2(-1.15, -s * 0.13), c + Vector2(1.15, -s * 0.13), z + 2.2, z + 4.5, out, P.ARMS)
	for m: float in [-1.0, 1.0]:
		var b := c + out * 0.06 + Vector2(m * 5.4, 0)
		box(b, Vector2.RIGHT, 3.3, 0.12, z + 3.1, z + 6.4, metal, false, true)
		picture(b + out * 0.065 - Vector2(1.55, 0), b + out * 0.065 + Vector2(1.55, 0), z + 3.2, z + 6.3, out, (P.BOARD_1 if m < 0.0 else P.BOARD_2) if h else P.BOARD_3)
		var q := c + out * 0.06 + Vector2(m * 3.0, 0)
		box(q, Vector2.RIGHT, 1.16, 0.10, z + 3.1, z + 4.7, GOLD, false, true)
		picture(q + out * 0.055 - Vector2(0.53, 0), q + out * 0.055 + Vector2(0.53, 0), z + 3.17, z + 4.63, out, P.PORTRAIT_1 + (0 if m < 0.0 else 2) + (0 if h else 5))
		_flag(c + out * 0.55 + Vector2(m * 2.75, 0), out, z + 0.2, P.FLAG_USA if m < 0.0 else P.FLAG_STATE)


## A flag on a staff that stands on the floor, hanging down in folds.
func _flag(f: Vector2, out: Vector2, y: float, pic: int) -> void:
	var e := out.orthogonal()
	turned(f, [Vector2(0.15, y), Vector2(0.15, y + 0.03), Vector2(0.03, y + 0.07)], 10, GOLD)
	rod(p3(f, y), p3(f, y + 2.8), 0.022, GOLD, 6)
	turned(f, [Vector2(0.0, y + 2.8), Vector2(0.05, y + 2.85), Vector2(0.0, y + 2.92)], 6, GOLD)
	for i in 3:
		var x := f + e * (i - 1) * 0.13 + out * (0.05 + 0.04 * (i % 2))
		quad(p3(x - e * 0.10, y + 0.80), p3(x + e * 0.10, y + 0.75), p3(f + e * ((i - 1) * 0.04 + 0.03) + out * 0.04, y + 2.7), p3(f + e * ((i - 1) * 0.04 - 0.03) + out * 0.04, y + 2.7), d3(out), Color.WHITE,
			Vector2(i / 3.0, 1), Vector2((i + 1) / 3.0, 1), Vector2((i + 1) / 3.0, 0), Vector2(i / 3.0, 0), pic)


# ------------------------------------------------------------------ the dome

const DRUM := 5.6                                                       ## radius of the inner dome's foot
const COVE := [Vector2(6.78, 28.0), Vector2(6.74, 28.9), Vector2(6.55, 30.1), Vector2(6.18, 31.4), Vector2(5.6, 33.0)]
const INNER := [Vector2(5.6, 44.0), Vector2(5.56, 45.2), Vector2(5.40, 46.5), Vector2(5.08, 47.8), Vector2(4.60, 49.0), Vector2(3.95, 50.2), Vector2(3.15, 51.3), Vector2(2.25, 52.2), Vector2(1.30, 52.8)]
const LIGHTS := [35.4, 39.6]                                            ## its windows: sill and crown


## What is seen of the dome from below: the muses, a drum with windows, coffers, and stars in the eye of it.
func _dome() -> void:
	light = 1.0
	var n := 48
	turned(Vector2.ZERO, [Vector2(WELL + 0.02, 27.72), Vector2(WELL - 0.12, 27.80), Vector2(WELL - 0.16, 27.98), Vector2(WELL - 0.04, 28.08)], n, GOLD, true)
	for k in 8:
		turned(Vector2.ZERO, COVE, 5, WHITE, true, (k + 0.10) / 8.0, (k + 0.90) / 8.0, false, true, P.MUSE_1 + k)
		turned(Vector2.ZERO, COVE, 2, WHITE, true, (k - 0.10) / 8.0, (k + 0.10) / 8.0, false, true, P.COVE)
	turned(Vector2.ZERO, [Vector2(5.62, 32.95), Vector2(5.44, 33.05), Vector2(5.40, 33.3), Vector2(5.6, 33.4)], n, GOLD, true)
	turned(Vector2.ZERO, [Vector2(DRUM, 33.4), Vector2(DRUM, 34.5)], n, WHITE, true, 0.0, 1.0, false, false, P.BAND_ROTUNDA, Vector2(16.0, 0.5))
	turned(Vector2.ZERO, [Vector2(DRUM, 34.5), Vector2(DRUM - 0.12, 34.55), Vector2(DRUM - 0.12, 34.68), Vector2(DRUM, 34.72)], n, GOLD, true)
	var gaps := range(8).map(func(i): return [i / 8.0, 1.05, LIGHTS[0], LIGHTS[1], 0.525])
	round_wall(Vector2.ZERO, DRUM, 34.7, 41.9, true, n, Color(0.95, 0.80, 0.62, P.T_PLASTER / 255.0), gaps, true)
	for h: Array in gaps:
		_niche(h, DRUM, 0.18, GOLD)
	for i in 16:
		var w := round_((i + 0.5) / 16.0, DRUM - 0.01)
		pilaster(w, -w.normalized(), 34.72, 41.9, 0.46, 0.12, "corinthian", GREEN if i % 2 == 0 else RED, GOLD)
	turned(Vector2.ZERO, [Vector2(DRUM, 41.9), Vector2(DRUM, 43.2)], n, WHITE, true, 0.0, 1.0, false, false, P.BAND_ROTUNDA, Vector2(14.0, 0.5))
	turned(Vector2.ZERO, [Vector2(DRUM, 43.2), Vector2(DRUM - 0.10, 43.25), Vector2(DRUM - 0.14, 43.5), Vector2(DRUM - 0.34, 43.75), Vector2(DRUM - 0.34, 43.9), Vector2(DRUM - 0.02, 44.0)], n, GOLD, true)
	turned(Vector2.ZERO, INNER, n, WHITE, true, 0.0, 1.0, false, true, P.COFFER, Vector2(24.0, 9.0))
	turned(Vector2.ZERO, [Vector2(1.34, 52.72), Vector2(1.20, 52.75), Vector2(1.18, 52.95), Vector2(1.24, 53.05)], 32, GOLD, true)
	light = 1.5
	hang(P.STARS, 2.6, 1.3, 2.6, -1, -1.3)
	flat(circle(1.28, 32), 53.02, false, WHITE)
	hang()
	light = 1.0


## What is seen of a round wall's thickness in a hole in it, and glass that nobody falls through.
func _niche(h: Array, r: float, thick: float, col: Color) -> void:
	var w := round_(h[0], 1.0)
	var e := w.orthogonal()
	var half: float = h[1] * 0.5
	var x := sqrt(r * r - half * half)
	var a := w * (x + thick) - e * half
	var b := w * (x + thick) + e * half
	var hole := [0.0, half * 2.0, h[2], h[3], h[4]]
	reveal(a, b, w, hole, 0.0, thick + 0.05, col)
	trim(w * x - e * half, w * x + e * half, -w, hole, 0.12, 0.05, col, 6)
	block4(p3(a, h[2]), p3(b, h[2]), p3(b, h[3]), p3(a, h[3]))
	for k in 3:
		rod(p3(w * (x + 0.09) + e * half * (k - 1) * 0.5, h[2]), p3(w * (x + 0.09) + e * half * (k - 1) * 0.5, float(h[3]) - 0.1), 0.02, IRON, 4)
	for y: float in [1.2, 2.4]:
		rod(p3(w * (x + 0.09) - e * half, float(h[2]) + y), p3(w * (x + 0.09) + e * half, float(h[2]) + y), 0.02, IRON, 4)


# ------------------------------------------------------------------ the climb

const CLIMB_DOOR := 0.0575            ## where the door to it is in the wall of the highest gallery
const PLATFORM := 53.6                ## over the eye of the inner dome


## From the fourth floor up between the two shells of the dome: a stair in the wall to the attic, one round the inner dome to the ring of columns,
## on to a platform over its eye, and a winding one to the lantern.
func _climb() -> void:
	light = 0.8
	var z4: float = FL[4]
	var attic := Capitol.ATTIC
	var n := 48
	# In the wall.
	var t0 := 0.072
	var t1 := 0.186
	var r0 := RING + 0.22
	var r1 := 10.60
	var gaps_ := [[CLIMB_DOOR, 0.9, z4, z4 + 2.15, 0.0]]
	for q in 4:
		gaps_.append([q * 0.25, GATES[4][0] + 0.04, z4, z4 + GATES[4][1] + 0.02, GATES[4][2]])      # (the ways to the halls)
	round_wall(Vector2.ZERO, RING + 0.20, z4, attic, false, n * 2, RAW, gaps_, true)
	turned(Vector2.ZERO, [Vector2(r1, z4), Vector2(r1, attic + 0.02)], 12, RAW, true, 0.030, 0.200, true)
	for t: float in [0.040, t1 + 0.004]:
		var w := round_(t, 1.0)
		face(w * (RING + 0.1), w * (r1 + 0.1), z4, attic, w.orthogonal() * (-1.0 if t < 0.1 else 1.0) * -1.0, RAW, true)
	ring(Vector2.ZERO, RING - 0.03, r1, z4, true, 6, BOARDS, true, 0.035, t0 + 0.002)
	var w0 := round_(CLIMB_DOOR, 1.0)
	reveal(w0 * (RING + 0.2) - w0.orthogonal() * 0.45, w0 * (RING + 0.2) + w0.orthogonal() * 0.45, w0, [0.0, 0.9, z4, z4 + 2.15, 0.0], 0.0, 0.24, WOOD)
	trim(w0 * (RING - 0.02) - w0.orthogonal() * 0.45, w0 * (RING - 0.02) + w0.orthogonal() * 0.45, -w0, [0.0, 0.9, z4, z4 + 2.15, 0.0], 0.14, 0.05, WOOD)
	sign_(w0 * (RING - 0.10), -w0, z4 + 2.32, P.SIGNS_2, 1, 1.3)
	winding(Vector2.ZERO, [[t0, z4, r0, r1 - 0.02], [t1, attic, r0, r1 - 0.02]], BOARDS, RAW, 0.185, 0.10)
	# The attic: a floor of boards round the foot of the inner dome.
	light = 0.72
	ring(Vector2.ZERO, 6.95, r0 - 0.02, attic, true, n, BOARDS, true)
	ring(Vector2.ZERO, r0 - 0.02, r1, attic, true, 40, BOARDS, true, t1, t0 + 1.0)
	ring(Vector2.ZERO, RING, r1, attic - 0.05, false, 6, BOARDS, true, 0.03, t0)
	winding_rail(Vector2.ZERO, [[t0 + 0.012, attic, r0 - 0.03], [t1 - 0.012, attic, r0 - 0.03]])
	var roof_ := [0.25, 1.3, Capitol.HIGH_ROOF + 0.02, Capitol.HIGH_ROOF + 2.25, 0.0]
	round_wall(Vector2.ZERO, r1, attic, 33.9, true, n, RAW, [roof_], true)
	_door_in_round(roof_, 11.0, r1)
	ring(Vector2.ZERO, 7.4, r1, 33.9, false, n, BOARDS)
	# The back of the coves, boarded.
	turned(Vector2.ZERO, COVE.map(func(p): return p + Vector2(0.17, 0.0)), n, BOARDS, false, 0.0, 1.0, true, true)
	# Up to the door on the roof.
	var sill := Capitol.HIGH_ROOF + 0.02
	winding(Vector2.ZERO, [[0.192, attic, 9.3, r1 - 0.02], [0.236, sill, 9.3, r1 - 0.02], [0.266, sill, 9.3, r1 - 0.02]], BOARDS, BOARDS, 0.19, 0.08)
	winding_rail(Vector2.ZERO, [[0.196, attic + 0.1, 9.32], [0.236, sill, 9.32], [0.266, sill, 9.32]])
	winding_rail(Vector2.ZERO, [[0.266, sill, 9.32], [0.2662, sill, r1]])
	# Round the inner dome to the ring of columns.
	var door := Capitol.PERISTYLE
	var one := [[-0.03, attic, 7.02, 8.02], [0.10, attic + 3.3, 6.42, 7.42], [0.212, door, 5.80, 7.36], [0.288, door, 5.80, 7.36]]
	winding(Vector2.ZERO, one, BOARDS, BOARDS, 0.19, 0.08)
	winding_rail(Vector2.ZERO, one.slice(0, 3).map(func(p): return [p[0], p[1], float(p[3]) - 0.03]))
	light = 0.85
	var gaps := []
	for i in CapitolExterior.RIBS:
		if i == 4:
			gaps.append([i / 16.0, 1.1, door, door + 2.3, 0.0])
		elif i % 2 == 0:
			gaps.append([i / 16.0, 1.15, door + 1.3, door + 5.3, 0.575])
	round_wall(Vector2.ZERO, 7.4, 33.9, 42.5, true, n, RAW, gaps, true)
	_door_in_round(gaps[2], 7.8, 7.4)
	round_wall(Vector2.ZERO, 7.4, 42.5, 46.9, true, n, RAW, range(16).map(func(i): return [i / 16.0, 0.9, 43.8, 45.4, 0.0]), true)
	var shell: Array = CapitolExterior.SHELL.map(func(p): return Vector2(maxf(p.x - 0.22, 2.3), p.y)) + [Vector2(2.3, 61.9)]
	turned(Vector2.ZERO, shell, n, Color(0.46, 0.36, 0.28, S.OLD_PLANKS / 255.0), true, 0.0, 1.0, true, true)
	# The back of the inner dome.
	turned(Vector2.ZERO, [Vector2(5.77, 33.0), Vector2(5.77, 34.9)], n, BOARDS, false, 0.0, 1.0, true)
	round_wall(Vector2.ZERO, 5.77, 34.9, 41.9, false, n, BOARDS, range(8).map(func(i): return [i / 8.0, 1.05, LIGHTS[0], LIGHTS[1], 0.525]), true)
	turned(Vector2.ZERO, [Vector2(5.77, 41.9)] + INNER.map(func(p): return p + Vector2(0.17, 0.05)), n, BOARDS, false, 0.0, 1.0, true, true)
	# Ribs of iron up the shell.
	for i in 16:
		var w := round_((i + 0.5) / 16.0, 1.0)
		for q in range(0, shell.size() - 3, 2):
			var a: Vector2 = shell[q]
			var b: Vector2 = shell[q + 2]
			rod(p3(w * (a.x - 0.08), a.y), p3(w * (b.x - 0.08), b.y), 0.05, IRON, 4)
	var last := 1.12
	var two := [[0.286, door, 5.80, 7.36], [0.60, 41.8, 5.80, 7.30], [0.82, 47.4, 5.72, 6.86], [0.94, 50.3, 4.75, 5.95], [last, PLATFORM, 3.10, 4.45]]
	winding(Vector2.ZERO, two, BOARDS, BOARDS, 0.19, 0.08)
	winding_rail(Vector2.ZERO, two.slice(1).map(func(p): return [p[0], p[1], float(p[3]) - 0.02]))
	winding_rail(Vector2.ZERO, two.slice(2).map(func(p): return [p[0], p[1], float(p[2]) + 0.02]))
	# The platform, open where the stair comes up.
	ring(Vector2.ZERO, 0.0, 3.05, PLATFORM, true, 32, BOARDS, true)
	ring(Vector2.ZERO, 3.05, 5.6, PLATFORM, true, 32, BOARDS, true, last, last + 0.80)
	ring(Vector2.ZERO, 0.0, 3.05, PLATFORM - 0.12, false, 32, BOARDS)
	ring(Vector2.ZERO, 3.05, 5.6, PLATFORM - 0.12, false, 32, BOARDS, false, last - 0.004, last + 0.80)
	winding_rail(Vector2.ZERO, [[last + 0.80, PLATFORM, 3.05], [last + 0.995, PLATFORM, 3.05]])
	var t2 := round_(last + 0.80, 1.0)
	slope_rail(t2 * 3.05, PLATFORM, t2 * 5.0, PLATFORM, 1.0, IRON)
	winding_rail(Vector2.ZERO, [[last + 0.80, PLATFORM, 4.98], [last, PLATFORM, 4.98]])
	light = 1.4
	turned(Vector2(1.9, -1.2), [Vector2(0.0, PLATFORM + 0.75), Vector2(0.16, PLATFORM + 0.80), Vector2(0.16, PLATFORM + 1.0), Vector2(0.0, PLATFORM + 1.05)], 8, GLOW)
	light = 0.75
	box(Vector2(1.9, -1.2), Vector2.RIGHT, 0.6, 0.6, PLATFORM, PLATFORM + 0.74, BOARDS, true)
	# Once more round, up to the lantern.
	var y1 := Capitol.LANTERN
	var turns := (y1 - PLATFORM) / 3.05 + 1.0
	rod(p3(Vector2.ZERO, PLATFORM), p3(Vector2.ZERO, y1 + 1.0), 0.09, IRON, 8)
	var three := [[-turns, PLATFORM, 0.09, 1.18], [-0.03, y1, 0.09, 1.18], [0.07, y1, 0.09, 1.24]]
	winding(Vector2.ZERO, three, CAST, IRON, 0.19, 0.06)
	winding_rail(Vector2.ZERO, [[-turns + 0.06, PLATFORM + 0.2, 1.18], [-0.40, y1 - 1.13, 1.18]])
	light = 0.9
	ring(Vector2.ZERO, 1.2, 2.02, y1, true, 32, Color(0.60, 0.58, 0.54, S.CONCRETE_FLOOR / 255.0), true)
	ring(Vector2.ZERO, 1.2, 2.32, y1 - 0.10, false, 32, BOARDS)
	turned(Vector2.ZERO, [Vector2(1.2, y1 - 0.10), Vector2(1.2, y1)], 24, IRON, true)
	winding_rail(Vector2.ZERO, [[0.07, y1, 1.22], [0.95, y1, 1.22]])


## A doorway through a round wall between two radii: its sides, its lintel and its sill.
func _door_in_round(h: Array, outer: float, inner: float) -> void:
	var w := round_(h[0], 1.0)
	var e := w.orthogonal()
	var half: float = h[1] * 0.5
	var x0 := sqrt(inner * inner - half * half)
	reveal(w * (outer + 0.02) - e * half, w * (outer + 0.02) + e * half, w, [0.0, half * 2.0, h[2], h[3], h[4]], 0.0, outer + 0.02 - x0, WOOD, true)
