class_name MallBuilder
extends RefCounted
## The inside of a mall (Mall): concourses with their upper floors, escalators and skylights, the storefronts
## and stores along them, the department stores, and the service tunnel in the basement. What stands in all of it is
## MallFurnish's work, later and store by store: here every store only becomes an entry of "homes".
## Safe on worker threads.
##
## Rooms (data/malls.json, tools/malls.py): "k" hall, store, vacant, service, restroom or anchor; "l" its floor; "r"
## its outline and "i" the ones of what stands in it; "o" openings [edge, from, to, height of the foot, height, kind,
## the room behind it]; "m", "d", "w" the middle of the front, the way in, the width; "b" the store.

const S = preload("res://scripts/surfaces.gd")
const K = preload("res://scripts/skins.gd")
const WHITE := Color(0.92, 0.91, 0.88)
const CEILING := 4.0              ## of the stores
const SLAB := 0.7                 ## from a ceiling to the floor above it
const SIGN := [3.02, 3.94]        ## a storefront's sign, above the floor
const RUN := 9.35                 ## how far an escalator goes for one floor
const RAIL := 1.05
const BLOCK := 14.0               ## things in the concourses come in blocks of this size
const LAMP_STEP := 9.0            ## between the lamps of the tunnel
const STEEL := Color(0.62, 0.63, 0.64, S.F_METAL / 255.0)
const DARK_STEEL := Color(0.20, 0.20, 0.21, S.F_METAL / 255.0)

## [floor, its inlay, walls, ceiling, pillars between the stores] of the concourses, by the mall's tier.
const HALLS := {
	"u": [[S.MARBLE, Color(0.86, 0.83, 0.76)], [S.TILE_LARGE, Color(0.74, 0.68, 0.58)], [S.PAINT, Color(0.85, 0.81, 0.74)], [S.PAINT, Color(0.90, 0.88, 0.84)], [S.TRAVERTINE, Color(0.84, 0.79, 0.69)]],
	"m0": [[S.TILE_LARGE, Color(0.80, 0.74, 0.64)], [S.TERRAZZO, Color(0.86, 0.82, 0.75)], [S.PAINT, Color(0.82, 0.76, 0.66)], [S.PAINT, Color(0.88, 0.86, 0.80)], [S.PAINT, Color(0.78, 0.68, 0.55)]],
	"m1": [[S.TERRAZZO, Color(0.82, 0.80, 0.75)], [S.TILE_LARGE, Color(0.66, 0.58, 0.50)], [S.PAINT, Color(0.77, 0.77, 0.73)], [S.CEILING_2X2, Color(0.86, 0.86, 0.83)], [S.F_WOOD, Color(0.60, 0.45, 0.32)]],
	"m2": [[S.TILE_LARGE, Color(0.84, 0.81, 0.75)], [S.CHECKER, Color(0.88, 0.85, 0.80)], [S.PAINT, Color(0.80, 0.77, 0.68)], [S.PAINT, Color(0.88, 0.87, 0.83)], [S.PAINT, Color(0.52, 0.60, 0.58)]],
	"m3": [[S.TERRACOTTA_FLOOR, Color(0.66, 0.47, 0.36)], [S.TILE_LARGE, Color(0.80, 0.73, 0.62)], [S.PAINT, Color(0.80, 0.72, 0.60)], [S.CEILING_2X4, Color(0.86, 0.84, 0.79)], [S.F_WOOD, Color(0.50, 0.36, 0.24)]],
	"o": [[S.VCT, Color(0.78, 0.77, 0.73)], [S.CARPET_TILES, Color(0.34, 0.40, 0.48)], [S.PAINT, Color(0.74, 0.76, 0.78)], [S.METAL_DECK, Color(0.84, 0.85, 0.86)], [S.PAINT, Color(0.24, 0.42, 0.62)]],
}
## Looks of the stores by kind: [floors, walls, ceilings]. Kinds that aren't here look like "gifts".
const STORES := {
	"women": [[[S.OAK, Color(0.70, 0.56, 0.40)], [S.TILE_LARGE, Color(0.86, 0.84, 0.80)], [S.CARPET, Color(0.60, 0.56, 0.52)]], [[S.PAINT, Color(0.93, 0.90, 0.87)], [S.PAINT, Color(0.90, 0.83, 0.82)]], [[S.PAINT, WHITE]]],
	"men": [[[S.WIDE_PLANK, Color(0.48, 0.36, 0.25)], [S.CARPET, Color(0.32, 0.33, 0.36)]], [[S.PAINT, Color(0.72, 0.72, 0.70)], [S.WOOD_PANEL, Color(0.46, 0.34, 0.24)]], [[S.PAINT, WHITE]]],
	"teen": [[[S.CONCRETE_FLOOR, Color(0.50, 0.50, 0.50)], [S.OLD_PLANKS, Color(0.48, 0.40, 0.33)]], [[S.BRICK_PAINTED, Color(0.24, 0.24, 0.26)], [S.PAINT, Color(0.30, 0.30, 0.33)], [S.BRICK, Color(0.52, 0.33, 0.26)]], [[S.METAL_DECK, Color(0.20, 0.20, 0.22)]]],
	"shoes": [[[S.CARPET_TILES, Color(0.32, 0.34, 0.37)], [S.LAMINATE, Color(0.62, 0.48, 0.34)]], [[S.PAINT, Color(0.88, 0.88, 0.87)], [S.PAINT, Color(0.34, 0.36, 0.40)]], [[S.CEILING_2X4, WHITE], [S.METAL_DECK, Color(0.30, 0.30, 0.32)]]],
	"jewelry": [[[S.CARPET, Color(0.36, 0.32, 0.38)], [S.CARPET, Color(0.52, 0.46, 0.38)]], [[S.WOOD_PANEL, Color(0.44, 0.30, 0.20)], [S.PAINT, Color(0.86, 0.82, 0.74)]], [[S.PAINT, WHITE]]],
	"food": [[[S.TILE_SQUARE, Color(0.62, 0.42, 0.33)], [S.TILE_LARGE, Color(0.58, 0.54, 0.50)]], [[S.TILE_SUBWAY, Color(0.92, 0.92, 0.90)]], [[S.CEILING_2X4, WHITE]]],
	"restaurant": [[[S.OLD_PLANKS, Color(0.46, 0.34, 0.24)], [S.TILE_LARGE, Color(0.52, 0.46, 0.40)]], [[S.BRICK, Color(0.52, 0.32, 0.25)], [S.PAINT, Color(0.68, 0.52, 0.36)], [S.PAINT, Color(0.42, 0.50, 0.46)]], [[S.PAINT, Color(0.40, 0.36, 0.33)], [S.METAL_DECK, Color(0.24, 0.23, 0.23)]]],
	"toys": [[[S.VCT, Color(0.86, 0.82, 0.72)], [S.CHECKER, Color(0.92, 0.92, 0.92)]], [[S.PAINT, Color(0.94, 0.80, 0.40)], [S.PAINT, Color(0.52, 0.76, 0.88)]], [[S.CEILING_2X4, WHITE]]],
	"games": [[[S.CARPET_TILES, Color(0.24, 0.25, 0.28)]], [[S.PAINT, Color(0.30, 0.31, 0.34)], [S.PAINT, Color(0.84, 0.84, 0.84)]], [[S.CEILING_2X4, WHITE], [S.METAL_DECK, Color(0.20, 0.20, 0.21)]]],
	"arcade": [[[S.CARPET_ARCADE, Color(0.34, 0.29, 0.48)]], [[S.PAINT, Color(0.22, 0.16, 0.34)]], [[S.PAINT, Color(0.10, 0.10, 0.14)]]],
	"cinema": [[[S.CARPET_ARCADE, Color(0.34, 0.29, 0.48)], [S.CARPET_HOTEL, Color(0.52, 0.20, 0.20)]], [[S.PAINT, Color(0.46, 0.16, 0.18)]], [[S.PAINT, Color(0.18, 0.16, 0.18)]]],
	"salon": [[[S.TILE_LARGE, Color(0.36, 0.35, 0.35)], [S.VCT, Color(0.86, 0.85, 0.84)]], [[S.PAINT, Color(0.90, 0.89, 0.92)], [S.PAINT, Color(0.62, 0.70, 0.74)]], [[S.CEILING_2X2, WHITE]]],
	"department": [[[S.TILE_LARGE, Color(0.86, 0.84, 0.79)], [S.VCT, Color(0.84, 0.82, 0.77)]], [[S.PAINT, Color(0.92, 0.91, 0.87)]], [[S.CEILING_2X4, WHITE]]],
	"bigbox": [[[S.VCT, Color(0.84, 0.83, 0.80)], [S.CONCRETE_FLOOR, Color(0.62, 0.61, 0.59)]], [[S.PAINT, Color(0.90, 0.90, 0.88)]], [[S.METAL_DECK, Color(0.82, 0.83, 0.83)]]],
	"gym": [[[S.CARPET_TILES, Color(0.28, 0.28, 0.32)]], [[S.PAINT, Color(0.90, 0.88, 0.50)], [S.PAINT, Color(0.80, 0.80, 0.82)]], [[S.METAL_DECK, Color(0.22, 0.22, 0.24)]]],
	"aquarium": [[[S.CONCRETE_FLOOR, Color(0.28, 0.40, 0.48)]], [[S.PAINT, Color(0.10, 0.28, 0.42)]], [[S.PAINT, Color(0.06, 0.14, 0.22)]]],
	"gifts": [[[S.VCT, Color(0.80, 0.78, 0.73)], [S.LAMINATE, Color(0.66, 0.52, 0.38)], [S.CARPET_TILES, Color(0.40, 0.40, 0.42)], [S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.57)]], [[S.PAINT, Color(0.92, 0.91, 0.88)], [S.PAINT, Color(0.84, 0.86, 0.86)]], [[S.CEILING_2X4, WHITE], [S.CEILING_2X2, WHITE]]],
}
const SAME := {"kids": "toys", "bears": "toys", "candy": "toys", "active": "shoes", "sports": "bigbox", "outdoors": "bigbox", "crafts": "bigbox", "electronics": "bigbox", "homegoods": "bigbox", "tools": "bigbox",
	"furniture": "department", "beds": "department", "nails": "salon", "massage": "salon", "gymgear": "gym", "halloween": "arcade", "suits": "men", "lingerie": "women", "bags": "jewelry", "hats": "teen", "music": "teen",
	"computers": "games", "phones": "games", "coffee": "restaurant", "vape": "teen", "cars": "department", "books": "men"}
## Stores without a pane of glass in front.
const OPEN := ["food", "shoes", "teen", "phones", "games", "toys", "candy", "arcade", "cinema", "gym", "nails", "massage", "coffee", "furniture", "beds", "cars", "halloween", "hats"]

var m: Dictionary
var k: Vector2i
var z0: float
var o: Vector2
var g: InteriorBuilder.Geo
var plan: Dictionary
var ring: PackedVector2Array
var rooms: Array = []             ## {"edges": [[from, to, into the room]], "open": per edge [opening], "f": finish, "z", "top"}
var rng := RandomNumberGenerator.new()
var kit := SpeedballMaker.new()   ## lamps and what else hangs from the ceilings
var logos := Quads.new()
var panes := Quads.new()
var homes: Array = []


## Loose quads for a shader of their own: signs and panes of glass.
class Quads:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func add(p: Array, nrm: Vector3, uvs: Array, more := Vector2.ZERO) -> void:
		var i0 := v.size()
		for q in 4:
			v.append(p[q])
			n.append(nrm)
			uv.append(uvs[q])
			uv2.append(more)
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])

	func mesh() -> ArrayMesh:
		if v.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


	## Sign number `no` (see Mall.sign_of) with its middle at c, w meters wide, read by somebody looking against `out`.
	func logo(no: int, c: Vector3, out: Vector3, w: float) -> void:
		var right := Vector3.UP.cross(out).normalized() * w * 0.5
		var up := Vector3.UP * w * 0.125
		var cell := no % 16
		var x := (cell % 2) * 0.5
		var y := floorf(cell * 0.5) * 0.125
		add([c - right - up, c + right - up, c + right + up, c - right + up], out,
			[Vector2(x, y + 0.125), Vector2(x + 0.5, y + 0.125), Vector2(x + 0.5, y), Vector2(x, y)], Vector2(floorf(no / 16.0), 0.0))


## Everything InteriorBuilder.build() gives back for a building.
static func build(b: Dictionary, t: Dictionary, plan_: Dictionary) -> Dictionary:
	var f := MallBuilder.new()
	f.m = b.mall
	f.k = Vector2i(t.i, t.j)
	f.plan = plan_
	f.ring = InteriorBuilder._ring(b)
	return f._all()


func _all() -> Dictionary:
	z0 = m.z
	o = Mall.shift(m, k)
	rng.seed = hash(m.key)
	g = InteriorBuilder.Geo.new(InteriorBuilder.Frame.new(ring))
	for n in m.rooms.size():
		rooms.append(_room(m.rooms[n]))
	for n in rooms.size():
		_draw(n)
	_escalators(m.esc, 0.0)
	for a: Dictionary in m.anchors:
		_escalators(a.esc, 0.0)
	_things()
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		InteriorBuilder._front_steps(g, d, z0)
	var res := g.result()
	res["floors"] = 1
	res["closed"] = 0
	res["homes"] = homes
	res["windows"] = []
	res["over"] = kit.main.mesh()
	res["logos"] = logos.mesh()
	res["panes"] = panes.mesh()
	if m.has("base"):
		res["cellar"] = _basement()
	return res


# ------------------------------------------------------------------ rooms

func _at(p: Array) -> Vector2:
	return Vector2(o.x + float(p[0]), o.y - float(p[1]))


func _dir(p: Array) -> Vector2:
	return Vector2(p[0], -float(p[1]))


func _points(a: Array) -> PackedVector2Array:
	return Mall.local(m, k, a)


static func _t(a: Array) -> Color:
	return S.tint(a[0], a[1])


## The edges of an outline: [from, to, away from the outline's middle or towards it].
static func edges_of(poly: PackedVector2Array, inward: bool) -> Array:
	var out := []
	var area := InteriorBuilder._signed_area(poly)
	for q in poly.size():
		var a := poly[q]
		var b := poly[(q + 1) % poly.size()]
		var e := (b - a).normalized()
		out.append([a, b, Vector2(-e.y, e.x) if (area > 0.0) == inward else Vector2(e.y, -e.x)])
	return out


func _room(r: Dictionary) -> Dictionary:
	var level: int = r.l
	var out := {"r": r, "z": z0 + level * Mall.STOREY, "poly": _points(r.r), "open": {}, "kind": "", "shut": ""}
	out["edges"] = edges_of(out.poly, true)
	for hole: Array in r.get("i", []):
		out.edges.append_array(edges_of(_points(hole), false))
	for q in r.o.size():
		var e: Array = r.o[q]
		if not out.open.has(int(e[0])):
			out.open[int(e[0])] = []
		out.open[int(e[0])].append(e)
	var dice := absi(hash([m.key, r.r[0]]))
	out["dice"] = dice
	match String(r.k):
		"hall":
			var h: Array = _hall_look()
			out["f"] = {"floor": _t(h[0]), "inlay": _t(h[1]), "wall": _t(h[2]), "low": WHITE, "low_h": 0.0, "ceiling": _t(h[3]), "skirt": RoomFinish.SKIRT_NONE, "post": _t(h[4])}
			out["top"] = out.z + (Mall.STOREY - SLAB if not r.top else float(m.high) - level * Mall.STOREY - 1.3)
		"anchor":
			out.kind = Mall.brands[int(r.b)][1]
			out["f"] = _store_look(out.kind, int(r.b), dice)
			out["top"] = out.z + (Mall.STOREY - SLAB if not r.top else clampf(float(m.anchors[int(r.a)].h) - level * Mall.STOREY - 0.6, 3.6, 5.8))
		"store":
			out.kind = Mall.brands[int(r.b)][1]
			out["f"] = _store_look(out.kind, int(r.b), dice)
			out["top"] = out.z + CEILING
		"vacant":
			out["f"] = _store_look("gifts", 0, dice)
			out["top"] = out.z + CEILING
			# Most empty stores are closed off; the others still have a bit of the last one in them.
			out.shut = ["", "hoarding", "shutter", "paper", "", "hoarding", "shutter"][dice % 7]
		_:
			out["f"] = {"floor": S.tint(S.CONCRETE_FLOOR if r.k == "service" else S.TILE_SQUARE, Color(0.62, 0.61, 0.58)), "wall": S.tint(S.CMU_PAINTED if r.k == "service" else S.TILE_SUBWAY, Color(0.86, 0.86, 0.82)),
				"low": WHITE, "low_h": 0.0, "ceiling": S.tint(S.CEILING_2X4, WHITE), "skirt": RoomFinish.SKIRT_NONE}
			out["top"] = out.z + 3.0
	return out


func _hall_look() -> Array:
	return HALLS[m.tier] if m.tier in ["u", "o"] else HALLS["m%d" % (absi(hash(m.key)) % 4)]


func _store_look(kind: String, brand: int, dice: int) -> Dictionary:
	var l: Array = STORES.get(kind, STORES.get(SAME.get(kind, "gifts")))
	# A chain looks the same in every mall.
	var d := absi(hash([brand, "look"])) if brand > 0 else dice
	var back := Color(Mall.brands[brand][3]) if brand > 0 else Color(0.8, 0.8, 0.78)
	if back.v > 0.9 and back.s < 0.1:
		back = Color(Mall.brands[brand][2])
	return {"floor": _t(l[0][d % l[0].size()]), "wall": _t(l[1][(d / 7) % l[1].size()]), "low": WHITE, "low_h": 0.0, "ceiling": _t(l[2][(d / 31) % l[2].size()]),
		"skirt": RoomFinish.SKIRT_NONE, "back": S.tint(S.PAINT, back.lerp(Color(0.8, 0.8, 0.8), 0.18))}


func _draw(n: int) -> void:
	var r: Dictionary = rooms[n]
	if r.shut != "":
		return              # nobody gets in
	var d: Dictionary = r.r
	var f: Dictionary = r.f
	var upper: bool = int(d.l) > 0
	for part: PackedVector2Array in ((d.floor as Array).map(_points) if d.has("floor") else [r.poly]):
		g.flat(part, r.z, true, f.floor, true)
	for part: Array in d.get("inlay", []):
		g.flat(_points(part), r.z, true, f.inlay, true)
	for part: PackedVector2Array in ((d.ceil as Array).map(_points) if d.has("ceil") else [r.poly]):
		g.flat(part, r.top, false, f.ceiling, false)
		_lamps(r, part)
	for q in r.edges.size():
		_wall(n, q)
	for well: Array in d.get("wells", []):
		_well(r, _points(well), upper)
	if d.has("pit"):
		_pit(r, _points(d.pit))
	match String(d.k):
		"hall":
			if d.top:
				_skylights(r)
		"anchor":
			_anchor_homes(n)
		_:
			_store_home(n)


## A wall with its openings, and what is in them.
func _wall(n: int, q: int) -> void:
	var r: Dictionary = rooms[n]
	var a: Vector2 = r.edges[q][0]
	var b: Vector2 = r.edges[q][1]
	var into: Vector2 = r.edges[q][2]
	var e := (b - a).normalized()
	var long := a.distance_to(b)
	if long < 0.03:
		return
	var nrm := Vector3(into.x, 0, into.y)
	var f: Dictionary = r.f
	if f.has("back") and r.r.has("d") and into.dot(_dir(r.r.d)) < -0.7:
		f = f.duplicate()
		f.wall = f.back
	var x := 0.0
	var list: Array = r.open.get(q, []).duplicate()
	list.sort_custom(func(p, s): return p[1] < s[1])
	for w: Array in list:
		var x0 := maxf(w[1], x)
		var x1 := maxf(w[2], x0)
		var high := minf(r.z + float(w[4]), r.top)
		if x0 > x:
			g.partition(a + e * x, a + e * x0, x, r.z, r.top, r.z, nrm, f, true)
		if r.top > high + 0.01:
			g.partition(a + e * x0, a + e * x1, x0, high, r.top, r.z, nrm, f, true)
		_opening(n, w, a + e * x0, a + e * x1, into, high)
		x = x1
	if x < long:
		g.partition(a + e * x, b, x, r.z, r.top, r.z, nrm, f, true)


## a, b: the ends of an opening in the wall of room n, `into` the room.
func _opening(n: int, w: Array, a: Vector2, b: Vector2, into: Vector2, high: float) -> void:
	var r: Dictionary = rooms[n]
	var e := (b - a).normalized()
	if w[5] == "out":
		_entrance(r, int(w[6]), a, b, into, high)
		return
	var other: int = w[6]
	if r.r.k != "hall" or other < 0:
		return
	# Drawn from the concourse's side, for both.
	var s: Dictionary = rooms[other]
	var c := a
	var d := b
	var best := INF
	for v: Array in s.r.o:
		if int(v[6]) != n:
			continue
		var ed: Array = s.edges[int(v[0])]
		var dir: Vector2 = ((ed[1] as Vector2) - ed[0]).normalized()
		var p0: Vector2 = ed[0] + dir * float(v[1])
		var p1: Vector2 = ed[0] + dir * float(v[2])
		if (p0 - a).length() > (p1 - a).length():
			var swap := p0
			p0 = p1
			p1 = swap
		var off := p0.distance_to(a) + p1.distance_to(b)
		if off < best:
			best = off
			c = p0
			d = p1
	var kind: String = s.r.k
	var z: float = r.z
	var wide := a.distance_to(b)
	var post: Color = r.f.post
	if s.shut != "":
		_closed(s, a, b, into, z, high)
	else:
		_jambs(a, b, c, d, z, high, post, s.f.floor)
	match kind:
		"store", "vacant", "anchor":
			# Pillars beside it, and the sign over it.
			var proud := 0.13
			for side: Array in [[a, -e], [b, e]]:
				var p: Vector2 = side[0]
				var q: Vector2 = p + side[1] * 0.26
				g.block(PackedVector2Array([p, q, q + into * proud, p + into * proud]), z, z + SIGN[1], post)
			var y0: float = z + (SIGN[0] if kind != "anchor" else float(w[4]) + 0.02)
			var y1: float = minf(y0 + SIGN[1] - SIGN[0], r.top - 0.03)
			var back: Color = S.tint(S.F_PAINTED, Color(0.70, 0.69, 0.66))
			if kind != "vacant":
				back = S.tint(S.F_PAINTED, Color(Mall.brands[int(s.r.b)][3]))
			if y1 - y0 > 0.5:
				_board(a - e * 0.02, b + e * 0.02, into, y0, y1, proud + 0.05, back)
				if kind != "vacant":
					var size := minf((y1 - y0) * 4.0 * (0.94 if kind != "anchor" else 1.0), wide - 0.1)
					var mid := (a + b) * 0.5 + into * (proud + 0.062)
					logos.logo(int(s.r.b), Vector3(mid.x, (y0 + y1) * 0.5, mid.y), Vector3(into.x, 0, into.y), size)
			if kind == "store" and s.shut == "" and not s.r.has("food") and not s.kind in OPEN and wide > 4.0:
				_glass_front(a, b, (c - a) * 0.5, z, high, s.dice)
		"service", "restroom":
			var mid := (a + b) * 0.5 + into * 0.05
			_board(mid - e * 0.7 - into * 0.05, mid + e * 0.7 - into * 0.05, into, z + 2.32, z + 2.67, 0.03, DARK_STEEL)
			logos.logo(Mall.sign_of("EMPLOYEES ONLY" if kind == "service" else "RESTROOMS"), Vector3(mid.x, z + 2.495, mid.y), Vector3(into.x, 0, into.y), 1.36)


## The sides, top and sill of a passage between two walls: a, b on one side, c, d on the other.
func _jambs(a: Vector2, b: Vector2, c: Vector2, d: Vector2, z: float, high: float, col: Color, sill: Color) -> void:
	var e := (b - a).normalized()
	for s: Array in [[a, c, e], [b, d, -e]]:
		var p: Vector2 = s[0]
		var q: Vector2 = s[1]
		var nrm: Vector2 = (q - p).orthogonal().normalized()
		nrm = nrm if nrm.dot(s[2]) > 0.0 else -nrm
		g.quad(Vector3(p.x, z, p.y), Vector3(q.x, z, q.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), Vector3(nrm.x, 0, nrm.y), col, true,
			InteriorBuilder.Geo._uvs(0.0, p.distance_to(q), 0.0, high - z))
	var strip := PackedVector2Array([a, b, d, c])
	g.flat(strip, z, true, sill, true)
	g.flat(strip, high, false, col, false)


## A board in front of a wall, `proud` meters thick.
func _board(a: Vector2, b: Vector2, into: Vector2, y0: float, y1: float, proud: float, col: Color) -> void:
	var c := a + into * proud
	var d := b + into * proud
	var e := (b - a).normalized()
	var w := a.distance_to(b)
	var uv := InteriorBuilder.Geo._uvs(0.0, w, y0, y1)
	g.quad(Vector3(c.x, y0, c.y), Vector3(d.x, y0, d.y), Vector3(d.x, y1, d.y), Vector3(c.x, y1, c.y), Vector3(into.x, 0, into.y), col, false, uv)
	g.quad(Vector3(a.x, y0, a.y), Vector3(c.x, y0, c.y), Vector3(c.x, y1, c.y), Vector3(a.x, y1, a.y), Vector3(-e.x, 0, -e.y), col, false, uv)
	g.quad(Vector3(b.x, y0, b.y), Vector3(d.x, y0, d.y), Vector3(d.x, y1, d.y), Vector3(b.x, y1, b.y), Vector3(e.x, 0, e.y), col, false, uv)
	g.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(d.x, y0, d.y), Vector3(c.x, y0, c.y), Vector3.DOWN, col, false, uv)
	g.quad(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(d.x, y1, d.y), Vector3(c.x, y1, c.y), Vector3.UP, col, false, uv)


## Panes on both sides of an open doorway. deep: from the wall's face to the middle of the wall.
func _glass_front(a: Vector2, b: Vector2, deep: Vector2, z: float, high: float, dice: int) -> void:
	var e := (b - a).normalized()
	var wide := a.distance_to(b)
	var gap := clampf(wide * 0.34, 1.9, 3.2)
	var mid := wide * ([0.5, 0.5, 0.5, 0.3, 0.7][dice % 5] as float)
	mid = clampf(mid, gap * 0.5 + 0.05, wide - gap * 0.5 - 0.05)
	var col := STEEL if dice % 3 else DARK_STEEL
	for s: Array in [[0.0, mid - gap * 0.5], [mid + gap * 0.5, wide]]:
		if s[1] - s[0] < 0.35:
			continue
		var p: Vector2 = a + deep + e * float(s[0])
		var q: Vector2 = a + deep + e * float(s[1])
		_pane(p, q, z + 0.10, high, true)
		g.block(_around(p, q, 0.05), z, z + 0.10, col)
		var n := maxi(1, roundi((s[1] - s[0]) / 1.5))
		for i in n + 1:
			var c := p.lerp(q, float(i) / n)
			Cellar.bar(g, Vector3(c.x, z + 0.1, c.y), Vector3(c.x, high, c.y), 0.045, 0.06, col)


## The four corners of a strip `half` to both sides of a line.
static func _around(p: Vector2, q: Vector2, half: float) -> PackedVector2Array:
	var s := (q - p).normalized().orthogonal() * half
	return PackedVector2Array([p - s, q - s, q + s, p + s])


func _pane(p: Vector2, q: Vector2, y0: float, y1: float, solid: bool) -> void:
	var nrm := (q - p).normalized().orthogonal()
	var c := [Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y)]
	var w := p.distance_to(q)
	panes.add(c, Vector3(nrm.x, 0, nrm.y), [Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)])
	if solid:
		g.col.append_array([c[0], c[1], c[2], c[0], c[2], c[3]])


## An empty store: a painted wall, a roller shutter or papered windows.
func _closed(s: Dictionary, a: Vector2, b: Vector2, into: Vector2, z: float, high: float) -> void:
	var col := {"hoarding": S.tint(S.PAINT, [Color(0.90, 0.90, 0.88), Color(0.30, 0.42, 0.50), Color(0.78, 0.72, 0.62)][s.dice % 3]), "shutter": S.tint(S.CORRUGATED, Color(0.62, 0.63, 0.63)),
		"paper": S.tint(S.F_CARDBOARD, Color(0.72, 0.58, 0.42))}
	var back := into * (0.0 if s.shut == "hoarding" else -0.07)
	var p := a + back
	var q := b + back
	var w := a.distance_to(b)
	var nrm := Vector3(into.x, 0, into.y)
	# (The shutter's ribs lie across.)
	var uv := InteriorBuilder.Geo._uvs(0.0, w, 0.0, high - z) if s.shut != "shutter" else PackedVector2Array([Vector2(0, 0), Vector2(0, w), Vector2(high - z, w), Vector2(high - z, 0)])
	g.quad(Vector3(p.x, z, p.y), Vector3(q.x, z, q.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), nrm, col[s.shut], true, uv)
	if s.shut != "hoarding":
		_jambs(a, b, p, q, z, high, rooms[0].f.post, rooms[0].f.floor)
	else:
		var mid := (a + b) * 0.5 + into * 0.012
		logos.logo(Mall.sign_of(["COMING SOON", "STORE CLOSING", "SPACE FOR LEASE", "PARDON OUR DUST"][(s.dice / 7) % 4]), Vector3(mid.x, z + 1.75, mid.y), nrm, minf(w * 0.7, 4.0))
	if s.shut == "paper":
		var e := (b - a).normalized()
		for i in maxi(2, roundi(w / 1.5) + 1):
			var c := p + e * w * i / float(maxi(1, roundi(w / 1.5))) + into * 0.03
			Cellar.bar(g, Vector3(c.x, z, c.y), Vector3(c.x, high, c.y), 0.05, 0.05, STEEL)


## The way out: the inner face of the glass wall q, and the short way through the wall.
func _entrance(r: Dictionary, q: int, a: Vector2, b: Vector2, into: Vector2, high: float) -> void:
	var look: Dictionary = plan.facade
	var w: Dictionary = look.walls[q]
	var p0 := ring[q]
	var p1 := ring[(q + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var z: float = r.z
	for pc: Array in Facade.pieces(w, InteriorBuilder.door_gaps(InteriorBuilder.all_doors(plan), q), z, look.floor, look.storey, high):
		g.outer_wall(look, w, p0 + e * float(pc[0]), p0 + e * float(pc[1]), pc, z, Vector3(into.x, 0, into.y), r.f)
	if a.distance_to(p0) > a.distance_to(p1):
		var swap := p0
		p0 = p1
		p1 = swap
	_jambs(a, b, p0, p1, z, high, r.f.get("post", r.f.wall), r.f.floor)
	if r.r.k == "hall":
		var mid := (a + b) * 0.5 + into * 0.06
		var wide := minf(a.distance_to(b) - 0.2, 3.0)
		if r.top - high > 0.72 and wide > 1.5:
			logos.logo(Mall.sign_of("THANK YOU"), Vector3(mid.x, high + 0.38, mid.y), Vector3(into.x, 0, into.y), minf(wide, (r.top - high - 0.1) * 4.0))


# ------------------------------------------------------------------ ceilings

## Lights set in a ceiling.
func _lamps(r: Dictionary, part: PackedVector2Array) -> void:
	var hall: bool = r.r.k == "hall"
	var ex := Vector2.RIGHT
	if r.r.has("d"):
		ex = _dir(r.r.d)
	elif r.edges.size() > 0:
		var best := 0.0
		for e: Array in r.edges:
			if (e[0] as Vector2).distance_to(e[1]) > best:
				best = (e[0] as Vector2).distance_to(e[1])
				ex = ((e[1] as Vector2) - e[0]).normalized()
	var ey := ex.orthogonal()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in part:
		var f := Vector2(p.dot(ex), p.dot(ey))
		lo = lo.min(f)
		up = up.max(f)
	var step := Vector2(4.2, 4.2) if hall else (Vector2(3.6, 3.2) if r.r.k != "anchor" else Vector2(5.0, 4.0))
	var h := Vector2(0.20, 0.20) if hall else Vector2(0.60, 0.15 if r.kind in ["teen", "shoes", "games"] else 0.30)
	var glow := Color(1.0, 0.97, 0.90, K.AM_LAMP / 255.0) if not r.kind in ["arcade", "cinema", "aquarium"] else Color(0.52, 0.48, 0.62, K.AM_LAMP / 255.0)
	for iy in range(floori(lo.y / step.y), ceili(up.y / step.y) + 1):
		for ix in range(floori(lo.x / step.x), ceili(up.x / step.x) + 1):
			var c := Vector2(ix + 0.5, iy + 0.5) * step
			var pts := []
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var f := c + s * h
				var p := ex * f.x + ey * f.y
				if not Geometry2D.is_point_in_polygon(p, part) or not Geometry2D.is_point_in_polygon(p + (ex * s.x + ey * s.y) * 0.25, part):
					break
				pts.append(Vector3(p.x, r.top - 0.012, p.y))
			if pts.size() == 4:
				kit.quad(pts[0], pts[1], pts[2], pts[3], Vector3.DOWN, glow, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)


## Glass in the roof over a concourse: a shaft with daylight at its end.
func _skylights(r: Dictionary) -> void:
	var y: float = z0 + float(m.high) - 0.16
	var day := Color(0.72, 0.85, 0.97, K.AM_LAMP / 255.0)
	var frame := Color(0.62, 0.64, 0.66, K.ENAMEL / 255.0)
	for sky: Array in m.sky:
		var poly := _points(sky)
		for e: Array in edges_of(poly, true):
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			g.quad(Vector3(a.x, r.top, a.y), Vector3(b.x, r.top, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y), Vector3(e[2].x, 0, e[2].y), r.f.ceiling, false,
				InteriorBuilder.Geo._uvs(0.0, a.distance_to(b), 0.0, y - float(r.top)))
		var tri := Geometry2D.triangulate_polygon(poly)
		for q in range(0, tri.size(), 3):
			var p: Array = range(3).map(func(i): return Vector3(poly[tri[q + i]].x, y, poly[tri[q + i]].y))
			kit.quad(p[0], p[1], p[2], p[2], Vector3.DOWN, day, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ONE)
		if poly.size() != 4:
			# Bars to the middle, and rings round it.
			var c := Vector2.ZERO
			for v in poly:
				c += v / poly.size()
			for i in poly.size():
				var v := poly[i]
				var w := poly[(i + 1) % poly.size()]
				var mid := (v + w) * 0.5
				kit.rod(Vector3(v.x, y - 0.06, v.y), Vector3(c.x, y - 0.06, c.y), 0.06, frame, 4)
				if v.distance_to(w) > 5.0:
					kit.rod(Vector3(mid.x, y - 0.05, mid.y), Vector3(c.x, y - 0.05, c.y), 0.035, frame, 4)
				for f: float in [0.33, 0.66]:
					kit.rod(Vector3(lerpf(c.x, v.x, f), y - 0.05, lerpf(c.y, v.y, f)), Vector3(lerpf(c.x, w.x, f), y - 0.05, lerpf(c.y, w.y, f)), 0.04, frame, 4)
			continue
		# Glazing bars.
		var long := 0 if poly[0].distance_to(poly[1]) > poly[1].distance_to(poly[2]) else 1
		var a0 := poly[long]
		var a1 := poly[long + 1]
		var b0 := poly[(long + 3) % 4]
		var b1 := poly[(long + 2) % 4]
		var n := maxi(1, roundi(a0.distance_to(a1) / 1.6))
		for i in range(1, n):
			var p := a0.lerp(a1, float(i) / n)
			var q := b0.lerp(b1, float(i) / n)
			kit.rod(Vector3(p.x, y - 0.05, p.y), Vector3(q.x, y - 0.05, q.y), 0.035, frame, 4)
		var p := (a0 + b0) * 0.5
		var q := (a1 + b1) * 0.5
		kit.rod(Vector3(p.x, y - 0.06, p.y), Vector3(q.x, y - 0.06, q.y), 0.05, frame, 4)


# ------------------------------------------------------------------ between the floors

func _all_escalators() -> Array:
	var out: Array = (m.esc as Array).duplicate()
	for a: Dictionary in m.anchors:
		out.append_array(a.esc)
	return out


## The edge of an opening in the floor of room r, with a railing, open where an escalator arrives.
func _well(r: Dictionary, poly: PackedVector2Array, railing: bool) -> void:
	var ends := []
	for e: Dictionary in _all_escalators():
		if int(e.l) + 1 == int(r.r.l):
			ends.append([_at(e.p) + _dir(e.d) * RUN, _dir(e.d), float(e.w)])
	var trim := S.tint(S.F_PAINTED, Color(0.90, 0.89, 0.86)) if m.tier != "u" else S.tint(S.TRAVERTINE, Color(0.86, 0.82, 0.74))
	for ed: Array in edges_of(poly, true):
		var a: Vector2 = ed[0]
		var b: Vector2 = ed[1]
		var long := a.distance_to(b)
		if long < 0.05:
			continue
		var e := (b - a) / long
		g.quad(Vector3(a.x, r.z - SLAB, a.y), Vector3(b.x, r.z - SLAB, b.y), Vector3(b.x, r.z, b.y), Vector3(a.x, r.z, a.y), Vector3(ed[2].x, 0, ed[2].y), trim, true,
			InteriorBuilder.Geo._uvs(0.0, long, 0.0, SLAB))
		var stretches := [[0.0, long]]
		for end: Array in ends:
			var at := ((end[0] as Vector2) - a).dot(e)
			if absf(((end[0] as Vector2) - a).cross(e)) < 0.6 and absf(e.dot(end[1])) < 0.2 and at > -1.0 and at < long + 1.0:
				stretches = InteriorBuilder._cut(stretches, at - end[2] * 0.5, at + end[2] * 0.5)
		if railing:
			for s: Array in stretches:
				_railing(a + e * float(s[0]) - ed[2] * 0.06, a + e * float(s[1]) - ed[2] * 0.06, r.z)


## Glass with a rail on it.
func _railing(a: Vector2, b: Vector2, z: float) -> void:
	var long := a.distance_to(b)
	if long < 0.12:
		return
	_pane(a, b, z + 0.06, z + RAIL - 0.04, false)
	Cellar.bar(g, Vector3(a.x, z + RAIL, a.y), Vector3(b.x, z + RAIL, b.y), 0.07, 0.05, S.tint(S.F_WOOD, Color(0.50, 0.34, 0.22)) if m.tier == "u" else STEEL)
	Cellar.bar(g, Vector3(a.x, z + 0.03, a.y), Vector3(b.x, z + 0.03, b.y), 0.05, 0.06, STEEL)
	var n := maxi(1, roundi(long / 1.8))
	for i in n + 1:
		var c := a.lerp(b, float(i) / n)
		Cellar.bar(g, Vector3(c.x, z, c.y), Vector3(c.x, z + RAIL, c.y), 0.035, 0.035, STEEL)
	g.col.append_array([Vector3(a.x, z, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + RAIL + 0.1, b.y), Vector3(a.x, z, a.y), Vector3(b.x, z + RAIL + 0.1, b.y), Vector3(a.x, z + RAIL + 0.1, a.y)])


## Escalators, standing still: two lanes with steps between glass sides.
func _escalators(list: Array, _more: float) -> void:
	for e: Dictionary in list:
		var p := _at(e.p)
		var d := _dir(e.d)
		var s := d.orthogonal()
		var z: float = z0 + int(e.l) * Mall.STOREY
		var up := Mall.STOREY
		var half: float = float(e.w) * 0.5
		var steps := 26
		var run := RUN / steps
		var rise := up / steps
		var lane := half - 0.32
		for side: float in [-1.0, 1.0]:
			var c0 := p + s * side * (half * 0.5)
			var w := lane * 0.5
			for n in steps:
				var a := c0 + d * (run * n)
				var b := a + d * run
				var y0 := z + rise * n
				var y1 := y0 + rise
				g.quad(Vector3(a.x - s.x * w, y0, a.y - s.y * w), Vector3(a.x + s.x * w, y0, a.y + s.y * w), Vector3(a.x + s.x * w, y1, a.y + s.y * w), Vector3(a.x - s.x * w, y1, a.y - s.y * w),
					Vector3(-d.x, 0, -d.y), DARK_STEEL, false, InteriorBuilder.Geo._uvs(0.0, w * 2.0, 0.0, rise))
				g.quad(Vector3(a.x - s.x * w, y1, a.y - s.y * w), Vector3(a.x + s.x * w, y1, a.y + s.y * w), Vector3(b.x + s.x * w, y1, b.y + s.y * w), Vector3(b.x - s.x * w, y1, b.y - s.y * w),
					Vector3.UP, STEEL, false, InteriorBuilder.Geo._uvs(0.0, w * 2.0, 0.0, run))
		# What you walk on, its underside and its three sides.
		var q := p + d * RUN
		var corner := func(at: Vector2, side: float, y: float) -> Vector3: return Vector3(at.x + s.x * side, y, at.y + s.y * side)
		var slope := [corner.call(p, -half, z), corner.call(p, half, z), corner.call(q, half, z + up), corner.call(q, -half, z + up)]
		g.col.append_array([slope[0], slope[1], slope[2], slope[0], slope[2], slope[3]])
		var thick := 0.95
		var p2 := p + d * (thick * RUN / up)
		g.quad(corner.call(p2, -half, z), corner.call(p2, half, z), corner.call(q, half, z + up - thick), corner.call(q, -half, z + up - thick), Vector3(d.x * up, -RUN, d.y * up).normalized(),
			S.tint(S.F_PAINTED, Color(0.84, 0.84, 0.82)), true, InteriorBuilder.Geo._uvs(0.0, half * 2.0, 0.0, RUN))
		for side: float in [-half, 0.0, half]:
			for face: float in [-1.0, 1.0]:
				var w := side + face * (0.16 if side == 0.0 else 0.02)
				if side == 0.0 or signf(side) == face:
					var out := Vector3(s.x * face, 0, s.y * face)
					g.quad(corner.call(p, w, z), corner.call(p2, w, z), corner.call(q, w, z + up - thick), corner.call(q, w, z + up + 0.12), out, STEEL, side != 0.0, InteriorBuilder.Geo._uvs(0.0, RUN, 0.0, 1.0))
					g.quad(corner.call(p, w, z), corner.call(q, w, z + up + 0.12), corner.call(q, w, z + up + 0.12), corner.call(p, w, z + 0.12), out, STEEL, false, InteriorBuilder.Geo._uvs(0.0, RUN, 0.0, 0.2))
			var a3: Vector3 = corner.call(p - d * 0.7, side, z + 0.95)
			var b3: Vector3 = corner.call(p, side, z + 0.95)
			var c3: Vector3 = corner.call(q, side, z + up + 0.95)
			var d3: Vector3 = corner.call(q + d * 0.7, side, z + up + 0.95)
			for line: Array in [[a3, b3], [b3, c3], [c3, d3]]:
				Cellar.bar(g, line[0], line[1], 0.09 if side != 0.0 else 0.34, 0.05, Color(0.10, 0.10, 0.10, S.F_PLASTIC / 255.0))
				var low := Vector3(0, 0.85, 0)
				panes.add([line[0] - low, line[1] - low, line[1], line[0]], Vector3(s.x, 0, s.y), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
				g.col.append_array([line[0] - low, line[1] - low, line[1], line[0] - low, line[1], line[0]])


## The hole for the stairs down to the basement, with a railing on three sides.
func _pit(r: Dictionary, poly: PackedVector2Array) -> void:
	var way := Vector2.ZERO
	var top := Vector2.ZERO
	for st: Dictionary in m.base.stairs:
		if (_at(st.p) - poly[0]).length() < 9.0:
			way = _dir(st.d)
			top = _at(st.p)
	for e: Array in edges_of(poly, true):
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		g.quad(Vector3(a.x, r.z - 0.35, a.y), Vector3(b.x, r.z - 0.35, b.y), Vector3(b.x, r.z, b.y), Vector3(a.x, r.z, a.y), Vector3(e[2].x, 0, e[2].y), r.f.floor, false,
			InteriorBuilder.Geo._uvs(0.0, a.distance_to(b), 0.0, 0.35))
		if (e[2] as Vector2).dot(way) > 0.7 and absf(((a + b) * 0.5 - top).dot(way)) < 0.5:
			continue            # this is where one goes down
		_bars(a - e[2] * 0.05, b - e[2] * 0.05, r.z)


func _bars(a: Vector2, b: Vector2, z: float) -> void:
	var yellow := S.tint(S.F_METAL, Color(0.76, 0.62, 0.16))
	for y: float in [0.5, RAIL]:
		Cellar.bar(g, Vector3(a.x, z + y, a.y), Vector3(b.x, z + y, b.y), 0.05, 0.05, yellow)
	for i in maxi(2, roundi(a.distance_to(b) / 1.6) + 1):
		var c := a.lerp(b, float(i) / maxi(1, roundi(a.distance_to(b) / 1.6)))
		Cellar.bar(g, Vector3(c.x, z, c.y), Vector3(c.x, z + RAIL, c.y), 0.05, 0.05, yellow)
	g.col.append_array([Vector3(a.x, z, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + 1.15, b.y), Vector3(a.x, z, a.y), Vector3(b.x, z + 1.15, b.y), Vector3(a.x, z + 1.15, a.y)])


# ------------------------------------------------------------------ what MallFurnish gets

## x along the front as you stand inside looking out... to the right as you walk in it runs the other way; y inward.
static func frame_at(at: Vector2, inward: Vector2) -> InteriorBuilder.Frame:
	return InteriorBuilder.Frame.new(PackedVector2Array([at, at + Vector2(inward.y, -inward.x)]))


## An entry of "homes": a piece of floor to be furnished. poly is in the frame.
func _home(fr: InteriorBuilder.Frame, poly: PackedVector2Array, level: int, z: float, use: String, more: Dictionary) -> Dictionary:
	var s := RoomSurvey.new()
	s.id = 1000 + homes.size()
	s.role = "am_block"
	s.frame = fr
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	s.box = box
	var e := {"room": s, "k": level, "z": z, "c": fr.to_uv(box.get_center()), "half": box.size * 0.5, "ex": fr.ex, "of": "mall", "use": use, "home": hash(m.key), "seed": hash([m.key, use, homes.size()]),
		"poly": poly, "tier": m.tier}
	e.merge(more, true)
	homes.append(e)
	return e


func _store_home(n: int) -> void:
	var r: Dictionary = rooms[n]
	var fr := frame_at(_at(r.r.m), _dir(r.r.d))
	var poly := PackedVector2Array()
	for p: Vector2 in r.poly:
		poly.append(fr.to_f(p))
	var use: String = {"store": "ml_store", "vacant": "ml_vacant", "service": "ml_service", "restroom": "ml_restroom"}[r.r.k]
	var e := _home(fr, poly, int(r.r.l), r.z, use, {"kind": r.kind, "wide": r.r.w, "high": float(r.top) - float(r.z)})
	if r.r.has("b"):
		e["brand"] = int(r.r.b)
		e["place"] = Mall.brands[int(r.r.b)][0]
		e["seed"] = hash([m.key, r.r.b, r.r.m])
	if r.r.has("food"):
		e.kind = "food"
	if r.r.has("pit"):
		var keep := Rect2(fr.to_f(_points(r.r.pit)[0]), Vector2.ZERO)
		for p in _points(r.r.pit):
			keep = keep.expand(fr.to_f(p))
		e["keep"] = [keep.grow(0.5), Rect2(-1.0, 0.0, 2.0, keep.position.y + 0.5)]


## A department store is furnished in squares with wide aisles between them.
func _anchor_homes(n: int) -> void:
	var r: Dictionary = rooms[n]
	var best := 0.0
	var way := Vector2.RIGHT
	var at: Vector2 = r.poly[0]
	for q: int in r.open:
		for w: Array in r.open[q]:
			var a: Vector2 = r.edges[q][0]
			var e := ((r.edges[q][1] as Vector2) - a).normalized()
			var wide := float(w[2]) - float(w[1]) + (20.0 if w[5] == "anchor" else 0.0)
			if wide > best:
				best = wide
				way = r.edges[q][2]
				at = a + e * (float(w[1]) + float(w[2])) * 0.5
	if best == 0.0:                       # an upper floor: along its longest wall
		for e: Array in r.edges:
			if (e[0] as Vector2).distance_to(e[1]) > best:
				best = (e[0] as Vector2).distance_to(e[1])
				way = e[2]
				at = ((e[0] as Vector2) + e[1]) * 0.5
	var fr := frame_at(at, way)
	var poly := PackedVector2Array()
	for p: Vector2 in r.poly:
		poly.append(fr.to_f(p))
	var keep := []
	for q: int in r.open:
		for w: Array in r.open[q]:
			var a: Vector2 = r.edges[q][0]
			var e := ((r.edges[q][1] as Vector2) - a).normalized()
			var c := fr.to_f(a + e * float(w[1])) 
			var box := Rect2(c, Vector2.ZERO).expand(fr.to_f(a + e * float(w[2]))).expand(fr.to_f(a + e * float(w[1]) + r.edges[q][2] * 2.6)).expand(fr.to_f(a + e * float(w[2]) + r.edges[q][2] * 2.6))
			keep.append(box)
	for well: Array in r.r.get("wells", []):
		keep.append(_box_in(fr, _points(well)).grow(1.4))
	for e: Dictionary in m.anchors[int(r.r.a)].esc:
		if int(e.l) == int(r.r.l):
			var p := _at(e.p)
			var d := _dir(e.d)
			var s := d.orthogonal() * (float(e.w) * 0.5 + 0.3)
			keep.append(_box_in(fr, PackedVector2Array([p - d * 2.6 - s, p - d * 2.6 + s, p + d * RUN + s, p + d * RUN - s])))
	MallFurnish.lay_out(self, r, fr, poly, keep)


static func _box_in(fr: InteriorBuilder.Frame, pts: PackedVector2Array) -> Rect2:
	var box := Rect2(fr.to_f(pts[0]), Vector2.ZERO)
	for p in pts:
		box = box.expand(fr.to_f(p))
	return box


## What stands in the concourses, in blocks.
func _things() -> void:
	var cells := {}
	for t: Array in m.things:
		var p := _at([t[1], t[2]])
		var c := Vector3i(floori(p.x / BLOCK), floori(p.y / BLOCK), int(t[4]))
		if not cells.has(c):
			cells[c] = []
		cells[c].append([t[0], p, deg_to_rad(float(t[3])), t[5] if t.size() > 5 else 0])
		_names_on(t[0], Vector3(p.x, z0 + float(t[4]) * Mall.STOREY, p.y), deg_to_rad(float(t[3])), int(t[5]) if t.size() > 5 else 0)
	if m.get("food") is Array and (m.things as Array).any(func(t): return t[0] == "table"):
		_food_court()
	var fr := InteriorBuilder.Frame.new(PackedVector2Array([Vector2.ZERO, Vector2.RIGHT]))
	var keys := cells.keys()
	keys.sort()
	for c: Vector3i in keys:
		var pts := PackedVector2Array()
		for t: Array in cells[c]:
			pts.append_array([t[1] - Vector2(1, 1), t[1] + Vector2(1, 1)])
		_home(fr, pts, c.z, z0 + c.z * Mall.STOREY, "ml_hall", {"things": cells[c], "place": m.name})


## The names on what stands in the concourses. MallFurnish makes the things themselves.
func _names_on(what: String, p: Vector3, turn: float, more: int) -> void:
	var front := Vector3(sin(turn), 0, cos(turn))
	match what:
		"kiosk":
			for s: float in [-1.0, 1.0]:
				logos.logo(more, p + Vector3.UP * 2.375 + front * s * 1.112, front * s, 1.56)
		"directory":
			for s: float in [-1.0, 1.0]:
				logos.logo(Mall.sign_of("MALL DIRECTORY"), p + Vector3.UP * 1.91 + front * s * 0.158, front * s, 0.96)
		"santa":
			logos.logo(Mall.sign_of("SANTA"), p + Vector3.UP * 2.52 - front * 1.72, front, 1.40)
		"poster":
			_poster(p, -front, more)


## A lit case on the wall with an advertisement of one of the stores.
func _poster(p: Vector3, out: Vector3, dice: int) -> void:
	var stores_ := (m.rooms as Array).filter(func(r): return r.k in ["store", "anchor"])
	if stores_.is_empty():
		return
	var brand: int = stores_[dice % stores_.size()].b
	var b: Array = Mall.brands[brand]
	var paper := Color(b[3]).lerp(Color(0.5, 0.5, 0.5), 0.12)
	var ink := Color(b[2])
	paper.a = K.AM_LAMP / 255.0
	ink.a = paper.a
	kit.at = Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), p - out * 0.18)
	kit.box(-0.62, 0.62, 0.55, 2.35, 0.0, 0.09, Color(0.16, 0.16, 0.17, K.STEEL / 255.0), FurnitureKit.ALL & ~FurnitureKit.BACK)
	kit.front(-0.56, 0.56, 0.61, 2.29, 0.092, paper)
	# Something abstract that somebody was paid for.
	match dice % 4:
		0:
			for q in 5:
				kit.front(-0.44 + q * 0.18, -0.32 + q * 0.18, 0.95, 1.20 + 0.45 * absf(sin(q * 1.7 + dice)), 0.094, ink)
		1:
			for q in 3:
				kit.quad(Vector3(-0.40 + q * 0.27, 0.98, 0.094), Vector3(-0.14 + q * 0.27, 0.98, 0.094), Vector3(-0.27 + q * 0.27, 1.50 + q * 0.07, 0.094), Vector3(-0.27 + q * 0.27, 1.50 + q * 0.07, 0.094), Vector3.BACK, ink, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ONE)
		2:
			for q in 4:
				kit.front(-0.42, 0.42 - q * 0.16, 1.02 + q * 0.17, 1.12 + q * 0.17, 0.094, ink)
		_:
			kit.front(-0.42, 0.42, 0.98, 1.72, 0.094, ink)
			kit.front(-0.34, 0.34, 1.06, 1.64, 0.096, paper)
	kit.at = Transform3D.IDENTITY
	var c := p - out * 0.082
	logos.logo(brand, c + Vector3.UP * 2.06, out, 1.08)
	logos.logo(Mall.sign_of(["SALE", "NOW HIRING", "NO REFUNDS", "SALE"][(dice / 4) % 4]), c + Vector3.UP * 0.76, out, 0.84)


## A lantern with four sides over the tables.
func _food_court() -> void:
	var p := _at(m.food)
	var level: int = m.food[2]
	var top := z0 + (level + 1) * Mall.STOREY - SLAB
	for n in rooms.size():
		if rooms[n].r.k == "hall" and int(rooms[n].r.l) == level:
			top = rooms[n].top
	for sky: Array in m.sky:
		if Mall.away(p, _points(sky)) < 1.8:
			top = z0 + float(m.high) - 0.2
	var y := z0 + level * Mall.STOREY + 3.55
	kit.at = Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y))
	kit.box(-1.4, 1.4, y - 0.40, y + 0.40, -1.4, 1.4, Color(0.20, 0.20, 0.21, K.STEEL / 255.0))
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.3, 1.3]:
			kit.rod(Vector3(x, y + 0.4, z), Vector3(x * 0.2, top, z * 0.2), 0.012, Color(0.6, 0.6, 0.6, K.STEEL / 255.0), 4)
	kit.at = Transform3D.IDENTITY
	for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		logos.logo(Mall.sign_of("FOOD COURT"), Vector3(p.x, y, p.y) + out * 1.415, out, 2.72)


# ------------------------------------------------------------------ the basement

## The service tunnel under the main concourse, with the rooms where a mall keeps what nobody should see.
func _basement() -> Dictionary:
	var base: Dictionary = m.base
	var above := g
	var ex := _dir(base.x)
	var fr := InteriorBuilder.Frame.new(PackedVector2Array([_at(base.o), _at(base.o) + ex]))
	g = InteriorBuilder.Geo.new(fr)
	var z := z0 - Mall.BASE
	var top := z0 - 0.35
	var gray := Color(0.60, 0.60, 0.57)
	var hall := {"floor": S.tint(S.CONCRETE_FLOOR, Color(0.52, 0.51, 0.49)), "wall": S.tint(S.CMU_PAINTED, Color(0.80, 0.80, 0.75)), "low": S.tint(S.CMU_PAINTED, Color(0.44, 0.54, 0.52)), "low_h": 1.2,
		"ceiling": S.tint(S.CONCRETE_PANEL, gray), "skirt": RoomFinish.SKIRT_NONE}
	var boxes := [Vector4.ZERO]
	var lamps := []
	var doors := []
	# North is up in the data and v runs south, so what is to the left there is to the right here.
	for r: Array in base.rooms:
		var y0 := -float(r[3])
		var y1 := -float(r[2])
		var box := Rect2(float(r[0]), y0, float(r[1]) - float(r[0]), y1 - y0)
		var side := 1.0 if y0 > 0.0 else -1.0
		var high := 2.9 if r[4] == "loading" else 2.15
		var gap := [float(r[5]) - float(r[6]) * 0.5, float(r[5]) + float(r[6]) * 0.5]
		doors.append([gap, side, high])
		boxes.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
		var f := {"floor": S.tint(S.CONCRETE_FLOOR if r[4] != "security" else S.VCT, Color(0.56, 0.55, 0.52)), "wall": S.tint(S.CMU if r[4] in ["boiler", "electric", "trash", "archive"] else S.CMU_PAINTED, Color(0.72, 0.72, 0.67)),
			"low": WHITE, "low_h": 0.0, "ceiling": S.tint(S.CONCRETE_PANEL, gray), "skirt": RoomFinish.SKIRT_NONE}
		var poly := fr.rect_uv(box)
		g.flat(poly, z, true, f.floor, true)
		g.flat(poly, top, false, f.ceiling, false)
		for e: Array in edges_of(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), true):
			var front: bool = e[2].y * side > 0.5
			_low_wall(fr, e, [[gap[0], gap[1], high]] if front else [], z, top, f)
		var near := side * 1.6
		var strip := fr.rect_uv(Rect2(gap[0], minf(near, side * 1.76), gap[1] - gap[0], 0.16))
		g.flat(strip, z, true, f.floor, true)
		g.flat(strip, z + high, false, f.wall, false)
		for x: float in gap:
			var a := fr.to_uv(Vector2(x, side * 1.6))
			var b := fr.to_uv(Vector2(x, side * 1.76))
			var way := fr.ex * (1.0 if x == gap[0] else -1.0)
			g.quad(Vector3(a.x, z, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + high, b.y), Vector3(a.x, z + high, a.y), Vector3(way.x, 0, way.y), DARK_STEEL, true, InteriorBuilder.Geo._uvs(0.0, 0.16, 0.0, high))
		for i in (1 if box.size.x < 9.0 else 2):
			_tube(fr, Vector2(box.position.x + box.size.x * (0.5 if box.size.x < 9.0 else 0.27 + 0.46 * i), box.get_center().y), top, boxes.size() - 1, lamps, r[4] in ["mannequins", "archive"] and i == 0)
		_home(fr, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), -1, z, "ml_under",
			{"kind": r[4], "door": Vector2(float(r[5]), side * 1.76), "side": side, "high": top - z, "keep": [Rect2(gap[0] - 0.3, minf(side * 1.76, side * 3.1), gap[1] - gap[0] + 0.6, 1.34)], "place": UNDER.get(r[4], "Basement")})
	# The tunnel itself, with the ways to the stairs.
	var pits := (base.stairs as Array).map(func(s):
		var p := _at(s.p)
		var d := _dir(s.d)
		var w := d.orthogonal() * 0.75
		return PackedVector2Array([p - w, p + w, p + w + d * float(s.l), p - w + d * float(s.l)]))
	for part: Array in base.part:
		var poly := _points(part)
		g.flat(poly, z, true, hall.floor, true)
		var pieces := [poly]
		for pit: PackedVector2Array in pits:
			var next := []
			for p: PackedVector2Array in pieces:
				next.append_array(_without(p, pit))
			pieces = next
		for p: PackedVector2Array in pieces:
			g.flat(p, top, false, hall.ceiling, false)
	for outline: Array in base.r0:
		var poly := PackedVector2Array()
		for p in _points(outline):
			poly.append(fr.to_f(p))
		for e: Array in edges_of(poly, true):
			var gaps := []
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			if absf(a.y - b.y) < 0.05:
				for d: Array in doors:
					if absf(a.y - d[1] * 1.6) < 0.1 and d[0][0] > minf(a.x, b.x) - 0.01 and d[0][1] < maxf(a.x, b.x) + 0.01:
						gaps.append([d[0][0], d[0][1], d[2]])
			_low_wall(fr, e, gaps, z, top, hall)
	for s: Dictionary in base.stairs:
		_stairs(s, z, top)
	var x: float = base.len[0] + 4.0
	while x < float(base.len[1]) - 1.0:
		_tube(fr, Vector2(x, 0.0), top, 0, lamps, rng.randf() < 0.12)
		x += LAMP_STEP
	for s: Dictionary in base.stairs:
		var p := fr.to_f(_at(s.p) + _dir(s.d) * (float(s.l) + 1.3))
		_tube(fr, p, top, 0, lamps, false)
		if absf(p.y) > 9.0:
			_tube(fr, Vector2(p.x, p.y * 0.5), top, 0, lamps, false)
	# Pipes and ducts under the ceiling.
	for e: Array in [[-1.25, 0.26, 0.22, Color(0.66, 0.68, 0.69, S.F_METAL / 255.0)], [0.95, 0.09, 0.09, Color(0.62, 0.20, 0.15, S.F_METAL / 255.0)], [1.12, 0.07, 0.07, Color(0.74, 0.73, 0.69, S.F_PAINTED / 255.0)],
			[1.27, 0.07, 0.07, Color(0.34, 0.44, 0.60, S.F_PAINTED / 255.0)]]:
		var a := fr.to_uv(Vector2(float(base.len[0]) + 0.05, e[0]))
		var b := fr.to_uv(Vector2(float(base.len[1]) - 0.05, e[0]))
		Cellar.bar(g, Vector3(a.x, top - 0.16, a.y), Vector3(b.x, top - 0.16, b.y), e[1], e[2], e[3])
	var res := g.result()
	g = above
	var way: Dictionary = base.stairs[0]
	var d := _dir(way.d)
	var out := {"mesh": res.mesh, "shape": res.shape, "z": z, "floor": z0, "top": _at(way.p) - d * 0.7, "dir": d, "length": float(way.l),
		"all": {"frame": fr, "rooms": boxes, "lamps": lamps}, "cut": (base.cut as Array).map(_points)}
	out["light"] = light_near(out.all, out.top)
	return out


const UNDER := {"loading": "Loading dock", "storage": "Mall storage", "boiler": "Boiler room", "security": "Security office", "holiday": "Holiday storage", "electric": "Electric room", "mannequins": "Mannequin storage",
	"crew": "Crew room", "trash": "Trash room", "cage": "Tenant storage", "maintenance": "Maintenance", "arcade": "Broken arcade games", "archive": "Records"}


## A polygon less a rectangle, in pieces without holes.
static func _without(poly: PackedVector2Array, rect: PackedVector2Array) -> Array:
	var d := (rect[2] - rect[1]).normalized()
	var s := d.orthogonal()
	var far := 500.0
	var out := []
	# On both sides of the rectangle, then before and behind it.
	for part: PackedVector2Array in [PackedVector2Array([rect[0] - d * far, rect[3] + d * far, rect[3] + d * far + (rect[0] - rect[1]).normalized() * far, rect[0] - d * far + (rect[0] - rect[1]).normalized() * far]),
			PackedVector2Array([rect[1] - d * far, rect[2] + d * far, rect[2] + d * far + (rect[1] - rect[0]).normalized() * far, rect[1] - d * far + (rect[1] - rect[0]).normalized() * far]),
			PackedVector2Array([rect[0], rect[1], rect[1] - d * far, rect[0] - d * far]), PackedVector2Array([rect[3], rect[2], rect[2] + d * far, rect[3] + d * far])]:
		for p: PackedVector2Array in Geometry2D.intersect_polygons(poly, part):
			if absf(InteriorBuilder._signed_area(p)) > 0.01:
				out.append(p)
	return out


## A wall in the frame, with gaps [from x, to x, how high].
func _low_wall(fr: InteriorBuilder.Frame, e: Array, gaps: Array, z: float, top: float, f: Dictionary) -> void:
	var a: Vector2 = e[0]
	var b: Vector2 = e[1]
	var n2 := fr.ex * float(e[2].x) + fr.ey * float(e[2].y)
	var nrm := Vector3(n2.x, 0, n2.y)
	var way := signf(b.x - a.x) if not gaps.is_empty() else 1.0
	var from := 0.0
	var long := a.distance_to(b)
	if long < 0.03:
		return
	var dir := (b - a) / long
	var list := gaps.map(func(w): return [absf((w[0] if way > 0.0 else w[1]) - a.x), absf((w[1] if way > 0.0 else w[0]) - a.x), w[2]])
	list.sort()
	for w: Array in list:
		if w[0] > from:
			g.partition(fr.to_uv(a + dir * from), fr.to_uv(a + dir * float(w[0])), from, z, top, z, nrm, f, true)
		g.partition(fr.to_uv(a + dir * float(w[0])), fr.to_uv(a + dir * float(w[1])), w[0], z + float(w[2]), top, z, nrm, f, true)
		from = w[1]
	if long > from:
		g.partition(fr.to_uv(a + dir * from), fr.to_uv(b), from, z, top, z, nrm, f, true)


func _tube(fr: InteriorBuilder.Frame, at: Vector2, under: float, room: int, lamps: Array, broken: bool) -> void:
	var half := Vector2(0.62, 0.09)
	var p := fr.rect_uv(Rect2(at - half, half * 2.0)) 
	var y := under - 0.10
	g.quad(Vector3(p[0].x, y, p[0].y), Vector3(p[1].x, y, p[1].y), Vector3(p[2].x, y, p[2].y), Vector3(p[3].x, y, p[3].y), Vector3.DOWN, S.tint(S.F_PAINTED, Color(0.94, 0.95, 0.92)), false,
		InteriorBuilder.Geo._uvs(0.0, 1.2, 0.0, 0.18), Vector2(2.0, 0.0) if not broken else Vector2.ZERO)
	var a := fr.to_uv(at - Vector2(half.x, 0))
	var b := fr.to_uv(at + Vector2(half.x, 0))
	Cellar.bar(g, Vector3(a.x, y + 0.05, a.y), Vector3(b.x, y + 0.05, b.y), 0.20, 0.09, S.tint(S.F_PAINTED, Color(0.70, 0.70, 0.67)))
	if not broken:
		lamps.append({"p": Vector3(at.x, y - 0.12, at.y), "room": room, "power": 1.25 if room == 0 else 1.5})


## Concrete steps with a handrail, down from the ground floor.
func _stairs(s: Dictionary, z: float, _top: float) -> void:
	var p := _at(s.p)
	var d := _dir(s.d)
	var w := d.orthogonal() * 0.75
	var run := float(s.l)
	var n := 24
	var gray := S.tint(S.CONCRETE_FLOOR, Color(0.58, 0.57, 0.54))
	var rise := Mall.BASE / n
	var deep := run / n
	for i in n:
		var a := p + d * (deep * i)
		var y := z0 - rise * (i + 1)
		g.block(PackedVector2Array([a - w, a + w, a + w + d * deep, a - w + d * deep]), maxf(z, y - 0.45), y, gray)
	var q := p + d * run
	g.col.append_array([Vector3(p.x - w.x, z0, p.y - w.y), Vector3(p.x + w.x, z0, p.y + w.y), Vector3(q.x + w.x, z, q.y + w.y), Vector3(p.x - w.x, z0, p.y - w.y), Vector3(q.x + w.x, z, q.y + w.y), Vector3(q.x - w.x, z, q.y - w.y)])
	for side: Vector2 in [w, -w]:
		var a := p + side * 0.95
		var b := q + side * 0.95
		Cellar.bar(g, Vector3(a.x, z0 + 0.9, a.y), Vector3(b.x, z + 0.9, b.y), 0.05, 0.05, S.tint(S.F_METAL, Color(0.76, 0.62, 0.16)))
		for i in 4:
			var c := a.lerp(b, 0.06 + 0.3 * i)
			var y := lerpf(z0, z, 0.06 + 0.3 * i)
			Cellar.bar(g, Vector3(c.x, y, c.y), Vector3(c.x, y + 0.9, c.y), 0.05, 0.05, S.tint(S.F_METAL, Color(0.76, 0.62, 0.16)))
		g.col.append_array([Vector3(a.x, z0, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + 1.0, b.y), Vector3(a.x, z0, a.y), Vector3(b.x, z + 1.0, b.y), Vector3(a.x, z0 + 1.0, a.y)])


## The shaders know only a few rooms and lamps of a basement: those nearest to `at` (in the tile), see Cellar.uniforms().
static func light_near(all: Dictionary, at: Vector2) -> Dictionary:
	var fr: InteriorBuilder.Frame = all.frame
	var here := fr.to_f(at)
	var order := range(1, all.rooms.size())
	var far := func(n: int) -> float:
		var r: Vector4 = all.rooms[n]
		return here.distance_squared_to(here.clamp(Vector2(r.x, r.y), Vector2(r.z, r.w)))
	order.sort_custom(func(a, b): return far.call(a) < far.call(b))
	order = [0] + order.slice(0, Cellar.MOST - 1)
	var rooms_ := {}
	for n: int in order:
		var r: Vector4 = all.rooms[n]
		rooms_[n] = {"box": Rect2(r.x, r.y, r.z - r.x, r.w - r.y)}
	var lamps := (all.lamps as Array).filter(func(l): return int(l.room) in order)
	lamps.sort_custom(func(a, b): return Vector2(a.p.x, a.p.z).distance_squared_to(here) < Vector2(b.p.x, b.p.z).distance_squared_to(here))
	lamps = lamps.slice(0, Cellar.LAMPS).map(func(l): return {"p": l.p, "room": order.find(int(l.room)), "power": l.power})
	return Cellar.uniforms(fr, rooms_, order, lamps)
