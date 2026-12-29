class_name FurnitureMaker
extends FurnitureKit
## Builds the designs of FurnitureCatalog: cabinets of every kind from a line of text that says
## where the doors and drawers go, and chests, bins, appliances, seats, beds, tables and so on.
##
## Every piece that can hold things registers a container: what it is called, how many pounds it
## holds, and where it is, so that it can be aimed at and searched (Searcher). Doors, drawers and
## lids are only drawn shut: what is inside is a menu.
##
## Cabinet fronts are written row by row from the top, rows split by "/":
##   d drawer   c door   C pair of doors   g glass door   G pair of glass doors   o open shelves
##   s sliding doors   f drop-front   u flip-up door   b basket   t tub   x plain panel   e nothing (knee hole)
## A number before a letter makes that part wider (or, first in a row, the row taller: "2:dd").
## Brackets hold a column of rows: "(d/d/d)2C".

const T := 0.02              ## thickness of boards
const K = preload("res://scripts/skins.gd")
const St = preload("res://scripts/furniture_styles.gd")

## {"id": number in this maker, from 1, "name", "lb", "design", "box": AABB in the piece's space, "at": Transform3D}
var containers: Array = []
var rng := RandomNumberGenerator.new()
var pieces := 0
## What others left of the goods and things (null: all of it). Set for a room before its furniture is made.
var sack: Ransack
var _whole := false                  ## the piece being made is a thing itself
var _held := 0                       ## containers there were when the last thing was begun
var _holes: Array[AABB] = []         ## where things were taken from this piece: what lay on them went, too
var _stretches: Array = []                ## what the last row of goods became: [[from, to, its entry in "goods" or null], ...]
## What was made: {"d": design, "s": size, "l": look, "r": seed, "at", "box", and "fate" if others were here first}: enough to make it again (ItemLooks), and "v", where it is
## in the buffers.
var made: Array[Dictionary] = []
var _d: Dictionary                   ## design being built
var _l: Dictionary                   ## its look
var _w := 0.0
var _h := 0.0
var _dp := 0.0


## Build a design at `where` (the left back corner of its foot; z towards the room).
## size: from FurnitureCatalog.size(). seed_: decides the small things.
func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	_d = design
	_l = look
	_w = size.x
	_h = size.y
	_dp = size.z
	at = where
	rng.seed = seed_
	shift = Vector2(rng.randf(), rng.randf())
	pieces += 1
	made.append({"d": String(design.id), "s": size, "l": look, "r": seed_, "at": where, "box": AABB(Vector3.ZERO, size).grow(0.12)})
	var first := things.size()
	var from := _ends()
	_count = 0
	_whole = design.has("item")
	_holes = []
	_stretches = []
	if sack != null:
		sack.piece(seed_)
		made[-1]["fate"] = sack.fate
	detail(false)
	if design.has("item"):
		thing(design.id)                 # all of it can be carried away
	if design.has("lb"):
		var parts: Array = design.get("parts", [])
		if parts.is_empty():
			_container("", 1.0, AABB(Vector3.ZERO, Vector3(size.x, maxf(size.y, design.get("tall", 0.0)), size.z)))
	call("_" + String(design.k))
	detail(false)
	if design.get("bump", true) and not design.get("own", false) and not (design.has("hang") and size.z < 0.27):
		bump(0, _w, 0, minf(_h, 2.2) if not design.has("solid_h") else 0.30 if look.has("bare") else float(design.solid_h), 0, _dp)
	if not design.has("hang") and design.get("shade", true):
		shade(0, _w, 0, _dp)
	if design.has("item"):
		done()
	for n in range(first, things.size()):
		things[n]["of"] = made.size() - 1
	made[-1]["v"] = from + _ends()


## How much there is in the buffers, in the order of FurnitureKit.things' "v".
func _ends() -> PackedInt32Array:
	return PackedInt32Array([main.v.size(), main.idx.size(), fine.v.size(), fine.idx.size(), shadow.v.size(), solid.size()])


## Register a container. part: "freezer" ... (from the design's `parts`), share: of the design's pounds.
func _container(part: String, share: float, box_: AABB) -> void:
	containers.append({"id": containers.size() + 1, "name": FurnitureCatalog.title(_d, _l, part), "design": String(_d.id),
		"lb": FurnitureCatalog.pounds(_d, Vector3(_w, _h, _dp), share), "box": box_, "at": at, "part": part, "piece": made.size() - 1})


## What was just drawn into the current mesh (since its corner `from`) is a row of things from x0 to x1 that lie in the container they
## are drawn in: ItemKinds.GOODS[kind] says what things. The row gets shorter as they are taken, see Props. n: how many, or 0 to
## go by the width. per: how far the picture goes on with each meter.
## also: what was drawn belongs to the row registered just before (the dark sides of a lot of goods), and goes with it.
func goods(kind: String, from: int, x0: float, x1: float, n := 0, per := 1.0, also := false) -> void:
	if _deep > 0 or _b.v.size() <= from:
		return
	if not also and n <= 0:
		n = maxi(1, roundi((x1 - x0) / ItemKinds.wide(kind)))
	var best := {}
	for q in range(containers.size() - 1, -1, -1):
		var c: Dictionary = containers[q]
		if c.piece != made.size() - 1:
			break
		if best.is_empty() or (c.box as AABB).grow(0.05).has_point((c.at as Transform3D).affine_inverse() * _b.v[from]):
			best = c
	if sack != null:
		_leftovers(best, kind, from, x0, x1, n, per, also)
		return
	if best.is_empty() or (also and not best.has("goods")):
		return
	if not best.has("goods"):
		best["goods"] = []
	if also:
		kind = best.goods[-1].k
	best.goods.append({"k": kind, "n": n if not also else int(best.goods[-1].n), "at": at, "x": [x0, x1], "part": 1 if _b == fine else 0, "v": [from, _b.v.size()], "per": per})
	if also:
		best.goods[-1]["also"] = true


## goods() where others have been: of what was drawn since `from` only some stretches stay, each a row of its own.
func _leftovers(best: Dictionary, kind: String, from: int, x0: float, x1: float, n: int, per: float, also: bool) -> void:
	var b := _b
	if not also:
		var home: Transform3D = made[-1].at
		var y := (home.affine_inverse() * b.v[from]).y
		_stretches = sack.spans(kind, [roundi(y * 20.0), at.basis.z.dot(home.basis.z) > 0.0], x0, x1)
		if not best.is_empty():
			if not best.has("goods"):
				best["goods"] = []
				best["sold"] = []
			if not kind in best.sold:
				best.sold.append(kind)               # some of it may lie on the floor
	var tri := b.idx.size()
	while tri > 0 and b.idx[tri - 1] >= from:
		tri -= 1
	var v := b.v.slice(from)
	var nrm := b.n.slice(from)
	var c := b.c.slice(from)
	var uv := b.uv.slice(from)
	var idx := b.idx.slice(tri)
	b.cut(from, tri)
	var back := at.affine_inverse()
	for r: Array in _stretches:
		var first := b.v.size()
		for q in v.size():
			var p := back * v[q]
			var x := clampf(p.x, r[0], r[1])
			b.uv.append(uv[q] + Vector2((x - p.x) * per, 0.0))
			p.x = x
			b.v.append(at * p)
		b.n.append_array(nrm)
		b.c.append_array(c)
		for q in idx:
			b.idx.append(q - from + first)
		if best.is_empty():
			continue
		var e := {"k": kind, "at": at, "x": [r[0], r[1]], "part": 1 if b == fine else 0, "v": [first, b.v.size()], "per": per}
		if not also:
			e["n"] = maxi(1, roundi(n * (float(r[1]) - float(r[0])) / maxf(x1 - x0, 0.01)))
			best.goods.append(e)
			r.append(e)
		elif r.size() > 2:
			e.k = r[2].k
			e["n"] = r[2].n
			e["also"] = true
			best.goods.insert(best.goods.find(r[2]) + 1, e)


## Is this part of something still there? For what is drawn full of things without being a row of goods. what: as in goods().
func still(what: String, n: Variant) -> bool:
	return sack == null or sack.left(what, n)


## A shelf that is one flat picture: n things of a kind side by side.
func printed(what: String, n: int, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	var since := _b.v.size()
	print_front(x0, x1, y0, y1, z, col)
	goods(what, since, x0, x1, n, 1.0 / maxf(x1 - x0, 0.01))


## How much of a heap that holds(what, n) is still there, 0 to 1.
func heaped(what: String, n: int) -> float:
	if sack == null:
		return 1.0
	var some := 0
	for q in n:
		some += 1 if sack.left(what, q) else 0
	return float(some) / n


func thing(id: String, more := {}) -> void:
	if _deep == 0:
		_held = containers.size()
	super(id, more)


func _is_gone(t: Dictionary, from: PackedInt32Array) -> bool:
	if sack == null or _whole or containers.size() != _held:
		return false
	var v := main.v if main.v.size() > from[0] else fine.v
	var back: Transform3D = (made[-1].at as Transform3D).affine_inverse()
	var here := AABB(back * v[from[0] if main.v.size() > from[0] else from[2]], Vector3.ZERO)
	for q in range(from[0], main.v.size()):
		here = here.expand(back * main.v[q])
	for q in range(from[2], fine.v.size()):
		here = here.expand(back * fine.v[q])
	var gone := not sack.left(t.id, t.n)
	for o in _holes:
		if gone:
			break
		# It stood on something that is gone.
		var mid := here.get_center()
		gone = absf(here.position.y - o.end.y) < 0.03 and mid.x > o.position.x and mid.x < o.end.x and mid.z > o.position.z and mid.z < o.end.z
	if gone:
		_holes.append(here)
		if not made[-1].has("lost"):
			made[-1]["lost"] = {}
		made[-1].lost[int(t.n)] = true
	return gone


func _opt(key: String, other: Variant) -> Variant:
	return _d.get(key, other)


# ------------------------------------------------------------------ cabinets

func _case() -> void:
	var feet: String = _opt("feet", _l.feet)
	var y0 := _feet(feet, float(_opt("foot", 0.0)))
	var ov: float = _opt("ov", _l.ov)
	var lid: float = _opt("lid", 0.028)
	var up: Dictionary = _opt("up", {})
	var parts: Array = _opt("parts", [])
	var h1 := _h if up.is_empty() else _h * float(up.split)
	var back := _dp
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3.ZERO, Vector3(_w, h1, _dp)))
	_carcass(0, _w, y0, h1 - lid, 0, back - T, String(_d.lay))
	if lid > 0.0:
		var top: Color = _l.top if not _opt("same_top", false) else _l.body
		if _opt("seat_top", false):
			soft(-0.004, _w + 0.004, h1 - lid, h1, 0, back + 0.004, 0.025, _l.cloth)
		else:
			soft(-ov, _w + ov, h1 - lid, h1, -minf(ov, 0.005), back + ov, _l.round, top)
	if not up.is_empty():
		var z1: float = _dp * float(up.get("d", 0.65))
		var y1 := h1 + float(up.get("gap", 0.0))
		if y1 > h1:
			# Open space over the worktop, with side boards and a back.
			box(0, T, h1, y1, 0, z1 * 0.8, _l.body, ALL & ~BOTTOM, true)
			box(_w - T, _w, h1, y1, 0, z1 * 0.8, _l.body, ALL & ~BOTTOM, true)
			front(T, _w - T, h1, y1, 0.012, _l.body.darkened(0.06), true)
		if parts.size() > 1:
			_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3(0, h1, 0), Vector3(_w, _h - h1, z1)))
		_carcass(0, _w, y1, _h - 0.02, 0, z1 - T, String(up.lay))
		_cornice(0, _w, _h - 0.02, z1)
	elif _h > 1.5:
		_cornice(0, _w, _h, _dp)
	if _d.has("mirror"):
		_mirror_on_top(float(_d.mirror))
	if _d.has("rail"):
		# A gallery round the top.
		var r: float = _d.rail
		box(0, _w, _h, _h + r, 0, 0.015, _l.body)
		box(0, 0.015, _h, _h + r, 0, _dp * 0.8, _l.body)
		box(_w - 0.015, _w, _h, _h + r, 0, _dp * 0.8, _l.body)
	if _d.has("sink"):
		# In a kitchen it sits in the worktop laid over the cabinets.
		_basin(_w * 0.5, _h + (0.04 if _d.sink == "kitchen" else 0.0), _dp * 0.5, minf(_w * 0.36, 0.28 if _d.sink == "bath" else 0.40), _d.sink)


func _cornice(x0: float, x1: float, y: float, z1: float) -> void:
	var k: float = _l.crown
	if k <= 0.0:
		return
	var a := 0.014 + 0.03 * k
	box(x0 - a * 0.4, x1 + a * 0.4, y - 0.005, y + 0.025 * k, 0, z1 + a * 0.4, _l.body, SIDES | TOP)
	soft(x0 - a, x1 + a, y + 0.025 * k, y + 0.055 * k, 0, z1 + a, 0.008, _l.body)


func _mirror_on_top(height: float) -> void:
	var m := _w * 0.72
	var x0 := (_w - m) * 0.5
	box(x0, x0 + 0.05, _h, _h + height, 0.01, 0.045, _l.body, ALL, true)
	box(x0 + m - 0.05, x0 + m, _h, _h + height, 0.01, 0.045, _l.body, ALL, true)
	box(x0 + 0.05, x0 + m - 0.05, _h + height - 0.05, _h + height, 0.01, 0.045, _l.body)
	box(x0 + 0.05, x0 + m - 0.05, _h + 0.04, _h + 0.09, 0.01, 0.045, _l.body)
	front(x0 + 0.05, x0 + m - 0.05, _h + 0.09, _h + height - 0.05, 0.035, MIRROR)


const MIRROR := Color(0.70, 0.77, 0.80, K.ENAMEL / 255.0)


## Sides, bottom, top and back of a cabinet as one shell (its inside shows when a door opens),
## and everything on its front.
func _carcass(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lay: String) -> void:
	var body: Color = _l.body
	var up: bool = _l.up
	box(x0, x1, y0, y1, z0, z1, body, ALL & ~FRONT, up)
	var rows := _parse(lay)
	# The front edges of the boards.
	front(x0, x0 + T, y0, y1, z1, body, true)
	front(x1 - T, x1, y0, y1, z1, body, true)
	front(x0 + T, x1 - T, y0, y0 + T, z1, body)
	front(x0 + T, x1 - T, y1 - T, y1, z1, body)
	_rows(rows, x0, x1, y0, y1, z0, z1)


## "2:dd/3:C" -> [[weight, [[weight, "d" or rows], ...]], ...]
static func _parse(s: String) -> Array:
	var out := []
	for part in _split(s, "/"):
		var weight := 1.0
		var c := part.find(":")
		if c > 0 and part.substr(0, c).is_valid_float():
			weight = float(part.substr(0, c))
			part = part.substr(c + 1)
		var cells := []
		var i := 0
		var num := ""
		while i < part.length():
			var ch := part[i]
			if ch in "0123456789.":
				num += ch
			else:
				var w := float(num) if num != "" else 1.0
				num = ""
				if ch == "(":
					var depth := 1
					var j := i + 1
					while depth > 0:
						depth += 1 if part[j] == "(" else (-1 if part[j] == ")" else 0)
						j += 1
					cells.append([w, _parse(part.substr(i + 1, j - i - 2))])
					i = j - 1
				else:
					cells.append([w, ch])
			i += 1
		out.append([weight, cells])
	return out


static func _split(s: String, by: String) -> PackedStringArray:
	var out := PackedStringArray()
	var depth := 0
	var from := 0
	for i in s.length():
		if s[i] == "(":
			depth += 1
		elif s[i] == ")":
			depth -= 1
		elif s[i] == by and depth == 0:
			out.append(s.substr(from, i - from))
			from = i + 1
	out.append(s.substr(from))
	return out


func _rows(rows: Array, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var total := 0.0
	for r: Array in rows:
		total += r[0]
	var y := y1
	for q in rows.size():
		var r: Array = rows[q]
		var h: float = (y1 - y0) * float(r[0]) / total
		var wide := 0.0
		for c: Array in r[1]:
			wide += c[0]
		var x := x0
		var cells: Array = r[1]
		for n in cells.size():
			var w: float = (x1 - x0) * float(cells[n][0]) / wide
			if cells[n][1] is Array:
				_rows(cells[n][1], x, x + w, y - h, y, z0, z1)
			else:
				_cell(cells[n][1], x, x + w, y - h, y, z0, z1, n < cells.size() * 0.5)
			if n > 0 and not _hidden(cells[n][1]) and not _hidden(cells[n - 1][1]):
				box(x - T * 0.5, x + T * 0.5, y - h, y, z0 + 0.01, z1 - 0.002, _l.body, LEFT | RIGHT | FRONT, true)
			x += w
		if q > 0:
			box(x0 + T * 0.5, x1 - T * 0.5, y - T * 0.5, y + T * 0.5, z0 + 0.01, z1 - 0.002, _l.body, TOP | BOTTOM | FRONT)
		y -= h


static func _hidden(c: Variant) -> bool:
	return c is String and c == "e"


func _cell(type: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, left: bool) -> void:
	var g := 0.0035
	var a := x0 + g
	var b := x1 - g
	var lo := y0 + g
	var hi := y1 - g
	match type:
		"d", "b", "t":
			_drawer(type, a, b, lo, hi, z0, z1)
		"c", "g":
			if type == "g":
				_shelves(x0, x1, y0, y1, z0, z1)
			_door(a, b, lo, hi, z1, left, type == "g")
		"C", "G":
			var m := (x0 + x1) * 0.5
			if type == "G":
				_shelves(x0, x1, y0, y1, z0, z1)
			_door(a, m - g * 0.5, lo, hi, z1, true, type == "G")
			_door(m + g * 0.5, b, lo, hi, z1, false, type == "G")
		"o":
			_shelves(x0, x1, y0, y1, z0, z1)
			_stuff(x0, x1, y0, y1, z0, z1)
		"s":
			var m := (x0 + x1) * 0.5
			box(a, m + 0.02, lo, hi, z1 - 0.018, z1 - 0.002, _l.front, FRONT | RIGHT, _l.up)
			_grip(m - 0.05, (lo + hi) * 0.5, z1 - 0.002)
			_slab(m - 0.02, b, lo, hi, z1, _l.front)
			_grip(m + 0.05, (lo + hi) * 0.5, z1 + T)
		"f", "u":
			if _opt("glass", false):
				_shelves(x0, x1, y0, y1, z0, z1)
			_slab(a, b, lo, hi, z1, _l.front, type == "u" and _opt("glass", false))
			_pull((a + b) * 0.5, hi - 0.05 if type == "f" else lo + 0.05, z1 + T, false, b - a)
		"x":
			_slab(a, b, lo, hi, z1, _l.front)


func _grip(x: float, y: float, z: float) -> void:
	detail(true)
	turned_out(x, y, z, [Vector2(0.018, 0.0), Vector2(0.018, 0.002), Vector2(0.012, 0.0025), Vector2(0.0, 0.001)], 10, _l.metal)
	detail(false)


## A turned part sticking out of a front: profile = (radius, distance from it).
func turned_out(x: float, y: float, z: float, profile: Array, sides: int, col: Color) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(x, y, z)), func(): turned(0, 0, profile, sides, col))


func _drawer(type: String, a: float, b: float, lo: float, hi: float, z0: float, z1: float) -> void:
	var h := hi - lo
	if type == "d":
		_slab(a, b, lo, hi, z1, _l.front, false, true)
		var y := (lo + hi) * 0.5 if h < 0.26 else hi - 0.09
		if b - a > 0.62 and _l.pull != "none":
			_pull(a + (b - a) * 0.22, y, z1 + T, false, (b - a) * 0.5)
			_pull(b - (b - a) * 0.22, y, z1 + T, false, (b - a) * 0.5)
		else:
			_pull((a + b) * 0.5, y, z1 + T, false, b - a)
	elif type == "b":
		var wick := St.colour(St.pick(rng, ["wicker", "white_wicker", "grey_wicker"]) if not _opt("wick", false) else String(_d.wick))
		soft(a + 0.012, b - 0.012, lo + 0.012, hi - 0.03, z0 + 0.02, z1 - 0.004, 0.012, wick)
		detail(true)
		box((a + b) * 0.5 - 0.05, (a + b) * 0.5 + 0.05, hi - 0.085, hi - 0.06, z1 - 0.004, z1 - 0.003, Color(0.12, 0.09, 0.07, K.CLOTH / 255.0), FRONT)
		detail(false)
	else:
		var tub := St.colour(St.pick(rng, ["red_plastic", "blue_plastic", "yellow_plastic", "green_plastic", "orange_plastic", "purple_plastic", "teal_plastic"]))
		soft(a + 0.01, b - 0.01, lo + 0.01, hi - minf(0.05, h * 0.3), z0 + 0.02, z1 + 0.01, 0.02, tub)
		detail(true)
		box(a + 0.004, b - 0.004, hi - minf(0.06, h * 0.33), hi - minf(0.045, h * 0.26), z0 + 0.02, z1 + 0.018, tub.lightened(0.08), ALL)
		detail(false)


func _door(a: float, b: float, lo: float, hi: float, z1: float, left: bool, glass: bool) -> void:
	_slab(a, b, lo, hi, z1, _l.front, glass)
	var x := b - 0.032 if left else a + 0.032
	var y := 1.02
	if lo > 1.15:
		y = lo + 0.07
	elif hi < 1.10:
		y = hi - 0.09
	_pull(x, clampf(y, lo + 0.05, hi - 0.05), z1 + T, true, hi - lo)


## A door, drawer front or panel T thick with its back at depth z, in the style of the piece.
func _slab(a: float, b: float, lo: float, hi: float, z: float, col: Color, glass := false, drawer := false) -> void:
	var f := z + T
	var up: bool = _l.up and not drawer
	# The dark gap round it.
	front(a - 0.003, b + 0.003, lo - 0.003, hi + 0.003, z + 0.0015, col.darkened(0.65))
	box(a, b, lo, hi, z, f, col.darkened(0.06), LEFT | RIGHT | TOP | BOTTOM)
	var style: String = _opt("door", _l.door)
	var w := b - a
	var h := hi - lo
	if _opt("mirrored", false) and not drawer:
		style = "mirror"
	if style == "flat" and not glass:
		front(a, b, lo, hi, f, col, up)
		return
	if style == "plank":
		front(a, b, lo, hi, f, col, not drawer if int(roundf(col.a * 255.0)) != K.BARN else drawer == false)
		if not drawer and h > 0.35:
			for y: float in [lo + h * 0.14, hi - h * 0.14]:
				box(a + 0.015, b - 0.015, y - 0.035, y + 0.035, f, f + 0.014, col.darkened(0.10), SIDES | TOP | BOTTOM)
			detail(true)
			for y: float in [lo + h * 0.14, hi - h * 0.14]:
				box(a, a + w * 0.45, y - 0.012, y + 0.012, f + 0.014, f + 0.017, St.BLACK_IRON, SIDES | TOP | BOTTOM)
			detail(false)
		return
	if style == "lip" or (drawer and (h < 0.15 or style in ["louver", "cane", "bead", "mesh"])):
		_ring(a, b, lo, hi, f - 0.006, 0.010, f, col)
		front(a + 0.010, b - 0.010, lo + 0.010, hi - 0.010, f, col, up)
		return
	# A frame with one panel, or two in a tall door.
	var fw := clampf(minf(w, h) * 0.2, 0.022, 0.058)
	front(a, a + fw, lo, hi, f, col, true)
	front(b - fw, b, lo, hi, f, col, true)
	front(a + fw, b - fw, lo, lo + fw, f, col)
	front(a + fw, b - fw, hi - fw, hi, f, col)
	var holes := [[lo + fw, hi - fw]]
	if h > 1.0 and not drawer and style != "mirror" and not glass:
		var m := lo + h * 0.42
		front(a + fw, b - fw, m - fw * 0.5, m + fw * 0.5, f, col)
		holes = [[lo + fw, m - fw * 0.5], [m + fw * 0.5, hi - fw]]
	var x0 := a + fw
	var x1 := b - fw
	for o: Array in holes:
		var y0: float = o[0]
		var y1: float = o[1]
		if glass:
			# An empty pane with glazing bars.
			_ring(x0, x1, y0, y1, f, 0.0, f - T, col)
			detail(true)
			if y1 - y0 > 0.5:
				for q in range(1, 3):
					var y := lerpf(y0, y1, q / 3.0)
					box(x0, x1, y - 0.006, y + 0.006, f - 0.014, f - 0.002, col, ALL & ~(LEFT | RIGHT))
			if x1 - x0 > 0.28:
				box((x0 + x1) * 0.5 - 0.006, (x0 + x1) * 0.5 + 0.006, y0, y1, f - 0.013, f - 0.001, col, SIDES)
			detail(false)
			continue
		_ring(x0, x1, y0, y1, f, 0.005, f - 0.008, col)
		x0 += 0.005
		x1 -= 0.005
		y0 += 0.005
		y1 -= 0.005
		match style:
			"raised":
				var k := minf(0.032, minf(x1 - x0, y1 - y0) * 0.25)
				_ring(x0, x1, y0, y1, f - 0.008, k, f - 0.001, col)
				front(x0 + k, x1 - k, y0 + k, y1 - k, f - 0.001, col, up)
			"bead": front(x0, x1, y0, y1, f - 0.008, Color(col, K.BEAD / 255.0))
			"louver": front(x0, x1, y0, y1, f - 0.008, Color(col, K.LOUVER / 255.0))
			"cane": front(x0, x1, y0, y1, f - 0.008, Color(0.78, 0.62, 0.40, K.CANE / 255.0))
			"mesh": front(x0, x1, y0, y1, f - 0.008, Color(0.30, 0.30, 0.31, K.MESH / 255.0))
			"mirror": front(x0, x1, y0, y1, f - 0.004, MIRROR)
			_: front(x0, x1, y0, y1, f - 0.008, col.darkened(0.03), up)
		x0 -= 0.005
		x1 += 0.005


## The four faces between a rectangle at depth z and one `k` further in at depth z2.
func _ring(x0: float, x1: float, y0: float, y1: float, z: float, k: float, z2: float, col: Color) -> void:
	var o := [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)]
	var i := [Vector3(x0 + k, y0 + k, z2), Vector3(x1 - k, y0 + k, z2), Vector3(x1 - k, y1 - k, z2), Vector3(x0 + k, y1 - k, z2)]
	var out := [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT]
	for q in 4:
		var n := (q + 1) % 4
		# Rising towards the middle it faces outwards, falling it faces inwards.
		var nrm: Vector3 = (out[q] * (z2 - z) + Vector3.BACK * k).normalized()
		var along := absf(o[n].x - o[q].x) + absf(o[n].y - o[q].y)
		quad(o[q], o[n], i[n], i[q], nrm, col, Vector2(0, 0), Vector2(along, 0), Vector2(along - k, k), Vector2(k, k))


## A handle at (x, y) on a front at depth z. upright: on a door.
func _pull(x: float, y: float, z: float, upright: bool, room: float) -> void:
	detail(true)
	var m: Color = _l.metal
	match String(_opt("pull", _l.pull)):
		"knob":
			turned_out(x, y, z, [Vector2(0.007, 0), Vector2(0.006, 0.012), Vector2(0.015, 0.016), Vector2(0.016, 0.022), Vector2(0.010, 0.027), Vector2(0.0, 0.028)], 8, m)
		"wood":
			var c: Color = _l.body.darkened(0.12) if _l.body.v < 0.7 else Color(0.80, 0.64, 0.44, K.MAPLE / 255.0)
			turned_out(x, y, z, [Vector2(0.010, 0), Vector2(0.010, 0.010), Vector2(0.019, 0.016), Vector2(0.019, 0.026), Vector2(0.0, 0.029)], 10, c)
		"bar":
			var half := minf(0.075 if room < 0.9 else 0.16, room * 0.32)
			var d := Vector3(0, half, 0) if upright else Vector3(half, 0, 0)
			var c := Vector3(x, y - (half * 0.6 if upright and y < 1.4 else 0.0), z + 0.026)
			rod(c - d, c + d, 0.0055, m, 6)
			for s: float in [-0.75, 0.75]:
				rod(c + d * s, c + d * s - Vector3(0, 0, 0.026), 0.004, m, 4)
		"cup":
			if upright:
				turned_out(x, y, z, [Vector2(0.007, 0), Vector2(0.006, 0.012), Vector2(0.015, 0.016), Vector2(0.016, 0.022), Vector2(0.0, 0.026)], 8, m)
			else:
				soft(x - 0.042, x + 0.042, y - 0.004, y + 0.020, z, z + 0.024, 0.010, m)
				soft(x - 0.042, x + 0.042, y - 0.018, y + 0.012, z + 0.017, z + 0.026, 0.004, m)
		"bail":
			soft(x - 0.045, x + 0.045, y - 0.012, y + 0.018, z, z + 0.004, 0.002, m)
			bar([Vector3(x - 0.034, y + 0.004, z + 0.006), Vector3(x - 0.036, y - 0.016, z + 0.014), Vector3(x - 0.014, y - 0.027, z + 0.016),
				Vector3(x + 0.014, y - 0.027, z + 0.016), Vector3(x + 0.036, y - 0.016, z + 0.014), Vector3(x + 0.034, y + 0.004, z + 0.006)], 0.0035, m, 4)
		"ring":
			turned_out(x, y, z, [Vector2(0.016, 0), Vector2(0.014, 0.004), Vector2(0.006, 0.010), Vector2(0.0, 0.011)], 8, m)
			var pts := []
			for k in 9:
				var a := TAU * k / 8.0
				pts.append(Vector3(x + sin(a) * 0.021, y - 0.021 + cos(a) * 0.021, z + 0.010))
			bar(pts, 0.0032, m, 4)
		"cut":
			box(x - 0.045, x + 0.045, y + 0.002, y + 0.026, z, z + 0.0006, Color(0.09, 0.07, 0.06, K.PLASTIC / 255.0), FRONT)
		"edge":
			if upright:
				box(x - 0.010, x + 0.010, y - minf(0.16, room * 0.3), y + minf(0.05, room * 0.2), z, z + 0.012, m, SIDES | TOP | BOTTOM)
			else:
				box(x - minf(room * 0.42, 0.30), x + minf(room * 0.42, 0.30), y - 0.004, y + 0.012, z, z + 0.014, m, SIDES | TOP | BOTTOM)
		"strap":
			box(x - 0.012, x + 0.012, y - 0.022, y + 0.022, z, z + 0.016, m, SIDES | TOP | BOTTOM)
	detail(false)


## Boards inside, where they show: open or behind glass.
func _shelves(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var n := _levels(y1 - y0)
	for q in range(1, n):
		var y := lerpf(y0, y1, float(q) / n)
		box(x0 + 0.004, x1 - 0.004, y - 0.009, y + 0.009, z0 + 0.005, z1 - 0.012, _l.body, TOP | BOTTOM | FRONT)


func _levels(h: float) -> int:
	if _d.has("levels"):
		return int(_d.levels)
	return clampi(roundi(h / float(_opt("every", 0.34))), 1, 7)


## What stands on open shelves, for the eye: books, films, folded clothes, pantry goods.
func _stuff(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var kinds: Array = _opt("fill", [])
	if kinds.is_empty():
		return
	var n := _levels(y1 - y0)
	var h := (y1 - y0) / n
	for q in n:
		var y := y0 + h * q + (0.010 if q > 0 else T)
		var x := x0 + 0.014
		while x < x1 - 0.10:
			var kind: String = St.pick(rng, kinds)
			var w := minf(rng.randf_range(0.14, 0.55), x1 - 0.014 - x)
			var room := h - 0.035
			if kind != "" and w > 0.06:
				_goods(kind, x, x + w, y, room, z0, z1)
			x += w + (0.0 if rng.randf() < 0.5 else rng.randf_range(0.03, 0.20))


const GOODS := {"books": [K.BOOKS, 0.27, 0.25, 0.17], "paperbacks": [K.PAPERBACKS, 0.21, 0.20, 0.12], "cases": [K.CASES, 0.19, 0.20, 0.135],
	"pantry": [K.PANTRY, 0.26, 0.28, 0.16], "folded": [K.FOLDED, 0.30, 0.50, 0.30],
	"binders": [K.BINDERS, 0.31, 0.32, 0.27], "folders": [K.FOLDERS, 0.26, 0.27, 0.25], "magazines": [K.MAGAZINES, 0.28, 0.299, 0.10]}


func _goods(kind: String, x0: float, x1: float, y: float, room: float, z0: float, z1: float) -> void:
	if kind == "vase":
		thing("vase")
		var c := St.colour(St.pick(rng, ["powder", "coral", "white", "mustard", "teal", "copper", "gloss_white"]))
		var s := minf(room * 0.9, rng.randf_range(0.14, 0.28))
		turned((x0 + x1) * 0.5, lerpf(z0, z1, 0.55), [Vector2(0.20 * s, y), Vector2(0.34 * s, y + s * 0.3), Vector2(0.26 * s, y + s * 0.6),
			Vector2(0.12 * s, y + s * 0.8), Vector2(0.17 * s, y + s)], 10, c)
		done()
		return
	if kind == "box":
		thing("storage_box")
		var c := St.colour(St.pick(rng, ["wicker", "white", "grey_wicker", "navy", "raw_pine", "blush"]))
		soft(x0 + 0.01, minf(x1, x0 + 0.34), y, y + minf(room * 0.75, 0.2), z0 + 0.04, z1 - 0.03, 0.008, c)
		done()
		return
	if kind == "archive":
		# White cardboard boxes for files.
		var n := maxi(1, int((x1 - x0) / 0.33))
		var bw := minf((x1 - x0) / n, 0.34)
		for q in n:
			var a := x0 + bw * q + 0.004
			var b := x0 + bw * (q + 1) - 0.004
			var bh := minf(room, 0.27)
			var tint := Color(0.86, 0.85, 0.80, K.CARDBOARD / 255.0)
			thing("archive_box")
			box(a, b, y, y + bh, z0 + 0.01, z1 - 0.012, tint, LEFT | RIGHT | TOP | BACK)
			print_front(a, b, y, y + bh, z1 - 0.012, Color(0.8, 0.8, 0.8, K.ARCHIVE_BOX / 255.0))
			done()
		return
	if kind == "reams" or kind == "mail":
		# Paper lying flat: reams in their wrappers, or loose piles.
		var bw := 0.22 if kind == "reams" else minf(0.23, x1 - x0 - 0.01)
		var x := x0 + 0.005
		while x + bw <= x1 + 0.001:
			var many := rng.randi_range(1, maxi(1, int(room / 0.055))) if kind == "reams" else 1
			var front_z := minf(z1 - 0.015, z0 + 0.30)
			for q in many:
				var a := y + 0.052 * q
				var h := 0.051 if kind == "reams" else minf(rng.randf_range(0.01, 0.07), room)
				var c: Color = Color(0.90, 0.90, 0.87, K.PAPER_EDGES / 255.0)
				if kind == "reams" and rng.randf() < 0.75:
					c = Color(St.pick(rng, [Color(0.86, 0.88, 0.92), Color(0.30, 0.42, 0.62), Color(0.90, 0.90, 0.88), Color(0.44, 0.60, 0.44)]), K.PAINT / 255.0)
				thing("paper_ream" if kind == "reams" else "paper_pile")
				box(x, x + bw - 0.006, a, a + h, z0 + 0.02, front_z, c, SIDES | TOP)
				done()
			x += bw + 0.01
		return
	var g: Array = GOODS[kind]
	var h := minf(float(g[1]) * rng.randf_range(0.9, 1.08), room)
	var tall: float = g[2]
	var z := minf(z1 - 0.02, z0 + 0.03 + float(g[3]) + rng.randf_range(0.0, 0.03))
	var col := Color(0.8, 0.8, 0.8, int(g[0]) / 255.0)
	var s := shift
	var from := _b.v.size()
	shift = Vector2(rng.randf(), 0.0)
	quad(Vector3(x0, y, z), Vector3(x1, y, z), Vector3(x1, y + h, z), Vector3(x0, y + h, z), Vector3.BACK, col,
		Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, tall * 0.995), Vector2(x0, tall * 0.995))
	shift = s
	var end := Color(0.30, 0.27, 0.24, K.PAINT / 255.0)
	box(x0, x1, y, y + h * 0.93, z0 + 0.02, z - 0.001, end, LEFT | RIGHT | TOP)
	goods(kind, from, x0, x1)


## So many things of a kind are in the container made last, where they can't be seen one by one. See goods().
## parts: they are drawn in so many parts, each there as long as still(kind, 1000 + its number) says so.
func holds(kind: String, n: int, parts := 0) -> void:
	if containers.is_empty() or containers[-1].piece != made.size() - 1 or n <= 0:
		return
	if not containers[-1].has("goods"):
		containers[-1]["goods"] = []
	if sack != null:
		if not containers[-1].has("sold"):
			containers[-1]["sold"] = []
		containers[-1].sold.append(kind)
		var some := 0
		for q in n:
			some += 1 if sack.left(kind, q if parts == 0 else 1000 + q * parts / n) else 0
		n = some
		if n == 0:
			return
	containers[-1].goods.append({"k": kind, "n": n, "at": at, "x": [0.0, 1.0], "part": 0, "v": [0, 0]})


## Draws what a piece stands on; returns where its body starts.
func _feet(kind: String, height: float) -> float:
	var h := height
	var c: Color = _l.body
	var i := 0.035
	if _d.has("hang"):
		return 0.0
	match kind:
		"plinth":
			h = maxf(h, 0.07)
			box(0.012, _w - 0.012, 0, h, 0, _dp - 0.045, c.darkened(0.25), SIDES)
		"none":
			return height if height > 0.0 else 0.0
		"block":
			h = maxf(h, 0.09)
			for p in _corners(i):
				box(p.x - 0.028, p.x + 0.028, 0, h, p.y - 0.028, p.y + 0.028, c, SIDES, true)
		"splay":
			h = maxf(h, 0.15)
			for p in _corners(0.075):
				var out := Vector2(signf(p.x - _w * 0.5), signf(p.y - _dp * 0.5)) * 0.04
				post(Vector3(p.x + out.x, 0, p.y + out.y), Vector2(0.011, 0.011), Vector3(p.x, h, p.y), Vector2(0.021, 0.021), c.darkened(0.08))
		"bun":
			h = maxf(h, 0.075)
			for p in _corners(0.05):
				turned(p.x, p.y, [Vector2(0.022, 0), Vector2(0.040, h * 0.35), Vector2(0.040, h * 0.6), Vector2(0.024, h)], 8, c)
		"turned":
			h = maxf(h, 0.14)
			for p in _corners(0.045):
				turned(p.x, p.y, [Vector2(0.014, 0), Vector2(0.018, h * 0.2), Vector2(0.013, h * 0.35), Vector2(0.028, h * 0.7), Vector2(0.018, h * 0.85), Vector2(0.030, h)], 8, c)
		"bracket":
			h = maxf(h, 0.10)
			var a := minf(0.16, _w * 0.2)
			for x: float in [0.0, _w - a]:
				box(x, x + a, 0, h, _dp - 0.03, _dp, c, ALL)
			for x: float in [0.0, _w - 0.02]:
				box(x, x + 0.02, 0, h, _dp - 0.13, _dp, c, ALL)
				box(x, x + 0.02, 0, h, 0, 0.10, c, ALL)
			box(a, _w - a, h * 0.55, h, _dp - 0.025, _dp - 0.005, c, FRONT | BOTTOM)
		"hairpin":
			h = maxf(h, 0.18)
			for p in _corners(0.05):
				for s: float in [-0.035, 0.035]:
					rod(Vector3(p.x, 0, p.y), Vector3(p.x + s, h, p.y), 0.005, _l.metal, 5)
		"sled":
			h = maxf(h, 0.13)
			for x: float in [0.03, _w - 0.03]:
				box(x - 0.012, x + 0.012, 0, 0.024, 0.02, _dp - 0.02, St.BLACK_METAL)
				for z: float in [0.03, _dp - 0.03]:
					box(x - 0.012, x + 0.012, 0.024, h, z - 0.012, z + 0.012, St.BLACK_METAL, SIDES)
		"caster":
			h = maxf(h, 0.085)
			for p in _corners(0.06):
				inside(Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), Vector3(p.x - 0.013, 0.032, p.y)), func():
					turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.032, 0.026), Vector2(0.0, 0.026)], 10, Color(0.13, 0.13, 0.13, K.PLASTIC / 255.0)))
				box(p.x - 0.018, p.x + 0.018, 0.045, h, p.y - 0.014, p.y + 0.014, St.NICKEL, SIDES)
	return h


func _corners(i: float) -> Array[Vector2]:
	i = minf(i, minf(_w, _dp) * 0.3)
	return [Vector2(i, i), Vector2(_w - i, i), Vector2(_w - i, _dp - i), Vector2(i, _dp - i)]


func _basin(x: float, y: float, z: float, half: float, kind: String) -> void:
	var c := St.PORCELAIN if kind == "bath" else St.colour("stainless")
	var deep := _dp * 0.30
	if kind == "bath":
		turned(x, z, [Vector2(1.0, y), Vector2(1.0, y + 0.012), Vector2(0.92, y + 0.014), Vector2(0.80, y + 0.004), Vector2(0.0, y + 0.002)], 16, c, half, deep, 2.6)
	else:
		box(x - half, x + half, y, y + 0.006, z - deep, z + deep, c, SIDES | TOP)
		for s: float in [-0.5, 0.5]:
			var a := x + half * s
			front(a - half * 0.43, a + half * 0.43, y + 0.0061, y + 0.0062, z, c)
			print_top(a - half * 0.43, a + half * 0.43, z - deep * 0.86, z + deep * 0.86, y + 0.008, Color(0.20, 0.20, 0.21, K.BRUSHED / 255.0))
	detail(true)
	var tap := St.CHROME
	bar([Vector3(x, y, z - deep - 0.03), Vector3(x, y + (0.13 if kind == "bath" else 0.26), z - deep - 0.03), Vector3(x, y + (0.15 if kind == "bath" else 0.29), z - deep + 0.05),
		Vector3(x, y + (0.11 if kind == "bath" else 0.23), z - deep + 0.11)], 0.009, tap, 6)
	for s: float in [-0.07, 0.07]:
		rod(Vector3(x + s, y, z - deep - 0.03), Vector3(x + s, y + 0.045, z - deep - 0.03), 0.012, tap, 6)
	detail(false)


# ------------------------------------------------------------------ boxes with a lid

## Trunks, hope chests, toy boxes, coolers, chest freezers, storage benches and ottomans.
func _chest() -> void:
	var y0 := _feet(_opt("feet", "none"), float(_opt("foot", 0.0)))
	var lid: float = _opt("lid", 0.05)
	var h := _h - lid
	var c: Color = _l.body
	var r: float = _opt("r", 0.0)
	var skin: String = _opt("face", "flat")
	if r > 0.0:
		soft(0, _w, y0, h, 0, _dp, r, c)
	else:
		box(0, _w, y0, h, 0, _dp, c, ALL & ~TOP, false)
	match skin:
		"panels":
			for q in 3:
				var a := _w * q / 3.0
				var b := _w * (q + 1) / 3.0
				_ring(a + 0.05, b - 0.05, y0 + 0.06, h - 0.05, _dp + 0.0005, 0.018, _dp + 0.010, c)
				front(a + 0.068, b - 0.068, y0 + 0.078, h - 0.068, _dp + 0.010, c)
		"straps":
			for x: float in [_w * 0.18, _w * 0.82]:
				box(x - 0.022, x + 0.022, y0, h, _dp, _dp + 0.004, _l.metal, SIDES)
			for x: float in [0.0, _w]:
				box(x - 0.003, x + 0.003, y0, h, _dp - 0.03, _dp + 0.004, _l.metal, ALL)
		"slats":
			for q in 4:
				var y := lerpf(y0, h, (q + 0.5) / 4.0)
				box(-0.008, _w + 0.008, y - h * 0.09, y + h * 0.09, -0.004, _dp + 0.010, c.lightened(0.04 * (q % 2)), ALL)
		"ribs":
			for q in 3:
				var y := lerpf(y0, h, (q + 1) / 4.0)
				box(-0.004, _w + 0.004, y - 0.008, y + 0.008, 0, _dp + 0.006, c.darkened(0.12), SIDES | TOP | BOTTOM)
	# The lid.
	var top: Color = _l.top
	match String(_opt("top", "flat")):
		"dome":
			var pts := 5
			for q in pts:
				var a0 := PI * q / pts
				var a1 := PI * (q + 1) / pts
				var p := Vector2(_dp * 0.5 + cos(a0) * _dp * 0.5, h + sin(a0) * lid)
				var o := Vector2(_dp * 0.5 + cos(a1) * _dp * 0.5, h + sin(a1) * lid)
				var am := (a0 + a1) * 0.5
				quad(Vector3(0, p.y, p.x), Vector3(_w, p.y, p.x), Vector3(_w, o.y, o.x), Vector3(0, o.y, o.x), Vector3(0, sin(am), cos(am)), top,
					Vector2(0, a0 * _dp * 0.5), Vector2(_w, a0 * _dp * 0.5), Vector2(_w, a1 * _dp * 0.5), Vector2(0, a1 * _dp * 0.5))
				for x: float in [0.0, _w]:
					quad(Vector3(x, h, p.x), Vector3(x, p.y, p.x), Vector3(x, o.y, o.x), Vector3(x, h, o.x), Vector3.RIGHT if x > 0.0 else Vector3.LEFT, top,
						Vector2(p.x, 0), Vector2(p.x, p.y - h), Vector2(o.x, o.y - h), Vector2(o.x, 0))
			for x: float in [_w * 0.18, _w * 0.82]:
				for q in pts:
					var a0 := PI * q / pts
					var a1 := PI * (q + 1) / pts
					var am := (a0 + a1) * 0.5
					var k := 0.503
					quad(Vector3(x - 0.022, h + sin(a0) * lid * 1.03, _dp * 0.5 + cos(a0) * _dp * k), Vector3(x + 0.022, h + sin(a0) * lid * 1.03, _dp * 0.5 + cos(a0) * _dp * k),
						Vector3(x + 0.022, h + sin(a1) * lid * 1.03, _dp * 0.5 + cos(a1) * _dp * k), Vector3(x - 0.022, h + sin(a1) * lid * 1.03, _dp * 0.5 + cos(a1) * _dp * k),
						Vector3(0, sin(am), cos(am)), _l.metal, Vector2.ZERO, Vector2(0.04, 0), Vector2(0.04, 0.1), Vector2(0, 0.1))
		"cushion":
			var cloth: Color = _opt("cushion", _cloth())
			if _opt("seat", false):
				cloth = _l.cloth
			box(0, _w, h, h + 0.018, 0, _dp, c)
			soft(-0.004, _w + 0.004, h + 0.018, _h, 0, _dp + 0.004, minf(0.04, lid * 0.4), cloth)
		"soft":
			soft(-0.006, _w + 0.006, h, _h, 0, _dp + 0.008, maxf(r, 0.012), _opt("lid_col", top))
		_:
			var ov := 0.012
			soft(-ov, _w + ov, h, _h, 0, _dp + ov, 0.006, top)
	if _opt("latch", true):
		detail(true)
		box(_w * 0.5 - 0.025, _w * 0.5 + 0.025, h - 0.035, h + minf(lid * 0.6, 0.03), _dp + 0.010, _dp + 0.018, _l.metal, SIDES | TOP | BOTTOM)
		detail(false)
	if _opt("handles", false):
		detail(true)
		for s in 2:
			var x := 0.0 if s == 0 else _w
			var o := -0.03 if s == 0 else 0.03
			bar([Vector3(x, h * 0.72, _dp * 0.36), Vector3(x + o, h * 0.70, _dp * 0.38), Vector3(x + o, h * 0.70, _dp * 0.62), Vector3(x, h * 0.72, _dp * 0.64)], 0.007, _l.metal, 5)
		detail(false)
	if _d.has("back"):
		# A bench: a back and arms.
		var b: float = _d.back
		soft(0, _w, _h, _h + b, 0, 0.03, 0.006, c)
		for x: float in [0.0, _w - 0.035]:
			box(x, x + 0.035, _h - lid, _h + b * 0.5, 0, _dp, c)


func _cloth() -> Color:
	return Color(St.pick(rng, FABRIC_COLOURS), int(St.pick(rng, [K.CLOTH, K.TWEED, K.STRIPED, K.PLAID, K.FLOWERS, K.DAMASK, K.CORDUROY, K.VELVET, K.LEATHER, K.TUFTED])) / 255.0)


const FABRIC_COLOURS := [Color(0.36, 0.42, 0.52), Color(0.55, 0.35, 0.30), Color(0.42, 0.48, 0.38), Color(0.62, 0.57, 0.48), Color(0.32, 0.32, 0.35),
	Color(0.63, 0.50, 0.34), Color(0.36, 0.24, 0.18), Color(0.72, 0.68, 0.60), Color(0.24, 0.36, 0.37), Color(0.52, 0.22, 0.24), Color(0.74, 0.62, 0.36),
	Color(0.48, 0.42, 0.54), Color(0.80, 0.77, 0.71), Color(0.26, 0.30, 0.42), Color(0.68, 0.52, 0.50), Color(0.44, 0.38, 0.32)]


## Moving boxes and plain cartons, one or a stack.
func _carton() -> void:
	var n: int = _opt("stack", 1)
	var h := _h / n
	for q in n:
		var y := h * q
		var tint := Color(rng.randf_range(0.60, 0.72), rng.randf_range(0.47, 0.55), rng.randf_range(0.32, 0.38), K.CARDBOARD / 255.0)
		var i := 0.0 if q == 0 else rng.randf_range(0.0, 0.035)
		var a := i
		var b := _w - rng.randf_range(0.0, 0.03) * q
		var z0 := i * 0.5
		var z1 := _dp - i
		var last := q == n - 1
		box(a, b, y, y + h - 0.004, z0, z1, tint, LEFT | RIGHT | BACK | BOTTOM | (0 if last else TOP))
		if rng.randf() < 0.6:
			print_front(a, b, y, y + h - 0.004, z1, Color(tint, K.CARTON / 255.0))
		else:
			front(a, b, y, y + h - 0.004, z1, tint)
		if last:
			var m := (z0 + z1) * 0.5
			var t := y + h - 0.004
			flat(a, b, z0, m, t, tint)
			flat(a, b, m, z1, t + 0.0005, tint.lightened(0.02))


## Plastic boxes with a lid.
func _tote() -> void:
	var c: Color = _l.body
	var cap: Color = _l.front
	var lid := 0.035
	var h := _h - lid
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, 0.0), Vector2(0.88, 0.0), Vector2(0.96, h - 0.03), Vector2(1.0, h - 0.03), Vector2(1.0, h)], 20, c, _w * 0.5, _dp * 0.5, 7.0)
	turned(_w * 0.5, _dp * 0.5, [Vector2(1.01, h), Vector2(1.01, h + lid * 0.6), Vector2(0.95, h + lid * 0.6), Vector2(0.92, _h), Vector2(0.0, _h)], 20, cap, _w * 0.5, _dp * 0.5, 7.0)
	detail(true)
	for s in 2:
		var x := 0.0 if s == 0 else _w
		soft(x - 0.018, x + 0.018, h - 0.07, h - 0.01, _dp * 0.36, _dp * 0.64, 0.006, cap)
	detail(false)


## Open crates of slats, or milk crates.
func _crate() -> void:
	var c: Color = _l.body
	if _opt("milk", false):
		var m := Color(c, K.MESH / 255.0).lightened(0.1)
		soft(0, _w, 0, 0.04, 0, _dp, 0.01, c)
		box(0.004, _w - 0.004, 0.04, _h - 0.05, 0.004, _dp - 0.004, m, SIDES)
		for z: float in [0.0, _dp - 0.02]:
			box(0, _w, _h - 0.05, _h, z, z + 0.02, c)
		for x: float in [0.0, _w - 0.02]:
			box(x, x + 0.02, _h - 0.05, _h, 0, _dp, c)
		for p in _corners(0.015):
			box(p.x - 0.015, p.x + 0.015, 0, _h, p.y - 0.015, p.y + 0.015, c, SIDES)
		return
	var n := 3
	flat(0, _w, 0, _dp, 0.012, c)
	for q in n:
		var y0 := _h * q / n + 0.004
		var y1 := _h * (q + 1) / n - 0.012
		for z: float in [0.0, _dp - 0.012]:
			box(0, _w, y0, y1, z, z + 0.012, c.lightened(0.03 * (q % 2)))
		for x: float in [0.0, _w - 0.014]:
			box(x, x + 0.014, y0, y1, 0.012, _dp - 0.012, c)
	for p in _corners(0.03):
		box(p.x - 0.014, p.x + 0.014, 0, _h - 0.012, p.y - 0.014, p.y + 0.014, c.darkened(0.1), SIDES, true)


func _suitcase() -> void:
	var c: Color = _l.body
	var r := 0.045 if _opt("hard", true) else 0.02
	var y0 := 0.035
	var m := _dp * 0.55
	soft(0, _w, y0, _h, 0, m, r, c)
	soft(0, _w, y0, _h, m, _dp, r, c)
	if _opt("hard", true):
		for q in 4:
			var x := _w * (q + 1) / 5.0
			box(x - 0.008, x + 0.008, y0 + 0.06, _h - 0.06, _dp - 0.001, _dp + 0.005, c.darkened(0.08), SIDES | TOP | BOTTOM)
	else:
		for x: float in [_w * 0.25, _w * 0.75]:
			box(x - 0.018, x + 0.018, y0 + 0.01, _h - 0.01, _dp, _dp + 0.004, St.TAN_LEATHER, SIDES | TOP)
	detail(true)
	bar([Vector3(_w * 0.36, _h, m * 0.7), Vector3(_w * 0.38, _h + 0.035, m * 0.7), Vector3(_w * 0.62, _h + 0.035, m * 0.7), Vector3(_w * 0.64, _h, m * 0.7)], 0.008, St.BLACK_METAL, 5)
	for p in _corners(0.05):
		box(p.x - 0.015, p.x + 0.015, 0, y0 + 0.01, p.y - 0.018, p.y + 0.018, Color(0.1, 0.1, 0.1, K.PLASTIC / 255.0))
	detail(false)


# ------------------------------------------------------------------ bins and baskets

## Round or square bins, from the profile of the design: [[radius 0..1, height 0..1], ...].
func _bin() -> void:
	var c: Color = _l.body
	var power: float = _opt("square", 2.0)
	var sides := 16 if power <= 2.0 else 20
	var lid: String = _opt("lid_kind", "open")
	var top := _h
	match lid:
		"step", "flat": top = _h - 0.035
		"swing": top = _h * 0.80
		"dome": top = _h * 0.88
		"can": top = _h - 0.07
	var profile := []
	for p: Array in _opt("profile", [[0.80, 0.0], [1.0, 1.0]]):
		profile.append(Vector2(p[0], float(p[1]) * top))
	profile.push_front(Vector2(0.0, 0.004))
	var rx := _w * 0.5
	var rz := _dp * 0.5
	turned(rx, rz, profile, sides, c, rx, rz, power)
	var r1: float = profile[-1].x
	if lid == "open" or lid == "weave":
		# A rim, and a bag folded over it.
		turned(rx, rz, [Vector2(r1, top - 0.02), Vector2(r1 * 1.03, top - 0.018), Vector2(r1 * 1.03, top), Vector2(r1 * 0.98, top)], sides, c.lightened(0.05), rx, rz, power)
		if _opt("bag", false):
			var bag := Color(0.88, 0.88, 0.88, K.PLASTIC / 255.0) if rng.randf() < 0.5 else Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0)
			turned(rx, rz, [Vector2(r1 * 1.05, top - 0.07), Vector2(r1 * 1.05, top + 0.004), Vector2(r1 * 0.96, top + 0.004), Vector2(r1 * 0.86, top - 0.12), Vector2(r1 * 0.5, top - 0.16), Vector2(0.0, top - 0.17)], sides, bag, rx, rz, power)
		else:
			turned(rx, rz, [Vector2(r1 * 0.86, top * 0.25), Vector2(0.0, top * 0.25)], sides, c.darkened(0.6), rx, rz, power)
	else:
		var cap: Color = _opt("cap", _l.front)
		if cap.a <= 0.0:
			cap = c
		match lid:
			"step", "flat":
				turned(rx, rz, [Vector2(1.01, top), Vector2(1.01, top + 0.018), Vector2(0.90, _h), Vector2(0.0, _h)], sides, cap, rx * r1, rz * r1, power)
				if lid == "step":
					detail(true)
					box(rx - 0.05, rx + 0.05, 0.012, 0.028, _dp - 0.02, _dp + 0.045, St.BLACK_METAL)
					detail(false)
			"swing":
				turned(rx, rz, [Vector2(1.02, top - 0.02), Vector2(1.02, top + 0.02), Vector2(0.94, top + 0.03)], sides, cap, rx * r1, rz * r1, power)
				turned(rx, rz, [Vector2(0.92, top + 0.02), Vector2(0.80, _h - 0.03), Vector2(0.45, _h), Vector2(0.0, _h)], sides, cap, rx * r1, rz * r1, power)
			"dome":
				turned(rx, rz, [Vector2(1.03, top - 0.02), Vector2(1.03, top + 0.01), Vector2(0.92, lerpf(top, _h, 0.55)), Vector2(0.5, lerpf(top, _h, 0.92)), Vector2(0.0, _h)], sides, cap, rx * r1, rz * r1, power)
			"can":
				turned(rx, rz, [Vector2(1.04, top - 0.02), Vector2(1.04, top + 0.012), Vector2(0.80, top + 0.030), Vector2(0.0, top + 0.045)], 16, Color(c, K.GALVANIZED / 255.0), rx * r1, rz * r1)
				bar([Vector3(rx - 0.06, top + 0.03, rz), Vector3(rx - 0.05, _h, rz), Vector3(rx + 0.05, _h, rz), Vector3(rx + 0.06, top + 0.03, rz)], 0.006, St.NICKEL, 5)
	if _opt("handles", false):
		detail(true)
		for s in 2:
			var x := rx - rx * r1 if s == 0 else rx + rx * r1
			var o := -0.03 if s == 0 else 0.03
			bar([Vector3(x, top * 0.80, rz - 0.06), Vector3(x + o, top * 0.79, rz - 0.05), Vector3(x + o, top * 0.79, rz + 0.05), Vector3(x, top * 0.80, rz + 0.06)], 0.006, St.NICKEL, 5)
		detail(false)
	if _opt("bail", false):
		detail(true)
		var pts := []
		for k in 9:
			var a := PI * k / 8.0
			pts.append(Vector3(rx + cos(a) * rx * r1, top - 0.03 - sin(a) * 0.05, rz + sin(a) * rz * r1 * 1.05))
		bar(pts, 0.003, St.NICKEL, 4)
		detail(false)


## The big carts you wheel to the curb.
func _wheelie() -> void:
	var c: Color = _l.body
	var cap: Color = _l.front if _opt("two_tone", false) else c.darkened(0.04)
	var h := _h - 0.06
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(0.0, 0.03), Vector2(0.76, 0.03), Vector2(0.98, h - 0.05), Vector2(1.0, h - 0.05), Vector2(1.0, h)], 20, c, x, z, 6.0)
	turned(x, z, [Vector2(1.03, h), Vector2(1.03, h + 0.02), Vector2(0.85, _h - 0.01), Vector2(0.0, _h)], 20, cap, x, z, 6.0)
	rod(Vector3(_w * 0.12, h - 0.02, -0.035), Vector3(_w * 0.88, h - 0.02, -0.035), 0.013, c, 6)
	for wx: float in [0.02, _w - 0.06]:
		inside(Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), Vector3(wx, 0.10, 0.10)), func():
			turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.045), Vector2(0.0, 0.045)], 14, Color(0.10, 0.10, 0.10, K.PEBBLED / 255.0)))
	if _d.has("mark"):
		detail(true)
		box(_w * 0.36, _w * 0.64, h * 0.62, h * 0.78, _dp * 0.96, _dp * 0.965, Color(0.92, 0.92, 0.90, K.PLASTIC / 255.0), FRONT)
		detail(false)


# ------------------------------------------------------------------ appliances

func _long_pull(x: float, y0: float, y1: float, z: float) -> void:
	detail(true)
	var m: Color = St.NICKEL if _l.body.v > 0.3 else St.colour("stainless")
	if _opt("old", false):
		soft(x - 0.02, x + 0.02, (y0 + y1) * 0.5 - 0.09, (y0 + y1) * 0.5 + 0.09, z, z + 0.035, 0.012, St.CHROME)
	else:
		rod(Vector3(x, y0, z + 0.035), Vector3(x, y1, z + 0.035), 0.010, m, 8)
		for y: float in [y0 + 0.03, y1 - 0.03]:
			rod(Vector3(x, y, z), Vector3(x, y, z + 0.035), 0.007, m, 5)
	detail(false)


func _wide_pull(x0: float, x1: float, y: float, z: float) -> void:
	detail(true)
	rod(Vector3(x0, y, z + 0.035), Vector3(x1, y, z + 0.035), 0.010, St.NICKEL, 8)
	for x: float in [x0 + 0.04, x1 - 0.04]:
		rod(Vector3(x, y, z), Vector3(x, y, z + 0.035), 0.007, St.NICKEL, 5)
	detail(false)


## The door of one compartment of a refrigerator, or a pair of them.
func _cold(x0: float, x1: float, y0: float, y1: float, left: bool, handle_low: bool, pair := false) -> void:
	var z := _dp - 0.07
	box(x0 + 0.012, x1 - 0.012, y0 + 0.012, y1 - 0.012, z, z + 0.006, Color(0.55, 0.56, 0.57, K.PLASTIC / 255.0), LEFT | RIGHT | TOP | BOTTOM)
	var doors := [[x0, x1, left]] if not pair else [[x0, (x0 + x1) * 0.5 - 0.002, true], [(x0 + x1) * 0.5 + 0.002, x1, false]]
	for d: Array in doors:
		var a: float = d[0]
		var b: float = d[1]
		soft(a, b, y0 + 0.003, y1 - 0.003, z + 0.006, _dp, float(_opt("r", 0.010)), _l.body)
		var hx := b - 0.045 if d[2] else a + 0.045
		var span := minf(0.55, (y1 - y0) * 0.6)
		if handle_low:
			_long_pull(hx, y0 + 0.05, y0 + 0.05 + span, _dp)
		else:
			_long_pull(hx, y1 - 0.05 - span, y1 - 0.05, _dp)


func _fridge() -> void:
	var c: Color = _l.body
	var z := _dp - 0.07
	var y0 := 0.05
	var shell := c if c.v < 0.35 or _opt("old", false) or int(roundf(c.a * 255.0)) == K.ENAMEL else Color(0.34, 0.34, 0.35, K.STEEL / 255.0)
	box(0.02, _w - 0.02, 0, y0, 0.02, z - 0.03, Color(0.12, 0.12, 0.12, K.PLASTIC / 255.0), SIDES)
	box(0, _w, y0, _h, 0, z, shell, ALL & ~FRONT)
	var kind: String = _d.type
	match kind:
		"top":
			var m := _h * 0.70
			_container("refrigerator", 0.75, AABB(Vector3.ZERO, Vector3(_w, m, _dp)))
			_cold(0, _w, y0, m, false, false)
			_container("freezer", 0.25, AABB(Vector3(0, m, 0), Vector3(_w, _h - m, _dp)))
			_cold(0, _w, m, _h, false, true)
		"bottom", "french":
			var m := _h * 0.36
			_container("refrigerator", 0.72, AABB(Vector3(0, m, 0), Vector3(_w, _h - m, _dp)))
			_cold(0, _w, m, _h, false, true, kind == "french")
			_container("freezer", 0.28, AABB(Vector3.ZERO, Vector3(_w, m, _dp)))
			soft(0, _w, y0 + 0.003, m - 0.003, z + 0.006, _dp, 0.010, c)
			_wide_pull(_w * 0.12, _w * 0.88, m - 0.07, _dp)
		"side":
			var m := _w * 0.42
			_container("freezer", 0.38, AABB(Vector3.ZERO, Vector3(m, _h, _dp)))
			_cold(0, m, y0, _h, true, false)
			_container("refrigerator", 0.62, AABB(Vector3(m, 0, 0), Vector3(_w - m, _h, _dp)))
			_cold(m, _w, y0, _h, false, false)
			detail(true)
			soft(m * 0.28, m * 0.76, _h * 0.52, _h * 0.72, _dp - 0.002, _dp + 0.004, 0.003, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0))
			detail(false)
		_:
			_cold(0, _w, y0, _h, rng.randf() < 0.3, _h > 1.2)
			if _opt("glass", false):
				front(_w * 0.10, _w * 0.90, _h * 0.12, _h * 0.90, _dp + 0.001, Color(0.12, 0.16, 0.18, K.ENAMEL / 255.0))
	if _opt("magnets", true) and _h > 1.4 and kind in ["top", "one"] and rng.randf() < 0.6:
		# Notes and drawings on the door.
		detail(true)
		var x := _w * rng.randf_range(0.25, 0.4)
		var y := _h * (0.42 if kind == "top" else 0.66)
		var s := rng.randf_range(0.18, 0.26)
		print_front(x, x + s, y, y + s, _dp + 0.0015, Color(0.8, 0.8, 0.8, int(St.pick(rng, [K.DRAWING, K.FAMILY, K.MAP])) / 255.0))
		detail(false)


func _stove() -> void:
	var c: Color = _l.body
	var z := _dp - 0.045
	var top := _h
	var drawer := 0.20
	box(0, _w, 0.02, top - 0.03, 0, z, c, LEFT | RIGHT | BACK)
	box(0.02, _w - 0.02, 0, 0.05, 0.02, z - 0.02, Color(0.10, 0.10, 0.10, K.PLASTIC / 255.0), SIDES)
	soft(0, _w, top - 0.035, top, 0, _dp + 0.005, 0.006, c)
	var glass: bool = _opt("glass", false)
	var hob := Color(c, K.STOVETOP / 255.0) if not glass else Color(1, 1, 1, K.GLASS_TOP / 255.0)
	if _opt("gas", false):
		flat(0.03, _w - 0.03, 0.09, _dp - 0.05, top + 0.001, Color(0.13, 0.13, 0.14, K.ENAMEL / 255.0))
		for p: Vector2 in [Vector2(0.28, 0.32), Vector2(0.72, 0.32), Vector2(0.28, 0.72), Vector2(0.72, 0.72)]:
			var x := _w * p.x
			var y := lerpf(0.09, _dp - 0.05, p.y)
			turned(x, y, [Vector2(0.045, top + 0.001), Vector2(0.040, top + 0.014), Vector2(0.0, top + 0.016)], 10, Color(0.20, 0.20, 0.21, K.STEEL / 255.0))
			for q in 2:
				var d := Vector3(0.11, 0, 0) if q == 0 else Vector3(0, 0, 0.10)
				var o := Vector3(x, top + 0.028, y)
				detail(true)
				rod(o - d, o + d, 0.006, St.BLACK_METAL, 4)
				detail(false)
	else:
		print_top(0.02, _w - 0.02, 0.07, _dp - 0.03, top + 0.0015, hob)
	# Back panel with the dials.
	var b: float = _opt("panel", 0.17)
	if b > 0.0:
		soft(0, _w, top, top + b, 0, 0.06, 0.008, c)
		print_front(_w * 0.04, _w * 0.96, top + b * 0.12, top + b * 0.92, 0.0605, Color(c, K.CONTROLS / 255.0))
	else:
		print_front(_w * 0.03, _w * 0.97, top - 0.13, top - 0.04, z + 0.001, Color(c, K.CONTROLS / 255.0))
	# The oven, and a drawer for pans under it.
	var y0 := drawer + 0.01
	var y1 := top - (0.05 if b > 0.0 else 0.14)
	front(0, _w, 0.05, top - 0.03, z, c.darkened(0.25))
	front(0, _w, y1, top - 0.03, z + 0.0005, c)
	soft(0.004, _w - 0.004, y0, y1, z + 0.002, _dp, 0.008, c)
	front(_w * 0.16, _w * 0.84, y0 + (y1 - y0) * 0.22, y0 + (y1 - y0) * 0.70, _dp + 0.001, Color(0.05, 0.05, 0.06, K.ENAMEL / 255.0))
	_wide_pull(_w * 0.08, _w * 0.92, y1 - 0.055, _dp)
	soft(0.004, _w - 0.004, 0.055, drawer, z + 0.002, _dp, 0.008, c)
	_on_the_stove(top + (0.034 if _opt("gas", false) else 0.003))


## What was left on the burners. (With dice of its own, so that all that comes after stays as it was.)
func _on_the_stove(y: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([rng.state, "stove"])
	var spots := [Vector2(0.28, 0.32), Vector2(0.72, 0.74), Vector2(0.72, 0.32), Vector2(0.28, 0.74)]
	var from := dice.randi() % 4
	for q in [0, 0, 1, 1, 1, 2][dice.randi() % 6]:
		var id: String = ["pot", "saucepan", "kettle", "cast_skillet", "frying_pan", "dutch_oven"][dice.randi() % 6]
		var p: Vector2 = spots[(from + q) % 4]
		thing(id)
		inside(Transform3D(Basis(Vector3.UP, dice.randf_range(-2.2, -0.9)), Vector3(_w * p.x, y, lerpf(0.09, _dp - 0.05, p.y))), func(): _cookware(id, 0))
		done()


func _dishwasher() -> void:
	var c: Color = _l.body
	var z := _dp - 0.045
	box(0, _w, 0.09, _h, 0, z, Color(0.45, 0.46, 0.47, K.STEEL / 255.0), ALL & ~FRONT)
	box(0.01, _w - 0.01, 0, 0.09, 0, z - 0.04, Color(0.10, 0.10, 0.10, K.PLASTIC / 255.0), SIDES)
	soft(0.003, _w - 0.003, 0.095, _h - 0.004, z + 0.002, _dp, 0.008, c)
	box(0.003, _w - 0.003, _h - 0.10, _h - 0.095, _dp, _dp + 0.002, c.darkened(0.3), FRONT)
	_wide_pull(_w * 0.1, _w * 0.9, _h - 0.13, _dp)
	if _opt("top", true):
		soft(-0.002, _w + 0.002, _h, _h + 0.001, 0, _dp, 0.0005, c)


## Over a row of kitchen cabinets, with a low splash board.
func _worktop() -> void:
	var c: Color = _l.top
	soft(0, _w, 0, _h, 0, _dp, 0.008, c)
	box(0, _w, _h, _h + 0.10, 0, 0.018, c, FRONT | TOP | LEFT | RIGHT)


## Washers and dryers.
func _washer() -> void:
	var c: Color = _l.body
	var n: int = _opt("stack", 1)
	var h := _h / n
	for q in n:
		var y0 := h * q
		if n > 1:
			_container(["washer", "dryer"][q], 0.5, AABB(Vector3(0, y0, 0), Vector3(_w, h, _dp)))
		if _opt("top_load", false):
			box(0, _w, y0 + 0.02, h - 0.03, 0, _dp, c, SIDES)
			soft(0, _w, h - 0.03, h, 0, _dp, 0.012, c)
			soft(0, _w, h, h + 0.15, 0, 0.13, 0.015, c)
			print_front(0.04, _w - 0.04, h + 0.02, h + 0.13, 0.1305, Color(c, K.CONTROLS / 255.0))
			soft(_w * 0.09, _w * 0.91, h + 0.002, h + 0.020, 0.15, _dp - 0.02, 0.008, c.lightened(0.02))
			continue
		soft(0, _w, y0 + 0.005, y0 + h - 0.002, 0, _dp, 0.012, c)
		print_front(0.02, _w - 0.02, y0 + h - 0.13, y0 + h - 0.025, _dp + 0.001, Color(c, K.CONTROLS / 255.0))
		var cy := y0 + h * 0.46
		var r := minf(_w * 0.33, h * 0.30)
		var chrome := St.CHROME if rng.randf() < 0.6 else c.darkened(0.15)
		turned_out(_w * 0.5, cy, _dp, [Vector2(r * 1.06, 0.0), Vector2(r * 1.06, 0.026), Vector2(r * 0.94, 0.038), Vector2(r * 0.76, 0.034)], 20, chrome)
		turned_out(_w * 0.5, cy, _dp, [Vector2(r * 0.77, 0.032), Vector2(r * 0.5, 0.044), Vector2(0.0, 0.050)], 16, Color(0.11, 0.15, 0.18, K.ENAMEL / 255.0))


## Microwaves and toaster ovens.
func _oven_box() -> void:
	var c: Color = _l.body
	var z := _dp - 0.03
	box(0, _w, 0.012, _h, 0, z, c, ALL & ~FRONT)
	for p in _corners(0.03):
		box(p.x - 0.01, p.x + 0.01, 0, 0.012, p.y - 0.01, p.y + 0.01, Color(0.1, 0.1, 0.1, K.PLASTIC / 255.0), SIDES)
	var m := _w * 0.76
	soft(m + 0.002, _w, 0.012, _h, z, _dp, 0.006, c)
	for q in 4:
		for o in 3:
			var x := lerpf(m + 0.03, _w - 0.02, o / 2.4)
			var y := lerpf(0.05, _h * 0.62, q / 3.0)
			box(x - 0.009, x + 0.009, y - 0.008, y + 0.008, _dp, _dp + 0.0015, Color(0.72, 0.72, 0.73, K.PLASTIC / 255.0), FRONT)
	box(m + 0.02, _w - 0.015, _h * 0.76, _h * 0.90, _dp, _dp + 0.0015, Color(0.06, 0.16, 0.13, K.PLASTIC / 255.0), FRONT)
	soft(0, m, 0.012, _h, z + 0.001, _dp, 0.006, c)
	front(0.03, m - 0.045, 0.045, _h - 0.035, _dp + 0.001, Color(0.06, 0.06, 0.07, K.ENAMEL / 255.0))
	detail(true)
	if _opt("toaster", false):
		rod(Vector3(0.05, _h - 0.03, _dp + 0.022), Vector3(m - 0.05, _h - 0.03, _dp + 0.022), 0.006, St.CHROME, 6)
	else:
		rod(Vector3(m - 0.022, 0.05, _dp + 0.018), Vector3(m - 0.022, _h - 0.04, _dp + 0.018), 0.006, St.CHROME, 6)
	detail(false)


# ------------------------------------------------------------------ open racks

## Posts and shelves: garage shelving, baker's racks, carts, ladder shelves, wire racks.
func _rack() -> void:
	var levels: int = _opt("levels", 4)
	var post_: String = _opt("post", "square")
	var plate: Color = _l.top if _opt("wood", false) else _l.body
	if _d.has("shelf"):
		plate = St.colour(_d.shelf)
	var frame: Color = _l.body
	var y0 := _feet("caster" if _opt("wheels", false) else "none", 0.0)
	var lean: float = _opt("lean", 0.0)
	var i := 0.018
	for p in _corners(i):
		var z := p.y
		if lean > 0.0 and z > _dp * 0.5:
			post(Vector3(p.x, y0, z), Vector2(0.014, 0.014), Vector3(p.x, _h, i + 0.05), Vector2(0.012, 0.012), frame)
			continue
		match post_:
			"round": rod(Vector3(p.x, y0, z), Vector3(p.x, _h, z), 0.013, frame, 8)
			"beam": box(p.x - 0.019, p.x + 0.019, y0, _h, z - 0.036 if z < _dp * 0.5 else z - 0.036, z + 0.036, frame, SIDES | TOP, true)
			_: box(p.x - 0.014, p.x + 0.014, y0, _h, z - 0.014, z + 0.014, frame, SIDES | TOP, true)
	for q in levels:
		var y := lerpf(y0 + float(_opt("low", 0.12)), _h - (0.0 if _opt("capped", true) else 0.25), float(q) / maxi(levels - 1, 1))
		var z1 := _dp if lean <= 0.0 else lerpf(_dp, i + 0.09, (y - y0) / (_h - y0))
		var th: float = _opt("thick", 0.022)
		box(0, _w, y - th, y, 0, z1, plate)
		if _opt("lip", false):
			for z: float in [0.0, z1 - 0.006]:
				box(0, _w, y, y + 0.03, z, z + 0.006, frame)
		if q < levels - 1 or not _opt("capped", true):
			var room := (_h - y0) / levels - 0.07
			if _d.has("fill"):
				var x := 0.03
				while x < _w - 0.14:
					var kind: String = St.pick(rng, _d.fill)
					var w := minf(rng.randf_range(0.16, 0.5), _w - 0.03 - x)
					if kind != "":
						_goods(kind, x, x + w, y, room, 0.01, z1)
					x += w + rng.randf_range(0.01, 0.12)
	if _opt("cross", false):
		var a := Vector3(i, y0 + 0.1, 0.004)
		var b := Vector3(_w - i, _h - 0.05, 0.004)
		rod(a, b, 0.005, frame, 4)
		rod(Vector3(b.x, a.y, a.z), Vector3(a.x, b.y, a.z), 0.005, frame, 4)
	if _d.has("rail"):
		var r: float = _d.rail
		bar([Vector3(i, _h, i), Vector3(i, _h + r, i), Vector3(_w - i, _h + r, i), Vector3(_w - i, _h, i)], 0.008, frame, 6)
	if _opt("handle", false):
		bar([Vector3(_w, _h - 0.08, _dp * 0.15), Vector3(_w + 0.07, _h - 0.05, _dp * 0.15), Vector3(_w + 0.07, _h - 0.05, _dp * 0.85), Vector3(_w, _h - 0.08, _dp * 0.85)], 0.010, _l.metal, 6)


## Shelves fixed to the wall.
func _wall_shelf() -> void:
	var n: int = _opt("levels", 2)
	var th := 0.025
	for q in n:
		var y := 0.0 if n == 1 else (_h - 0.26) * q / (n - 1)
		var x0 := 0.0
		var x1 := _w
		if _opt("stagger", false):
			x0 = _w * 0.25 * (q % 2)
			x1 = _w * (0.75 + 0.25 * (q % 2))
		soft(x0, x1, y, y + th, 0, _dp, 0.003, _l.body)
		detail(true)
		for x: float in [lerpf(x0, x1, 0.15), lerpf(x0, x1, 0.85)]:
			post(Vector3(x, y - 0.11, 0.008), Vector2(0.008, 0.008), Vector3(x, y, _dp * 0.8), Vector2(0.008, 0.008), _l.metal)
			box(x - 0.008, x + 0.008, y - 0.13, y, 0, 0.012, _l.metal, SIDES)
		detail(false)
		var x := x0 + 0.03
		while x < x1 - 0.12:
			var kind: String = St.pick(rng, _opt("fill", ["books", "vase", "box", "paperbacks", ""]))
			var w := minf(rng.randf_range(0.14, 0.36), x1 - 0.02 - x)
			if kind != "":
				_goods(kind, x, x + w, y + th, 0.27, 0.0, _dp)
			x += w + rng.randf_range(0.02, 0.10)


## A rail with clothes on it, over a shelf.
func _garment_rack() -> void:
	var c: Color = _l.body if _opt("wood", false) else _l.metal
	var y0 := _feet("caster", 0.0)
	for x: float in [0.02, _w - 0.02]:
		rod(Vector3(x, y0, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.014, c, 8)
		rod(Vector3(x, y0 + 0.02, 0.02), Vector3(x, y0 + 0.02, _dp - 0.02), 0.012, c, 6)
	rod(Vector3(0.0, _h - 0.02, _dp * 0.5), Vector3(_w, _h - 0.02, _dp * 0.5), 0.014, c, 8)
	box(0.02, _w - 0.02, y0 + 0.03, y0 + 0.05, 0.03, _dp - 0.03, _l.top)
	_clothes(0.08, _w - 0.08, _h - 0.02, _dp * 0.5, 1.05)


func _clothes(x0: float, x1: float, y: float, z: float, longest: float) -> void:
	var x := x0
	while x < x1:
		var c := Color(St.pick(rng, FABRIC_COLOURS), int(St.pick(rng, [K.CLOTH, K.CLOTH, K.STRIPED, K.PLAID, K.KNIT, K.CORDUROY, K.TWEED, K.FLOWERS])) / 255.0)
		var h := longest * rng.randf_range(0.62, 1.0)
		var w := rng.randf_range(0.022, 0.05)
		var half := rng.randf_range(0.19, 0.25)
		thing("coat" if h > 0.82 else "shirt")
		post(Vector3(x, y - h, z), Vector2(w * 0.5, half * 0.82), Vector3(x, y - 0.09, z), Vector2(w * 0.4, half), c)
		post(Vector3(x, y - 0.09, z), Vector2(w * 0.4, half), Vector3(x, y - 0.02, z), Vector2(0.006, 0.05), c)
		done()
		x += w + (rng.randf_range(0.004, 0.03) if rng.randf() < 0.85 else 0.14)


# ------------------------------------------------------------------ tables and desks

func _legs(kind: String, h: float, c: Color, i := 0.05) -> void:
	for p in _corners(i):
		match kind:
			"splay":
				var out := Vector2(signf(p.x - _w * 0.5), signf(p.y - _dp * 0.5)) * minf(0.05, i)
				post(Vector3(p.x + out.x, 0, p.y + out.y), Vector2(0.012, 0.012), Vector3(p.x, h, p.y), Vector2(0.023, 0.023), c)
			"turned":
				turned(p.x, p.y, [Vector2(0.020, 0), Vector2(0.026, h * 0.08), Vector2(0.018, h * 0.14), Vector2(0.034, h * 0.45), Vector2(0.022, h * 0.72), Vector2(0.034, h * 0.78), Vector2(0.034, h)], 8, c)
			"hairpin":
				for s: float in [-0.05, 0.05]:
					rod(Vector3(p.x, 0, p.y), Vector3(p.x + s, h, p.y), 0.006, _l.metal, 5)
			"sled", "metal":
				box(p.x - 0.017, p.x + 0.017, 0, h, p.y - 0.017, p.y + 0.017, St.BLACK_METAL, SIDES)
			_:
				post(Vector3(p.x, 0, p.y), Vector2(0.024, 0.024), Vector3(p.x, h, p.y), Vector2(0.032, 0.032), c)


func _leg_kind() -> String:
	return {"splay": "splay", "turned": "turned", "bun": "turned", "hairpin": "hairpin", "sled": "metal"}.get(_l.feet, "square")


## Dining, coffee, side and console tables, with a drawer or a shelf or neither.
func _table() -> void:
	var top := 0.032
	var c: Color = _l.body
	var round_: bool = _opt("round", false)
	var legs: String = _opt("legs", _leg_kind())
	if round_:
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.97, _h - top), Vector2(1.0, _h - top + 0.008), Vector2(1.0, _h - 0.006), Vector2(0.985, _h), Vector2(0.0, _h)], 24, _l.top, _w * 0.5, _dp * 0.5)
		if legs == "pedestal" or _opt("pedestal", false):
			turned(_w * 0.5, _dp * 0.5, [Vector2(0.09, 0.05), Vector2(0.06, _h * 0.2), Vector2(0.035, _h * 0.35), Vector2(0.055, _h * 0.6), Vector2(0.04, _h * 0.8), Vector2(0.10, _h - top)], 10, c)
			for q in 4:
				var a := TAU * (q + 0.5) / 4.0
				var d := Vector3(cos(a), 0, sin(a))
				rod(Vector3(_w * 0.5, 0.12, _dp * 0.5) + d * 0.04, Vector3(_w * 0.5, 0.02, _dp * 0.5) + d * minf(_w, _dp) * 0.32, 0.022, c, 6)
			return
		_legs(legs, _h - top, c, _w * 0.2)
	else:
		soft(0, _w, _h - top, _h, 0, _dp, _l.round, _l.top)
		_legs(legs, _h - top, c)
	var apron := 0.09 if not _d.has("lay") else float(_opt("deep", 0.13))
	if legs in ["hairpin"] and not _d.has("lay"):
		return
	if not round_:
		var y0 := _h - top - apron
		if _d.has("lay"):
			_table_drawers(0.03, _w - 0.03, y0, _h - top, 0.02, _dp - 0.03, String(_d.lay))
		else:
			box(0.05, _w - 0.05, y0, _h - top, 0.035, _dp - 0.035, c, SIDES | BOTTOM)
	if _opt("shelf", false):
		var y: float = _h * float(_opt("shelf_at", 0.28))
		box(0.04, _w - 0.04, y, y + 0.02, 0.04, _dp - 0.04, _l.top)
		if _d.has("fill"):
			var x := 0.08
			while x < _w - 0.3:
				var kind: String = St.pick(rng, _d.fill)
				if kind != "":
					_goods(kind, x, x + 0.22, y + 0.02, _h * 0.4, 0.05, _dp - 0.05)
				x += 0.3


func _table_drawers(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lay: String) -> void:
	box(x0, x1, y0, y1, z0, z1, _l.body, LEFT | RIGHT | BACK | BOTTOM)
	front(x0, x0 + T, y0, y1, z1, _l.body)
	front(x1 - T, x1, y0, y1, z1, _l.body)
	_rows(_parse(lay), x0 + T, x1 - T, y0, y1, z0, z1)


## Desks and workbenches: a top, and a cabinet under either side ("" for legs).
func _desk() -> void:
	var th: float = _opt("thick", 0.035)
	var c: Color = _l.body
	var top := _h - th
	var ov: float = minf(_l.ov, 0.02)
	soft(-ov, _w + ov, top, _h, 0, _dp + ov, _l.round, _l.top)
	var l: String = _opt("left", "")
	var r: String = _opt("right", "")
	var side_w: float = minf(_opt("ped", 0.40), _w * 0.42)
	var foot: float = _opt("foot", 0.06)
	for q in 2:
		var lay := l if q == 0 else r
		var x0 := 0.0 if q == 0 else _w - side_w
		if lay != "":
			box(x0 + 0.015, x0 + side_w - 0.015, 0, foot, 0.03, _dp - 0.06, c.darkened(0.3), SIDES)
			_carcass(x0, x0 + side_w, foot, top, 0.0, _dp - T - 0.01, lay)
		else:
			var x := 0.035 if q == 0 else _w - 0.035
			for z: float in [0.035, _dp - 0.045]:
				match _leg_kind() if not _opt("heavy", false) else "beam":
					"beam": box(x - 0.045, x + 0.045, 0, top, z - 0.035, z + 0.045, c, SIDES, true)
					"splay": post(Vector3(x, 0, z), Vector2(0.012, 0.012), Vector3(x, top, z), Vector2(0.024, 0.024), c)
					"turned": turned(x, z, [Vector2(0.018, 0), Vector2(0.03, top * 0.5), Vector2(0.02, top * 0.75), Vector2(0.034, top * 0.8), Vector2(0.034, top)], 8, c)
					"hairpin", "metal": box(x - 0.016, x + 0.016, 0, top, z - 0.016, z + 0.016, St.BLACK_METAL, SIDES)
					_: box(x - 0.025, x + 0.025, 0, top, z - 0.025, z + 0.025, c, SIDES, true)
	var a := side_w if l != "" else 0.07
	var b := _w - (side_w if r != "" else 0.07)
	if _d.has("mid"):
		_table_drawers(a, b, top - float(_opt("mid_h", 0.11)), top, 0.02, _dp - T - 0.01, String(_d.mid))
	# A panel across the back.
	if l != "" or r != "":
		box(a, b, top - 0.40, top, 0.02, 0.035, c, FRONT | BACK | BOTTOM)
	if _opt("under", false):
		box(0.03, _w - 0.03, 0.16, 0.185, 0.04, _dp - 0.05, _l.top)
	if _d.has("up"):
		var up: Dictionary = _d.up
		var h2: float = up.h
		var z1: float = _dp * float(up.get("d", 0.4))
		var y1 := _h + float(up.get("gap", 0.0))
		if y1 > _h:
			box(0, T, _h, y1, 0, z1, c, ALL, true)
			box(_w - T, _w, _h, y1, 0, z1, c, ALL, true)
		_carcass(0, _w, y1, _h + h2, 0, z1 - T, String(up.lay))
		_cornice(0, _w, _h + h2, z1)
	if _opt("roll", false):
		# The curved front of a rolltop.
		var r2 := 0.36
		for q in 7:
			var a0 := PI * 0.5 * q / 7.0
			var a1 := PI * 0.5 * (q + 1) / 7.0
			var z := _dp * 0.42
			var am := (a0 + a1) * 0.5
			quad(Vector3(0.02, _h + sin(a0) * r2, z + cos(a0) * _dp * 0.5), Vector3(_w - 0.02, _h + sin(a0) * r2, z + cos(a0) * _dp * 0.5),
				Vector3(_w - 0.02, _h + sin(a1) * r2, z + cos(a1) * _dp * 0.5), Vector3(0.02, _h + sin(a1) * r2, z + cos(a1) * _dp * 0.5),
				Vector3(0, sin(am), cos(am)), Color(_l.front, K.LOUVER / 255.0), Vector2(0, a0 * r2), Vector2(_w, a0 * r2), Vector2(_w, a1 * r2), Vector2(0, a1 * r2))
		box(0, _w, _h + r2, _h + r2 + 0.022, 0, _dp * 0.46, _l.top)
		for x: float in [0.0, _w - 0.022]:
			box(x, x + 0.022, _h, _h + r2, 0, _dp * 0.44, c, ALL, true)
			post(Vector3(x + 0.011, _h, _dp * 0.66), Vector2(0.011, _dp * 0.24), Vector3(x + 0.011, _h + r2 * 0.75, _dp * 0.55), Vector2(0.011, _dp * 0.12), c)
		front(0.02, _w - 0.02, _h, _h + r2, 0.02, c.darkened(0.2))
	if _d.has("mirror"):
		_mirror_on_top(float(_d.mirror))
	if _opt("pegs", false):
		_pegboard(_h, 0.75)
	if _opt("vise", false):
		detail(true)
		var m := Color(0.20, 0.32, 0.42, K.HAMMERED / 255.0)
		soft(_w * 0.80, _w * 0.80 + 0.13, _h, _h + 0.10, _dp - 0.20, _dp - 0.03, 0.012, m)
		soft(_w * 0.80 - 0.01, _w * 0.80 + 0.14, _h + 0.07, _h + 0.15, _dp - 0.10, _dp + 0.03, 0.010, m)
		rod(Vector3(_w * 0.80 - 0.02, _h + 0.05, _dp + 0.07), Vector3(_w * 0.80 + 0.15, _h + 0.05, _dp + 0.07), 0.007, St.NICKEL, 6)
		detail(false)


func _pegboard(y: float, h: float) -> void:
	front(0.02, _w - 0.02, y, y + h, 0.012, Color(0.62, 0.47, 0.31, K.CHIPBOARD / 255.0))
	box(0, _w, y, y + h + 0.01, 0, 0.010, _l.body, ALL)
	detail(true)
	var x := 0.12
	while x < _w - 0.12:
		var top := y + h * rng.randf_range(0.70, 0.88)
		var m := St.NICKEL
		var g: Color = St.colour(St.pick(rng, ["red_plastic", "yellow_plastic", "black_plastic", "stained_pine", "blue_plastic", "orange_plastic"]))
		var tool := rng.randi() % 5
		if hash([made.size(), int(x * 1000.0), int(top * 1000.0)]) % 5 < 2 and tool != 3:
			# One of those for cars and pipes.
			var id: String = ["adjustable_wrench", "pliers", "hacksaw", "rubber_mallet", "breaker_bar", "torque_wrench", "wrench"][absi(hash(int(x * 1000.0) + int(top * 3000.0))) % 7]
			var tall: float = ToolModels.HANG[id]
			inside(ToolModels.hung(x, maxf(top + 0.04 - tall * 0.5, y + tall * 0.5 + 0.02), 0.016), func():
				thing(id)
				ToolModels.draw(self, id, g)
				done())
			x += rng.randf_range(0.18, 0.30)
			continue
		if tool != 3:
			thing(["hammer", "wrench", "handsaw", "", "extension_cord"][tool])
		match tool:
			0: # hammer
				box(x - 0.011, x + 0.011, top - 0.30, top, 0.02, 0.04, g)
				box(x - 0.055, x + 0.055, top - 0.02, top + 0.015, 0.018, 0.045, Color(0.30, 0.30, 0.31, K.STEEL / 255.0))
			1: # wrench
				box(x - 0.010, x + 0.010, top - 0.24, top, 0.018, 0.026, m)
				box(x - 0.022, x + 0.022, top - 0.02, top + 0.03, 0.018, 0.028, m)
			2: # handsaw
				quad(Vector3(x - 0.05, top - 0.42, 0.022), Vector3(x + 0.05, top - 0.02, 0.022), Vector3(x - 0.05, top - 0.02, 0.022), Vector3(x - 0.05, top - 0.22, 0.022), Vector3.BACK, m, Vector2.ZERO, Vector2(0.1, 0.4), Vector2(0, 0.4), Vector2(0, 0.2))
				soft(x - 0.055, x + 0.055, top - 0.03, top + 0.07, 0.015, 0.035, 0.01, g)
			3: # screwdrivers
				for k in 3:
					thing("screwdriver")
					rod(Vector3(x - 0.035 + k * 0.035, top - 0.16, 0.03), Vector3(x - 0.035 + k * 0.035, top - 0.05, 0.03), 0.0035, m, 4)
					rod(Vector3(x - 0.035 + k * 0.035, top - 0.05, 0.03), Vector3(x - 0.035 + k * 0.035, top + 0.03, 0.03), 0.012, g, 6)
					done()
			_: # a coil of cord
				var pts := []
				for k in 11:
					var a := TAU * k / 10.0
					pts.append(Vector3(x + sin(a) * 0.065, top - 0.09 + cos(a) * 0.085, 0.03))
				bar(pts, 0.013, g, 5)
		if tool != 3:
			done()
		x += rng.randf_range(0.16, 0.30)
	detail(false)


# ------------------------------------------------------------------ seats and beds

func _sofa() -> void:
	var cloth := Color(_l.cloth)
	var n: int = _opt("seats", 3)
	var arm_kind: String = _l.arm
	var arm := 0.10 if arm_kind == "slim" else (0.0 if arm_kind == "none" else 0.19)
	var leg := 0.10 if arm_kind != "skirt" else 0.02
	var seat := 0.43
	var wood: Color = _l.body
	for p in _corners(0.07):
		post(Vector3(p.x, 0, p.y), Vector2(0.016, 0.016), Vector3(p.x, leg + 0.02, p.y), Vector2(0.025, 0.025), wood)
	soft(0.01, _w - 0.01, leg, seat - 0.13, 0.03, _dp - 0.02, 0.03, cloth.darkened(0.06))
	var back := _dp * 0.28
	soft(0.01, _w - 0.01, leg, _h - 0.02, 0, back * 0.75, 0.05, cloth.darkened(0.04))
	for x: float in ([0.0, _w - arm] if arm > 0.0 else []):
		match arm_kind:
			"rolled":
				soft(x + 0.02, x + arm - 0.02, leg, 0.56, 0.02, _dp - 0.01, 0.02, cloth.darkened(0.05))
				rod(Vector3(x + arm * 0.5, 0.57, 0.02), Vector3(x + arm * 0.5, 0.57, _dp), arm * 0.52, cloth, 12)
				inside(Transform3D(Basis.IDENTITY, Vector3(x + arm * 0.5, 0.57, _dp)), func(): turned_out(0, 0, 0, [Vector2(arm * 0.52, 0), Vector2(0, 0.004)], 12, cloth))
			_:
				soft(x, x + arm, leg, 0.62, 0, _dp, 0.035, cloth)
	var a := arm + 0.004
	var w := (_w - 2.0 * a) / n
	var reclines: bool = _opt("reclines", false)
	for q in n:
		var x0 := a + w * q + 0.004
		var x1 := a + w * (q + 1) - 0.004
		soft(x0, x1, seat - 0.13, seat + 0.02, back * 0.72, _dp - (0.0 if not reclines else 0.02), 0.045, cloth)
		if _opt("tight", false):
			continue
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, seat + 0.02, back * 0.62)), func():
			soft(x0, x1, 0.0, _h - seat - 0.03, 0.0, 0.17, 0.055, cloth.lightened(0.02)))
	if reclines:
		soft(a, _w - a, leg + 0.03, seat - 0.14, _dp - 0.05, _dp + 0.01, 0.03, cloth)
		detail(true)
		rod(Vector3(_w + 0.01, 0.34, _dp * 0.55), Vector3(_w + 0.03, 0.40, _dp * 0.70), 0.012, wood, 6)
		detail(false)
	if _opt("pillows", true) and n >= 2:
		for x: float in [a + 0.02, _w - a - 0.44]:
			if rng.randf() < 0.7:
				var c := _cloth()
				inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(x, seat + 0.03, back * 0.62 + 0.19)), func(): soft(0, 0.42, 0.0, 0.38, 0.0, 0.13, 0.05, c))


func _chair() -> void:
	var kind: String = _l.get("chair", "slat")
	var c: Color = _l.body
	var seat := 0.45
	var sc: Color = _l.cloth if kind in ["padded", "parson"] else c
	var legs := "splay" if kind == "windsor" else ("square" if kind != "metal" else "metal")
	_legs(legs, seat - 0.02, c if kind != "metal" else _l.metal, 0.035)
	if kind in ["padded", "parson"]:
		soft(0.0, _w, seat - 0.05, seat + 0.03, 0.0, _dp, 0.025, sc)
	else:
		soft(0.0, _w, seat - 0.02, seat + 0.012, 0.0, _dp, 0.008, sc)
	match kind:
		"parson":
			soft(0.0, _w, seat - 0.04, _h, 0.0, 0.07, 0.02, sc)
		"windsor":
			for q in 6:
				var x := lerpf(0.05, _w - 0.05, q / 5.0)
				rod(Vector3(x, seat, 0.03), Vector3(lerpf(0.02, _w - 0.02, q / 5.0), _h - 0.03, 0.0), 0.007, c, 5)
			soft(0.0, _w, _h - 0.06, _h, -0.012, 0.012, 0.008, c)
		_:
			for x: float in [0.0, _w - 0.032]:
				box(x, x + 0.032, seat, _h, 0.0, 0.028, c if kind != "metal" else _l.metal, ALL, true)
			match kind:
				"ladder":
					for q in 3:
						var y := lerpf(seat + 0.14, _h - 0.05, q / 2.0)
						soft(0.03, _w - 0.03, y - 0.03, y + 0.03, 0.006, 0.022, 0.005, c)
				"padded", "metal":
					soft(0.03, _w - 0.03, seat + 0.16, _h - 0.01, 0.002, 0.045, 0.015, sc if kind == "padded" else _l.cloth)
				"cross":
					soft(0.03, _w - 0.03, _h - 0.07, _h, 0.004, 0.024, 0.005, c)
					rod(Vector3(0.03, seat + 0.05, 0.014), Vector3(_w - 0.03, _h - 0.07, 0.014), 0.010, c, 4)
					rod(Vector3(_w - 0.03, seat + 0.05, 0.014), Vector3(0.03, _h - 0.07, 0.014), 0.010, c, 4)
				_:
					soft(0.03, _w - 0.03, _h - 0.08, _h, 0.004, 0.024, 0.005, c)
					for q in 4:
						var x := lerpf(0.08, _w - 0.08, q / 3.0)
						box(x - 0.014, x + 0.014, seat, _h - 0.08, 0.008, 0.020, c, SIDES, true)


func _office_chair() -> void:
	var m := St.BLACK_METAL if rng.randf() < 0.7 else St.CHROME
	var c: Color = _l.cloth
	for q in 5:
		var a := TAU * q / 5.0
		var e := Vector3(_w * 0.5 + cos(a) * _w * 0.45, 0.05, _dp * 0.5 + sin(a) * _dp * 0.45)
		rod(Vector3(_w * 0.5, 0.09, _dp * 0.5), e, 0.018, m, 5)
		box(e.x - 0.02, e.x + 0.02, 0, 0.05, e.z - 0.02, e.z + 0.02, Color(0.1, 0.1, 0.1, K.PLASTIC / 255.0), SIDES)
	rod(Vector3(_w * 0.5, 0.08, _dp * 0.5), Vector3(_w * 0.5, 0.42, _dp * 0.5), 0.028, m, 8)
	soft(_w * 0.08, _w * 0.92, 0.42, 0.51, _dp * 0.12, _dp * 0.92, 0.035, c)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.56, _dp * 0.14)), func(): soft(_w * 0.10, _w * 0.90, 0.0, _h - 0.56, -0.04, 0.04, 0.03, c))
	box(_w * 0.46, _w * 0.54, 0.44, 0.75, _dp * 0.06, _dp * 0.10, m, SIDES)
	for x: float in [0.0, _w - 0.05]:
		soft(x, x + 0.05, 0.66, 0.69, _dp * 0.25, _dp * 0.70, 0.012, Color(0.12, 0.12, 0.12, K.PLASTIC / 255.0))
		box(x + 0.015, x + 0.035, 0.45, 0.66, _dp * 0.42, _dp * 0.50, m, SIDES)


## Beds, lying from the wall (z = 0, the head) into the room.
func _bed() -> void:
	var c: Color = _l.body
	var head: String = _l.get("head", "panel")
	var y1 := 0.33
	var bedding: Color = _l.bedding
	var sheet: Color = _l.sheet
	var drawers: bool = _opt("drawers", false)
	var z0 := 0.07 if not _d.has("shelves") else 0.28
	if drawers:
		for q in 2:
			# Drawers on both long sides.
			var turn_ := Basis(Vector3.UP, PI * 0.5) if q == 0 else Basis(Vector3.UP, -PI * 0.5)
			var o := Vector3(_w - 0.40, 0, _dp) if q == 0 else Vector3(0.40, 0, z0)
			inside(Transform3D(turn_, o), func():
				var keep := _l
				_l = _l.duplicate()
				_rows(_parse("dd"), 0.04, _dp - z0 - 0.04, 0.05, y1 - 0.02, 0.02, 0.40 - T)
				_l = keep)
		box(T, _w - T, 0.0, y1, z0, _dp - 0.02, c, FRONT | TOP | BACK)
		box(T, _w - T, 0.0, 0.05, z0, _dp, c.darkened(0.3), LEFT | RIGHT)
	else:
		for x: float in [0.0, _w - 0.03]:
			box(x, x + 0.03, 0.16, y1, z0, _dp, c)
		box(0, _w, 0.16, y1, _dp - 0.03, _dp, c)
		flat(0.03, _w - 0.03, z0, _dp - 0.03, 0.20, c.darkened(0.4))
		for p: Vector2 in [Vector2(0.035, _dp - 0.035), Vector2(_w - 0.035, _dp - 0.035), Vector2(0.035, z0), Vector2(_w - 0.035, z0)]:
			if head == "metal":
				rod(Vector3(p.x, 0, p.y), Vector3(p.x, 0.34, p.y), 0.018, _l.metal, 8)
			else:
				box(p.x - 0.035, p.x + 0.035, 0, 0.20, p.y - 0.035, p.y + 0.035, c, SIDES, true)
	if _d.has("shelves"):
		_carcass(0, _w, 0, _h, 0, z0 - 0.02, String(_d.shelves))
	else:
		_headboard(head, c)
	if _l.has("bare"):
		# Somebody took the mattress: slats.
		for q in 9:
			var z := lerpf(z0 + 0.10, _dp - 0.12, q / 8.0)
			box(0.03, _w - 0.03, y1 - 0.05, y1 - 0.03, z - 0.045, z + 0.045, Color(0.74, 0.60, 0.42, K.PINE / 255.0))
		return
	# Mattress, covers, pillows.
	var w1 := _w - 0.03
	soft(0.03, w1, y1 - 0.08, 0.52, z0 + 0.01, _dp - 0.03, 0.05, sheet)
	soft(0.005, _w - 0.005, 0.24 if not drawers else y1 - 0.01, 0.56, z0 + 0.58, _dp + 0.002, 0.055, bedding)
	soft(0.0, _w, 0.44, 0.575, z0 + 0.50, z0 + 0.72, 0.04, sheet.lightened(0.05))
	var n := 1 if _w < 1.25 else 2
	for q in n:
		var a := lerpf(0.06, _w - 0.06, float(q) / n) + 0.02
		var b := lerpf(0.06, _w - 0.06, float(q + 1) / n) - 0.02
		inside(Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.50, z0 + 0.06)), func(): soft(a, b, 0.0, 0.15, 0.0, 0.40, 0.065, sheet.lightened(0.08)))
	if rng.randf() < 0.45:
		soft(0.0 - 0.008, _w + 0.008, 0.26, 0.58, _dp - 0.62, _dp - 0.14, 0.055, _cloth())


## Only the mattress, with its sheet, blanket and pillows: to lay on any floor, or in the back of a truck.
func _loose_mattress() -> void:
	var bedding: Color = _l.bedding
	var sheet: Color = _l.sheet
	soft(0.02, _w - 0.02, 0.0, _h, 0.0, _dp - 0.02, 0.05, sheet)
	soft(0.0, _w, 0.05, _h + 0.03, 0.58, _dp, 0.05, bedding)
	soft(0.0, _w, _h - 0.05, _h + 0.045, 0.50, 0.72, 0.04, sheet.lightened(0.05))
	var n := 1 if _w < 1.25 else 2
	for q in n:
		var a := lerpf(0.04, _w - 0.04, float(q) / n) + 0.02
		var b := lerpf(0.04, _w - 0.04, float(q + 1) / n) - 0.02
		soft(a, b, _h - 0.01, _h + 0.12, 0.05, 0.44, 0.06, sheet.lightened(0.08))


func _headboard(head: String, c: Color) -> void:
	match head:
		"slats":
			for x: float in [0.0, _w - 0.06]:
				box(x, x + 0.06, 0, _h, 0, 0.06, c, ALL, true)
			soft(0.06, _w - 0.06, _h - 0.12, _h - 0.02, 0.012, 0.045, 0.006, c)
			box(0.06, _w - 0.06, 0.40, 0.48, 0.015, 0.042, c)
			var n := int(_w / 0.13)
			for q in n:
				var x := lerpf(0.10, _w - 0.10, float(q) / (n - 1))
				box(x - 0.02, x + 0.02, 0.48, _h - 0.12, 0.02, 0.036, c, SIDES, true)
		"metal":
			var m: Color = _l.metal
			for x: float in [0.02, _w - 0.02]:
				rod(Vector3(x, 0, 0.02), Vector3(x, _h, 0.02), 0.018, m, 8)
				turned(x, 0.02, [Vector2(0.012, _h), Vector2(0.026, _h + 0.02), Vector2(0.0, _h + 0.05)], 8, m)
			for y: float in [0.5, _h - 0.06]:
				rod(Vector3(0.02, y, 0.02), Vector3(_w - 0.02, y, 0.02), 0.012, m, 6)
			var n := int(_w / 0.16)
			for q in range(1, n):
				var x := lerpf(0.02, _w - 0.02, float(q) / n)
				rod(Vector3(x, 0.5, 0.02), Vector3(x, _h - 0.06, 0.02), 0.007, m, 5)
		"soft":
			soft(-0.02, _w + 0.02, 0.10, _h, 0, 0.07, 0.03, _l.cloth)
		"log":
			for x: float in [0.05, _w - 0.05]:
				rod(Vector3(x, 0, 0.03), Vector3(x, _h, 0.03), 0.055, c, 10)
			for q in 4:
				rod(Vector3(0.0, 0.45 + q * 0.13, 0.03), Vector3(_w, 0.45 + q * 0.13, 0.03), 0.045, c, 8)
		"sleigh":
			soft(0, _w, 0, _h - 0.10, 0.02, 0.07, 0.01, c)
			rod(Vector3(0, _h - 0.06, 0.02), Vector3(_w, _h - 0.06, 0.02), 0.06, c, 12)
		_:
			soft(0, _w, 0, _h, 0, 0.05, 0.010, c)
			var n := 2 if _w > 1.2 else 1
			for q in n:
				var a := lerpf(0.06, _w - 0.06, float(q) / n) + 0.02
				var b := lerpf(0.06, _w - 0.06, float(q + 1) / n) - 0.02
				_ring(a, b, 0.52, _h - 0.09, 0.0505, 0.02, 0.058, c)
				front(a + 0.02, b - 0.02, 0.54, _h - 0.11, 0.058, c)
			soft(-0.02, _w + 0.02, _h, _h + 0.035, -0.005, 0.07, 0.010, c)


# ------------------------------------------------------------------ bathroom, and things that hold nothing

func _tub() -> void:
	var c := St.PORCELAIN
	if _opt("claw", false):
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, 0.14), Vector2(0.55, 0.14), Vector2(0.82, 0.30), Vector2(0.96, _h - 0.05), Vector2(1.0, _h - 0.02), Vector2(1.0, _h), Vector2(0.90, _h), Vector2(0.78, 0.30), Vector2(0.0, 0.22)], 24, c, _w * 0.5, _dp * 0.5, 3.0)
		for p in _corners(0.16):
			post(Vector3(p.x, 0, p.y), Vector2(0.02, 0.02), Vector3(p.x, 0.22, p.y), Vector2(0.03, 0.03), St.OLD_BRASS)
	else:
		box(0, _w, 0, _h, 0, _dp, c, SIDES)
		turned(_w * 0.5, _dp * 0.5, [Vector2(1.0, _h), Vector2(0.84, _h), Vector2(0.72, 0.16), Vector2(0.0, 0.14)], 24, c, _w * 0.5, _dp * 0.5, 7.0)
		flat(0, _w, 0, 0.06, _h, c)
		flat(0, _w, _dp - 0.06, _dp, _h, c)
		flat(0, 0.09, 0, _dp, _h, c)
		flat(_w - 0.09, _w, 0, _dp, _h, c)
	detail(true)
	rod(Vector3(0.05, _h + 0.02, _dp * 0.5), Vector3(0.20, _h + 0.06, _dp * 0.5), 0.016, St.CHROME, 6)
	detail(false)
	if _opt("curtain", false):
		var cloth := _cloth()
		var y := 1.95
		rod(Vector3(0, y, _dp - 0.02), Vector3(_w, y, _dp - 0.02), 0.012, St.CHROME, 6)
		var n := 12
		for q in n:
			var x0 := _w * (0.45 + 0.55 * q / n)
			var x1 := _w * (0.45 + 0.55 * (q + 1) / n)
			var za := _dp - 0.02 + (0.03 if q % 2 == 0 else -0.02)
			var zb := _dp - 0.02 + (0.03 if q % 2 == 1 else -0.02)
			quad(Vector3(x0, 0.30, za), Vector3(x1, 0.30, zb), Vector3(x1, y, zb), Vector3(x0, y, za), Vector3(za - zb, 0, x1 - x0).normalized(), cloth,
				Vector2(x0 * 1.4, 0), Vector2(x1 * 1.4, 0), Vector2(x1 * 1.4, y), Vector2(x0 * 1.4, y))


func _toilet() -> void:
	var c := St.PORCELAIN
	var x := _w * 0.5
	soft(0.02, _w - 0.02, 0.38, 0.74, 0, 0.19, 0.02, c)
	soft(0.01, _w - 0.01, 0.74, 0.775, -0.002, 0.20, 0.010, c)
	turned(x, _dp * 0.62, [Vector2(0.55, 0.0), Vector2(0.50, 0.14), Vector2(0.72, 0.30), Vector2(0.98, 0.38), Vector2(1.0, 0.40)], 16, c, _w * 0.44, _dp * 0.36, 2.3)
	turned(x, _dp * 0.62, [Vector2(1.03, 0.40), Vector2(1.03, 0.425), Vector2(0.95, 0.435), Vector2(0.0, 0.44)], 16, c.darkened(0.03), _w * 0.44, _dp * 0.36, 2.3)
	box(x - 0.09, x + 0.09, 0, 0.38, 0.05, _dp * 0.5, c, SIDES)
	detail(true)
	rod(Vector3(0.07, 0.68, 0.19), Vector3(0.13, 0.67, 0.21), 0.008, St.CHROME, 5)
	detail(false)


func _pedestal_sink() -> void:
	var c := St.PORCELAIN
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.14, 0.0), Vector2(0.09, 0.10), Vector2(0.075, 0.55), Vector2(0.13, _h - 0.16)], 12, c)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.35, _h - 0.18), Vector2(0.92, _h - 0.06), Vector2(1.0, _h - 0.03), Vector2(1.0, _h), Vector2(0.88, _h), Vector2(0.60, _h - 0.05), Vector2(0.0, _h - 0.07)], 20, c, _w * 0.5, _dp * 0.5, 3.0)
	detail(true)
	bar([Vector3(_w * 0.5, _h, 0.06), Vector3(_w * 0.5, _h + 0.12, 0.06), Vector3(_w * 0.5, _h + 0.13, 0.15), Vector3(_w * 0.5, _h + 0.10, 0.18)], 0.010, St.CHROME, 6)
	detail(false)


func _tv() -> void:
	var black := Color(0.07, 0.07, 0.08, K.PLASTIC / 255.0)
	if _opt("tube", false):
		soft(0, _w, 0, _h, _dp * 0.45, _dp, 0.02, _l.body)
		soft(_w * 0.12, _w * 0.88, 0.02, _h * 0.88, 0, _dp * 0.5, 0.05, _l.body.darkened(0.3))
		soft(_w * 0.06, _w * 0.80, _h * 0.10, _h * 0.92, _dp - 0.012, _dp + 0.012, 0.03, Color(0.13, 0.16, 0.16, K.ENAMEL / 255.0))
		detail(true)
		for q in 2:
			turned_out(_w * 0.90, _h * (0.74 - 0.16 * q), _dp, [Vector2(0.022, 0), Vector2(0.018, 0.018), Vector2(0, 0.02)], 8, St.CHROME)
		detail(false)
		return
	var y := 0.05
	if _d.has("hang"):
		y = 0.0
	else:
		for x: float in [_w * 0.2, _w * 0.8]:
			box(x - 0.012, x + 0.012, 0, 0.012, 0.0, _dp, black)
			box(x - 0.012, x + 0.012, 0.012, y + 0.02, _dp * 0.4, _dp * 0.6, black, SIDES)
	box(0, _w, y, _h, _dp * 0.38, _dp * 0.62, black)
	front(0.01, _w - 0.01, y + 0.015, _h - 0.01, _dp * 0.62 + 0.001, Color(0.045, 0.05, 0.06, K.ENAMEL / 255.0))


func _computer() -> void:
	var black := Color(0.09, 0.09, 0.10, K.PLASTIC / 255.0)
	var x := _w * 0.5
	box(x - 0.11, x + 0.11, 0, 0.012, 0.06, 0.22, black)
	box(x - 0.02, x + 0.02, 0.012, 0.16, 0.11, 0.135, black, SIDES)
	soft(0.0, _w, 0.10, _h, 0.135, 0.165, 0.004, black)
	front(0.012, _w - 0.012, 0.115, _h - 0.012, 0.166, Color(0.05, 0.06, 0.08, K.ENAMEL / 255.0))
	soft(x - 0.21, x + 0.21, 0, 0.018, 0.30, 0.43, 0.004, black.lightened(0.06))


func _lamp() -> void:
	var m: Color = St.pick(rng, [St.BRASS, St.BLACK_METAL, St.NICKEL, St.PORCELAIN, St.colour("teal"), St.colour("walnut"), St.colour("copper"), St.colour("powder")])
	var shade_ := Color(St.pick(rng, [Color(0.93, 0.88, 0.76), Color(0.90, 0.90, 0.86), Color(0.72, 0.40, 0.30), Color(0.30, 0.36, 0.44)]), K.CLOTH / 255.0)
	var x := _w * 0.5
	var z := _dp * 0.5
	var y := _h * 0.72 if _h < 1.0 else _h - 0.30
	if _h < 1.0:
		var r := _w * 0.30
		match rng.randi() % 3:
			0: turned(x, z, [Vector2(r * 0.8, 0), Vector2(r, y * 0.25), Vector2(r * 0.85, y * 0.5), Vector2(r * 0.25, y * 0.8), Vector2(r * 0.15, y)], 12, m)
			1: turned(x, z, [Vector2(r, 0), Vector2(r, 0.015), Vector2(0.012, 0.03), Vector2(0.012, y)], 12, m)
			_: turned(x, z, [Vector2(r * 0.6, 0), Vector2(r * 0.6, 0.02), Vector2(r * 0.2, 0.05), Vector2(r * 0.7, y * 0.4), Vector2(r * 0.2, y * 0.65), Vector2(r * 0.4, y * 0.8), Vector2(r * 0.15, y)], 12, m)
	else:
		turned(x, z, [Vector2(0.13, 0), Vector2(0.13, 0.02), Vector2(0.015, 0.035), Vector2(0.012, y)], 10, m)
	turned(x, z, [Vector2(_w * 0.5, y - 0.02), Vector2(_w * 0.34, _h)], 16, shade_)


func _plant() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var pot := St.colour(St.pick(rng, ["coral", "white", "charcoal", "wicker", "copper", "slate_blue", "gloss_white"]))
	var ph := minf(_h * 0.32, 0.30)
	var pr := _w * 0.30
	turned(x, z, [Vector2(pr * 0.72, 0), Vector2(pr, ph), Vector2(pr * 1.06, ph), Vector2(pr * 1.06, ph * 0.92)], 12, pot)
	turned(x, z, [Vector2(pr, ph * 0.93), Vector2(0, ph * 0.93)], 12, Color(0.16, 0.11, 0.08, K.CARDBOARD / 255.0))
	var kind: String = St.pick(rng, IndoorPlants.BIG if _h > 0.6 else IndoorPlants.SMALL)
	IndoorPlants.grow(self, rng, kind, Vector3(x, ph * 0.93, z), _w * 0.5, _h - ph * 0.93)


## Framed prints, mirrors and clocks.
func _picture() -> void:
	var kind: String = _d.type
	var c: Color = _l.body
	if kind == "clock":
		turned_out(_w * 0.5, _h * 0.5, 0, [Vector2(_w * 0.5, 0), Vector2(_w * 0.5, 0.03), Vector2(_w * 0.45, 0.035), Vector2(_w * 0.45, 0.02)], 20, c)
		print_front(_w * 0.17, _w * 0.83, _h * 0.17, _h * 0.83, 0.021, Color(0.8, 0.8, 0.8, K.CLOCK / 255.0))
		turned_out(_w * 0.5, _h * 0.5, 0, [Vector2(_w * 0.46, 0.0185), Vector2(0.0, 0.0185)], 20, Color(0.90, 0.88, 0.80, K.PAINT / 255.0))
		return
	var f := clampf(_w * 0.08, 0.02, 0.06)
	box(0, _w, 0, _h, 0, 0.012, c, LEFT | RIGHT | TOP | BOTTOM)
	_ring(0, _w, 0, _h, 0.012, f * 0.6, 0.028, c)
	_ring(f * 0.6, _w - f * 0.6, f * 0.6, _h - f * 0.6, 0.028, f * 0.4, 0.014, c)
	if kind == "mirror":
		front(f, _w - f, f, _h - f, 0.014, MIRROR)
		return
	var skin: int = St.pick(rng, [K.LANDSCAPE, K.LANDSCAPE, K.LIGHTHOUSE, K.ABSTRACT, K.ABSTRACT, K.FAMILY, K.MAP] if not _opt("kids", false) else [K.DRAWING, K.DRAWING, K.LIGHTHOUSE, K.ABSTRACT])
	if _d.has("prints"):
		skin = St.pick(rng, _d.prints)
	var pad := f
	if rng.randf() < 0.5:
		front(f, _w - f, f, _h - f, 0.014, Color(0.93, 0.92, 0.88, K.PAINT / 255.0))
		pad = f + _w * 0.09
	print_front(pad, _w - pad, pad, _h - pad, 0.0145, Color(0.8, 0.8, 0.8, skin / 255.0))


func _rug() -> void:
	var c := _cloth()
	if int(roundf(c.a * 255.0)) in [K.LEATHER, K.TUFTED, K.VELVET]:
		c.a = K.DAMASK / 255.0
	flat(0, _w, 0, _dp, 0.010, c.darkened(0.25))
	flat(0.07, _w - 0.07, 0.07, _dp - 0.07, 0.012, c)
	for x: float in [0.0, _w]:
		side(x, 0, 0.010, 0, _dp, c.darkened(0.3), x > 0.0)
	for z: float in [0.0, _dp]:
		front(0, _w, 0, 0.010, z, c.darkened(0.3))


func _hood() -> void:
	var c: Color = _l.body
	if _d.has("flat"):
		box(0, _w, 0, 0.13, 0, _dp, c)
	else:
		post(Vector3(_w * 0.5, 0.05, _dp * 0.5), Vector2(_w * 0.5, _dp * 0.5), Vector3(_w * 0.5, 0.28, _dp * 0.3), Vector2(0.13, _dp * 0.28), c)
		box(0, _w, 0, 0.05, 0, _dp, c)
		box(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.28, _h, 0, _dp * 0.55, c, SIDES)


## Small things on a counter that hold nothing: a coffee maker, knives, a toaster.
func _gadget() -> void:
	match String(_d.type):
		"coffee":
			var c := Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0)
			soft(0, _w, 0, 0.03, 0, _dp, 0.01, c)
			soft(0, _w, 0.03, _h, 0, _dp * 0.38, 0.02, c)
			soft(0, _w, _h * 0.74, _h, 0, _dp * 0.95, 0.02, c)
			turned(_w * 0.5, _dp * 0.66, [Vector2(0.05, 0.035), Vector2(0.065, 0.09), Vector2(0.045, _h * 0.6)], 10, Color(0.20, 0.13, 0.10, K.ENAMEL / 255.0))
		"toaster":
			soft(0, _w, 0.01, _h, 0, _dp, 0.03, _l.body)
			for z: float in [_dp * 0.32, _dp * 0.68]:
				flat(_w * 0.15, _w * 0.85, z - 0.012, z + 0.012, _h + 0.0008, Color(0.05, 0.05, 0.05, K.PLASTIC / 255.0))
		"knives":
			inside(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.02, 0.02)), func():
				soft(0, _w, 0, _h * 0.8, 0, _dp * 0.8, 0.006, _l.body)
				for q in 5:
					soft(0.012 + q % 3 * 0.034, 0.032 + q % 3 * 0.034, _h * 0.8, _h * 1.15, 0.02 + q / 3 * 0.05, 0.04 + q / 3 * 0.05, 0.004, Color(0.10, 0.09, 0.09, K.PLASTIC / 255.0)))
		"bowl":
			thing("bowl")
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.2, 0), Vector2(_w * 0.42, _h * 0.5), Vector2(_w * 0.5, _h), Vector2(_w * 0.46, _h), Vector2(0.0, _h * 0.3)], 14, _l.body)
			done()
			for q in 5:
				var a := TAU * q / 5.0
				var r := 0.036
				var which: int = rng.randi() % 4
				thing(["apple", "orange", "pear", "lemon"][which])
				turned(_w * 0.5 + cos(a) * _w * 0.2, _dp * 0.5 + sin(a) * _w * 0.2, [Vector2(0.0, _h * 0.5), Vector2(r, _h * 0.5 + r), Vector2(r * 0.8, _h * 0.5 + r * 1.7), Vector2(0, _h * 0.5 + r * 1.9)], 8,
					Color([Color(0.72, 0.14, 0.10), Color(0.85, 0.50, 0.12), Color(0.62, 0.68, 0.20), Color(0.86, 0.74, 0.22)][which], K.PLASTIC / 255.0))
				done()


## Pianos, for the bench that goes with them and the look of a parlour.
func _piano() -> void:
	var c: Color = _l.body
	box(0, _w, 0.0, 0.62, 0, _dp * 0.55, c, ALL & ~BOTTOM, true)
	soft(0, _w, 0.60, 0.66, 0, _dp, 0.008, c)
	soft(0, 0.07, 0.62, 0.82, 0, _dp, 0.012, c)
	soft(_w - 0.07, _w, 0.62, 0.82, 0, _dp, 0.012, c)
	box(0.0, _w, 0.62, _h - 0.03, 0, _dp * 0.55, c, ALL, true)
	soft(-0.015, _w + 0.015, _h - 0.03, _h, 0, _dp * 0.58, 0.008, c)
	flat(0.07, _w - 0.07, _dp * 0.55, _dp - 0.03, 0.715, Color(0.93, 0.92, 0.87, K.ENAMEL / 255.0))
	box(0.07, _w - 0.07, 0.66, 0.715, _dp - 0.03, _dp - 0.03, Color(0.90, 0.89, 0.84, K.ENAMEL / 255.0), FRONT)
	var n := 52
	for q in n:
		if q % 7 in [1, 2, 4, 5, 6]:
			var x := lerpf(0.07, _w - 0.07, float(q) / n)
			box(x - 0.006, x + 0.006, 0.715, 0.728, _dp * 0.55, _dp * 0.55 + 0.085, Color(0.06, 0.06, 0.06, K.ENAMEL / 255.0), FRONT | TOP | LEFT | RIGHT)
	for x: float in [0.05, _w - 0.05]:
		turned(x, _dp - 0.05, [Vector2(0.025, 0), Vector2(0.035, 0.15), Vector2(0.02, 0.35), Vector2(0.035, 0.60)], 8, c)
	for q in 3:
		detail(true)
		box(_w * 0.5 - 0.08 + q * 0.06, _w * 0.5 - 0.05 + q * 0.06, 0.05, 0.065, _dp * 0.55, _dp * 0.55 + 0.09, St.BRASS)
		detail(false)


## A tall clock: its door hides the weights, and whatever else.
func _tall_clock() -> void:
	var c: Color = _l.body
	soft(0, _w, 0, 0.42, 0, _dp, 0.006, c)
	_slab(0.04, _w - 0.04, 0.06, 0.38, _dp - T + 0.004, c)
	_carcass(0.05, _w - 0.05, 0.42, 1.45, 0.02, _dp - 0.05, "g")
	detail(true)
	rod(Vector3(_w * 0.5, 0.75, _dp * 0.5), Vector3(_w * 0.5, 1.42, _dp * 0.5), 0.005, St.BRASS, 5)
	turned_out(_w * 0.5, 0.75, _dp * 0.5, [Vector2(0.06, 0), Vector2(0.05, 0.01), Vector2(0, 0.014)], 14, St.BRASS)
	detail(false)
	soft(0, _w, 1.45, 1.95, 0, _dp, 0.008, c)
	print_front(_w * 0.13, _w * 0.87, 1.52, 1.52 + _w * 0.74, _dp + 0.002, Color(0.8, 0.8, 0.8, K.CLOCK / 255.0))
	soft(-0.03, _w + 0.03, 1.95, 1.99, 0, _dp + 0.03, 0.008, c)
	for x: float in [0.03, _w * 0.5, _w - 0.03]:
		turned(x, _dp * 0.7, [Vector2(0.012, 1.99), Vector2(0.028, 2.03), Vector2(0.012, 2.06), Vector2(0, 2.10)], 8, St.BRASS)


## A bench under a back board with coat hooks.
func _hall_tree() -> void:
	var c: Color = _l.body
	var seat := 0.45
	_carcass(0, _w, 0.0, seat - 0.03, 0, _dp - T, String(_d.lay))
	soft(-0.01, _w + 0.01, seat - 0.03, seat, 0, _dp + 0.01, 0.006, _l.top)
	front(0.0, _w, seat, _h - 0.30, 0.02, Color(c, K.BEAD / 255.0))
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, seat, _h, 0, 0.045, c, ALL, true)
	_carcass(0, _w, _h - 0.30, _h, 0, minf(0.30, _dp * 0.7), "o" if _w < 0.9 else "oo")
	detail(true)
	var n := maxi(3, int(_w / 0.22))
	for q in n:
		var x := lerpf(0.12, _w - 0.12, float(q) / (n - 1))
		bar([Vector3(x, 1.42, 0.02), Vector3(x, 1.40, 0.07), Vector3(x, 1.44, 0.09)], 0.007, _l.metal, 5)
	detail(false)
	for q in 2:
		if rng.randf() < 0.7:
			var x := lerpf(0.15, _w - 0.35, rng.randf())
			_coat(x, 1.42)


func _coat(x: float, y: float) -> void:
	thing("coat")
	var c := Color(St.pick(rng, FABRIC_COLOURS), int(St.pick(rng, [K.CLOTH, K.TWEED, K.LEATHER, K.PLAID])) / 255.0)
	post(Vector3(x + 0.12, y - 0.85, 0.10), Vector2(0.18, 0.05), Vector3(x + 0.12, y - 0.10, 0.09), Vector2(0.15, 0.055), c)
	post(Vector3(x + 0.12, y - 0.10, 0.09), Vector2(0.15, 0.055), Vector3(x + 0.12, y + 0.02, 0.07), Vector2(0.03, 0.02), c)
	done()


## Jars and canisters on a counter.
func _jars() -> void:
	var n: int = _opt("count", 1)
	var c := St.colour(St.pick(rng, ["white", "app_red", "powder", "butter", "app_mint", "coral", "stainless", "app_cream", "navy"]))
	for q in n:
		var s := 1.0 - 0.14 * q
		var r := _w / n * 0.46 * s
		var x := _w * (q + 0.5) / n
		var h := _h * s
		thing("canister")
		turned(x, _dp * 0.5, [Vector2(0.0, 0.002), Vector2(r * 0.85, 0.0), Vector2(r, h * 0.12), Vector2(r, h * 0.70), Vector2(r * 0.88, h * 0.78)], 12, c)
		turned(x, _dp * 0.5, [Vector2(r * 0.95, h * 0.78), Vector2(r * 0.95, h * 0.83), Vector2(r * 0.3, h * 0.90), Vector2(r * 0.2, h * 0.92), Vector2(r * 0.26, h * 0.98), Vector2(0, h)], 12, c.darkened(0.06))
		done()


## Heavy steel boxes with a dial.
func _safe() -> void:
	var c: Color = _l.body
	var z := _dp - 0.05
	soft(0, _w, 0, _h, 0, z, 0.012, c)
	soft(0.03, _w - 0.03, 0.03, _h - 0.03, z + 0.002, _dp - 0.004, 0.008, c.lightened(0.04))
	var y := _h * 0.55 if _h < 1.0 else 1.05
	detail(true)
	turned_out(_w * 0.50, y, _dp - 0.004, [Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0.030, 0.020), Vector2(0.026, 0.034), Vector2(0, 0.036)], 16, St.BLACK_METAL)
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(_w * 0.74, y, _dp + 0.02), Vector3(_w * 0.74 + cos(a) * 0.075, y + sin(a) * 0.075, _dp + 0.02), 0.008, St.CHROME, 6)
	turned_out(_w * 0.74, y, _dp - 0.004, [Vector2(0.02, 0), Vector2(0.016, 0.028), Vector2(0, 0.03)], 8, St.CHROME)
	detail(false)


## A hot water tank or furnace, for garages and utility corners.
func _boiler() -> void:
	var c: Color = _l.body
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, 0.05), Vector2(0.96, 0.05), Vector2(1.0, 0.08), Vector2(1.0, _h - 0.05), Vector2(0.9, _h), Vector2(0.0, _h)], 18, c, _w * 0.5, _dp * 0.5)
	for s: float in [-0.12, 0.12]:
		rod(Vector3(_w * 0.5 + s, _h, _dp * 0.5), Vector3(_w * 0.5 + s, _h + 0.45, _dp * 0.5), 0.012, St.COPPER, 6)
	box(_w * 0.32, _w * 0.68, 0.18, 0.42, _dp * 0.90, _dp + 0.012, St.colour("grey_steel"), ALL)


# ------------------------------------------------------------------ bunkers (furniture_bunker.gd)

func _bunk_bed() -> void:
	var c: Color = _l.body
	for p in _corners(0.025):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h, p.y), 0.018, c, 7)
	var blanket: Color = St.pick(rng, [Color(0.25, 0.28, 0.18), Color(0.34, 0.33, 0.30), Color(0.20, 0.24, 0.32), Color(0.36, 0.17, 0.14)])
	blanket.a = K.CLOTH / 255.0
	var sheet := Color(0.78, 0.76, 0.70, K.CLOTH / 255.0)
	for y: float in [0.34, _h - 0.42]:
		for z: float in [0.025, _dp - 0.025]:
			rod(Vector3(0.025, y, z), Vector3(_w - 0.025, y, z), 0.016, c, 6)
		for x: float in [0.025, _w - 0.025]:
			rod(Vector3(x, y, 0.025), Vector3(x, y, _dp - 0.025), 0.016, c, 6)
			rod(Vector3(x, y + 0.26, 0.025), Vector3(x, y + 0.26, _dp - 0.025), 0.012, c, 6)
		flat(0.03, _w - 0.03, 0.03, _dp - 0.03, y - 0.004, c.darkened(0.45), false)
		soft(0.04, _w - 0.04, y, y + 0.13, 0.03, _dp - 0.03, 0.04, sheet)
		if rng.randf() < 0.8:
			soft(0.52, _w - 0.035, y + 0.03, y + 0.155, 0.02, _dp - 0.015, 0.045, blanket)
		soft(0.07, 0.42, y + 0.11, y + 0.22, 0.14, _dp - 0.14, 0.05, sheet.lightened(0.1))
	detail(true)
	for q in 4:
		rod(Vector3(_w - 0.40, 0.42 + q * 0.26, _dp + 0.012), Vector3(_w - 0.10, 0.42 + q * 0.26, _dp + 0.012), 0.010, c, 5)
	for x: float in [_w - 0.40, _w - 0.10]:
		rod(Vector3(x, 0.30, _dp + 0.012), Vector3(x, 1.24, _dp + 0.012), 0.012, c, 5)
	detail(false)


## Steel shelves full of tins, cartons and sacks.
func _rations() -> void:
	var c: Color = _l.body
	for p in _corners(0.02):
		box(p.x - 0.018, p.x + 0.018, 0, _h, p.y - 0.018, p.y + 0.018, c, SIDES, true)
	var n: int = _opt("levels", 5)
	for q in n:
		var y := lerpf(0.10, _h - 0.02, float(q) / (n - 1))
		box(0, _w, y - 0.03, y, 0, _dp, c)
		if q == n - 1:
			break
		var room := (_h - 0.12) / (n - 1) - 0.06
		var x := 0.045
		while x < _w - 0.10:
			var dice := rng.randf()
			if dice < 0.10:
				x += rng.randf_range(0.10, 0.25)
			elif dice < 0.50:
				# Big tins, two deep and two high.
				var tin: Color = St.pick(rng, [Color(0.66, 0.66, 0.62), Color(0.40, 0.43, 0.28), Color(0.62, 0.16, 0.12), Color(0.20, 0.34, 0.52), Color(0.78, 0.66, 0.30)])
				tin.a = K.ENAMEL / 255.0
				var r := 0.078
				for m in rng.randi_range(1, 4):
					if x + r * 2.0 > _w - 0.04:
						break
					for high in 2 if room > 0.38 and rng.randf() < 0.7 else 1:
						_big_can(x + r, y + high * 0.178, _dp - 0.10, tin)
						if rng.randf() < 0.6:
							_big_can(x + r, y + high * 0.178, _dp - 0.28, tin)
					x += r * 2.0 + 0.008
			else:
				var w := rng.randf_range(0.24, 0.42)
				if x + w > _w - 0.04:
					x += 0.10
					continue
				var carton: Color = St.pick(rng, [Color(0.56, 0.44, 0.29), Color(0.62, 0.50, 0.34), Color(0.38, 0.40, 0.27)])
				thing("ration_carton")
				var tall := minf(rng.randf_range(0.20, 0.34), room)
				var z := _dp - rng.randf_range(0.02, 0.07)
				box(x, x + w, y, y + tall, 0.04, z, Color(carton, K.CARDBOARD / 255.0))
				var ink := Color(carton.darkened(0.65), K.CARDBOARD / 255.0)
				for line: Array in [[0.12, 0.62, 0.66, 0.78], [0.12, 0.80, 0.50, 0.56], [0.12, 0.50, 0.38, 0.44], [0.70, 0.88, 0.14, 0.30]]:
					front(x + w * line[0], x + w * line[1], y + tall * line[2], y + tall * line[3], z + 0.001, ink)
				done()
				x += w + 0.015


## One of the big cans of a prepper, with a label on it. Which food: by where it stands.
func _big_can(x: float, y: float, z: float, tin: Color) -> void:
	const IN := ["bigcan_stew", "bigcan_rice", "bigcan_beans", "bigcan_milk", "bigcan_potatoes", "bigcan_eggs", "bigcan_corn", "bigcan_wheat", "bigcan_beef", "bigcan_oats", "bigcan_strawberries", "bigcan_crackers", "big_can"]
	var r := 0.078
	thing(IN[posmod(hash([roundi(x * 200.0), roundi(tin.r * 99.0), roundi(_w * 500.0)]), IN.size())])
	turned(x, z, [Vector2(r, y), Vector2(r, y + 0.172), Vector2(0.0, y + 0.172)], 9, tin)
	turned(x, z, [Vector2(r + 0.0008, y + 0.055), Vector2(r + 0.0008, y + 0.125)], 9, Color(0.90, 0.87, 0.77, K.PAINT / 255.0))
	done()


## Buckets with lids, two high: dry food for years.
func _food_buckets() -> void:
	const IN := ["bucket_rice", "food_bucket", "bucket_beans", "bucket_wheat", "bucket_pasta", "bucket_oats"]
	var n := maxi(2, int(_w / 0.32))
	for high in 2:
		for q in n:
			if high == 1 and rng.randf() < 0.35:
				continue
			var id: String = IN[rng.randi() % IN.size()]
			thing(id)
			inside(Transform3D(Basis.IDENTITY, Vector3(_w * (q + 0.5) / n, high * 0.372, _dp * 0.5)), func(): _food_pail(0.15, 0.37, Items.info(id).look[4]))
			done()


## A white bucket with a lid, a wire handle and a colored label.
func _food_pail(r: float, h: float, label: Color) -> void:
	var c := Color(0.90, 0.90, 0.87, K.PLASTIC / 255.0)
	turned(0, 0, [Vector2(r * 0.84, 0), Vector2(r * 0.94, h * 0.84), Vector2(r * 0.985, h * 0.845), Vector2(r * 0.985, h * 0.875), Vector2(r * 0.95, h * 0.88), Vector2(r * 0.96, h * 0.93)], 12, c)
	turned(0, 0, [Vector2(r, h * 0.92), Vector2(r, h * 0.985), Vector2(r * 0.95, h), Vector2(r * 0.90, h * 0.975), Vector2(0, h * 0.975)], 12, c.darkened(0.06))
	turned(0, 0, [Vector2(r * 0.862, h * 0.14), Vector2(r * 0.935, h * 0.76)], 12, Color(label, K.PAINT / 255.0))
	detail(true)
	bar([Vector3(-r * 0.99, h * 0.86, 0), Vector3(-r * 0.80, h * 0.62, r * 0.66), Vector3(0, h * 0.50, r * 1.02), Vector3(r * 0.80, h * 0.62, r * 0.66), Vector3(r * 0.99, h * 0.86, 0)], 0.0025, St.NICKEL, 4)
	detail(false)


# ------------------------------------------------------------------ pots and pans (ItemKinds.COOKWARE)

const CAST_IRON := Color(0.11, 0.11, 0.115, K.STEEL / 255.0)

var lids := true                     ## pots have their lids on

## A pot or a pan, its foot at (0, 0, 0), its handle to the right. v: which color, where there are several.
func _cookware(id: String, v := 0) -> void:
	var steel := Color(0.60, 0.61, 0.62, K.BRUSHED / 255.0)
	var grip := Color(0.08, 0.08, 0.085, K.PLASTIC / 255.0)
	match id:
		"saucepan":
			_vessel_of(0.082, 0.085, 0.095, steel)
			_long_grip(0.085, 0.075, 0.17, grip)
		"pot":
			_vessel_of(0.108, 0.11, 0.125, steel)
			_pot_ears(0.11, 0.095, grip)
			_pot_lid(0.11, 0.125, steel, grip)
		"stock_pot":
			_vessel_of(0.138, 0.14, 0.235, steel)
			_pot_ears(0.14, 0.185, steel.darkened(0.2))
			_pot_lid(0.14, 0.235, steel, steel.darkened(0.2))
		"pressure_cooker":
			_vessel_of(0.118, 0.12, 0.165, steel)
			_long_grip(0.12, 0.16, 0.15, grip)
			_pot_lid(0.124, 0.165, steel, grip)
			rod(Vector3(0.05, 0.18, 0.02), Vector3(0.05, 0.212, 0.02), 0.012, Color(0.70, 0.12, 0.09, K.PLASTIC / 255.0), 8)
		"dutch_oven":
			var c: Color = [CAST_IRON, Color(0.66, 0.12, 0.08, K.ENAMEL / 255.0), Color(0.13, 0.28, 0.46, K.ENAMEL / 255.0), CAST_IRON][posmod(v, 4)]
			_vessel_of(0.118, 0.135, 0.115, c, 0.006)
			_pot_ears(0.135, 0.095, c)
			_pot_lid(0.137, 0.115, c, CAST_IRON)
		"cast_skillet":
			_vessel_of(0.115, 0.132, 0.045, CAST_IRON, 0.006)
			bar([Vector3(0.128, 0.036, 0), Vector3(0.18, 0.040, 0), Vector3(0.245, 0.043, 0)], 0.010, CAST_IRON, 6)
			post(Vector3(-0.129, 0.028, 0), Vector2(0.004, 0.018), Vector3(-0.150, 0.040, 0), Vector2(0.004, 0.014), CAST_IRON)
		"frying_pan":
			_vessel_of(0.10, 0.128, 0.042, Color(0.17, 0.17, 0.18, K.ENAMEL / 255.0))
			_long_grip(0.126, 0.036, 0.18, grip)
		"wok":
			turned(0, 0, [Vector2(0.050, 0), Vector2(0.115, 0.034), Vector2(0.158, 0.075), Vector2(0.175, 0.105), Vector2(0.171, 0.105), Vector2(0.154, 0.078), Vector2(0.112, 0.038), Vector2(0.048, 0.005), Vector2(0, 0.004)], 14, CAST_IRON.lightened(0.05))
			_long_grip(0.170, 0.094, 0.16, Color(0.44, 0.28, 0.16, K.OAK / 255.0))
			bar([Vector3(-0.166, 0.092, -0.035), Vector3(-0.200, 0.108, -0.025), Vector3(-0.200, 0.108, 0.025), Vector3(-0.166, 0.092, 0.035)], 0.006, CAST_IRON, 5)
		"griddle":
			_pan_tray(0.46, 0.25, 0.018, 0.010, CAST_IRON)
			for s: float in [-1.0, 1.0]:
				bar([Vector3(s * 0.228, 0.012, -0.05), Vector3(s * 0.265, 0.018, -0.04), Vector3(s * 0.265, 0.018, 0.04), Vector3(s * 0.228, 0.012, 0.05)], 0.007, CAST_IRON, 5)
		"roasting_pan":
			var c := Color(0.10, 0.13, 0.20, K.ENAMEL / 255.0)
			_pan_tray(0.40, 0.28, 0.080, 0.005, c)
			for s: float in [-1.0, 1.0]:
				bar([Vector3(s * 0.198, 0.066, -0.05), Vector3(s * 0.232, 0.072, -0.04), Vector3(s * 0.232, 0.072, 0.04), Vector3(s * 0.198, 0.066, 0.05)], 0.005, c.lightened(0.1), 5)
		"baking_sheet":
			_pan_tray(0.44, 0.31, 0.020, 0.004, Color(0.66, 0.67, 0.68, K.BRUSHED / 255.0))
		"baking_dish":
			_pan_tray(0.35, 0.22, 0.052, 0.007, Color(0.66, 0.78, 0.78, K.ENAMEL / 255.0))
			for s: float in [-1.0, 1.0]:
				box(minf(s * 0.175, s * 0.200), maxf(s * 0.175, s * 0.200), 0.040, 0.050, -0.05, 0.05, Color(0.66, 0.78, 0.78, K.ENAMEL / 255.0))
		"kettle":
			var c: Color = [steel, Color(0.70, 0.12, 0.08, K.ENAMEL / 255.0), steel, Color(0.20, 0.40, 0.40, K.ENAMEL / 255.0)][posmod(v, 4)]
			turned(0, 0, [Vector2(0.092, 0), Vector2(0.105, 0.015), Vector2(0.100, 0.060), Vector2(0.072, 0.108), Vector2(0.042, 0.122), Vector2(0.040, 0.130), Vector2(0, 0.134)], 12, c)
			rod(Vector3(0, 0.130, 0), Vector3(0, 0.150, 0), 0.010, grip, 7)
			post(Vector3(0.082, 0.062, 0), Vector2(0.016, 0.016), Vector3(0.140, 0.118, 0), Vector2(0.009, 0.009), c)
			bar([Vector3(-0.076, 0.100, 0), Vector3(-0.070, 0.170, 0), Vector3(-0.030, 0.205, 0), Vector3(0.030, 0.205, 0), Vector3(0.070, 0.170, 0), Vector3(0.072, 0.105, 0)], 0.007, grip, 6)
		"coffee_pot":
			var c := Color(0.12, 0.24, 0.44, K.ENAMEL / 255.0)
			turned(0, 0, [Vector2(0.078, 0), Vector2(0.080, 0.008), Vector2(0.058, 0.165), Vector2(0.060, 0.172), Vector2(0.030, 0.190), Vector2(0, 0.194)], 12, c)
			turned(0, 0, [Vector2(0.0605, 0.164), Vector2(0.0620, 0.172)], 12, Color(0.88, 0.88, 0.86, K.ENAMEL / 255.0))
			rod(Vector3(0, 0.190, 0), Vector3(0, 0.212, 0), 0.010, Color(0.70, 0.78, 0.80, K.ENAMEL / 255.0), 7)
			post(Vector3(0.058, 0.100, 0), Vector2(0.014, 0.016), Vector3(0.098, 0.160, 0), Vector2(0.008, 0.009), c)
			bar([Vector3(-0.060, 0.150, 0), Vector3(-0.112, 0.140, 0), Vector3(-0.112, 0.060, 0), Vector3(-0.072, 0.040, 0)], 0.006, c, 6)
		"camp_pot":
			var c := Color(0.68, 0.69, 0.70, K.BRUSHED / 255.0)
			_vessel_of(0.078, 0.080, 0.105, c)
			_pot_lid(0.080, 0.105, c, c.darkened(0.3))
			bar([Vector3(-0.082, 0.092, 0), Vector3(-0.092, 0.060, 0.05), Vector3(-0.050, 0.036, 0.09), Vector3(0.050, 0.036, 0.09), Vector3(0.092, 0.060, 0.05), Vector3(0.082, 0.092, 0)], 0.0022, St.NICKEL, 4)
		"jet_cup":
			var c := Color(0.86, 0.42, 0.08, K.CLOTH / 255.0)
			turned(0, 0, [Vector2(0.052, 0), Vector2(0.056, 0.004), Vector2(0.056, 0.022), Vector2(0.050, 0.026), Vector2(0.050, 0.030)], 14, Color(0.60, 0.61, 0.62, K.BRUSHED / 255.0))
			turned(0, 0, [Vector2(0.0525, 0.030), Vector2(0.0530, 0.125)], 14, c)
			turned(0, 0, [Vector2(0.0535, 0.060), Vector2(0.0537, 0.090)], 14, Color(0.12, 0.12, 0.13, K.CLOTH / 255.0))
			turned(0, 0, [Vector2(0.0515, 0.125), Vector2(0.0520, 0.138), Vector2(0.0505, 0.138), Vector2(0.048, 0.030), Vector2(0, 0.028)], 14, Color(0.60, 0.61, 0.62, K.BRUSHED / 255.0))
			bar([Vector3(0.052, 0.112, 0), Vector3(0.090, 0.108, 0), Vector3(0.090, 0.048, 0), Vector3(0.052, 0.044, 0)], 0.006, Color(0.12, 0.12, 0.13, K.CLOTH / 255.0), 5)
			if lids:
				turned(0, 0, [Vector2(0.054, 0.134), Vector2(0.054, 0.142), Vector2(0.040, 0.146), Vector2(0, 0.146)], 14, grip)
		"mess_kit":
			var c := Color(0.62, 0.63, 0.63, K.BRUSHED / 255.0)
			turned(0, 0, [Vector2(0.80, 0), Vector2(0.98, 0.012), Vector2(1.0, 0.032), Vector2(1.0, 0.040), Vector2(0.96, 0.052), Vector2(0.78, 0.062), Vector2(0, 0.062)], 14, c, 0.105, 0.082)
			box(-0.012, 0.012, 0.062, 0.067, -0.082, 0.086, c.darkened(0.25))
			box(-0.012, 0.012, 0.010, 0.067, 0.080, 0.086, c.darkened(0.25))


## A round vessel, open at the top.
func _vessel_of(foot: float, rim: float, h: float, c: Color, wall := 0.003) -> void:
	turned(0, 0, [Vector2(foot * 0.95, 0), Vector2(foot, h * 0.06), Vector2(rim, h), Vector2(rim - wall, h), Vector2(foot - wall, h * 0.08 + wall), Vector2(0, h * 0.03 + wall)], 14, c)


func _pot_lid(r: float, y: float, c: Color, knob: Color) -> void:
	if not lids:
		return
	turned(0, 0, [Vector2(r * 1.02, y), Vector2(r * 1.02, y + 0.006), Vector2(r * 0.70, y + 0.017), Vector2(0, y + 0.022)], 14, c.lightened(0.04))
	turned(0, 0, [Vector2(0.007, y + 0.018), Vector2(0.007, y + 0.030), Vector2(0.017, y + 0.035), Vector2(0.015, y + 0.044), Vector2(0, y + 0.046)], 8, knob)


func _long_grip(x: float, y: float, long: float, c: Color) -> void:
	bar([Vector3(x - 0.004, y - 0.008, 0), Vector3(x + long * 0.25, y + 0.004, 0)], 0.006, St.NICKEL, 5)
	bar([Vector3(x + long * 0.22, y + 0.003, 0), Vector3(x + long * 0.6, y + 0.012, 0), Vector3(x + long, y + 0.014, 0)], 0.010, c, 6)


## Two handles, left and right.
func _pot_ears(r: float, y: float, c: Color) -> void:
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * (r - 0.004), y, -0.030), Vector3(s * (r + 0.026), y + 0.004, -0.024), Vector3(s * (r + 0.026), y + 0.004, 0.024), Vector3(s * (r - 0.004), y, 0.030)], 0.006, c, 5)


## A flat vessel with four corners.
func _pan_tray(w: float, d: float, h: float, wall: float, c: Color) -> void:
	var x := w * 0.5
	var z := d * 0.5
	box(-x, x, 0, h, -z, z, c, SIDES | BOTTOM)
	flat(-x + wall, x - wall, -z + wall, z - wall, minf(wall, h * 0.4), c.darkened(0.06))
	for s: float in [-1.0, 1.0]:                          # the rim, and the walls from within
		flat(minf(s * x, s * (x - wall)), maxf(s * x, s * (x - wall)), -z, z, h, c)
		flat(-x + wall, x - wall, minf(s * z, s * (z - wall)), maxf(s * z, s * (z - wall)), h, c)
	box(-x, -x + wall, 0, h, -z, z, c, RIGHT)
	box(x - wall, x, 0, h, -z, z, c, LEFT)
	box(-x, x, 0, h, -z, -z + wall, c, FRONT)
	box(-x, x, 0, h, z - wall, z, c, BACK)


func _drums() -> void:
	var n: int = _opt("count", 1)
	var r := _dp * 0.5 - 0.005
	for q in n:
		var x := _w * (q + 0.5) / n
		var c: Color = _l.body.darkened(rng.randf() * 0.15)
		if _opt("steel", false):
			turned(x, _dp * 0.5, [Vector2(r, 0.0), Vector2(r, 0.02), Vector2(r * 0.965, 0.03), Vector2(r * 0.965, _h * 0.32), Vector2(r, _h * 0.335), Vector2(r * 0.965, _h * 0.35), Vector2(r * 0.965, _h * 0.65),
				Vector2(r, _h * 0.665), Vector2(r * 0.965, _h * 0.68), Vector2(r * 0.965, _h - 0.03), Vector2(r, _h - 0.02), Vector2(r, _h), Vector2(r * 0.95, _h), Vector2(r * 0.95, _h - 0.02), Vector2(0.0, _h - 0.02)], 16, c)
		else:
			turned(x, _dp * 0.5, [Vector2(r * 0.90, 0.0), Vector2(r * 0.97, 0.06), Vector2(r * 0.97, _h * 0.30), Vector2(r, _h * 0.34), Vector2(r, _h * 0.66), Vector2(r * 0.97, _h * 0.70), Vector2(r * 0.97, _h - 0.10),
				Vector2(r * 0.88, _h - 0.03), Vector2(r * 0.90, _h), Vector2(r * 0.80, _h), Vector2(r * 0.78, _h - 0.03), Vector2(0.0, _h - 0.03)], 16, c)
		detail(true)
		for side_: float in [-0.5, 0.5]:
			turned(x + r * side_, _dp * 0.5, [Vector2(0.032, _h - 0.03), Vector2(0.032, _h - 0.005), Vector2(0.0, _h - 0.005)], 8, Color(0.85, 0.84, 0.80, K.PLASTIC / 255.0) if not _opt("steel", false) else St.NICKEL)
		detail(false)


## Rifles and shotguns side by side, muzzles up.
func _gun_rack() -> void:
	var c: Color = _l.body
	box(0, _w, 0, 0.10, 0, _dp, c)
	box(0, _w, 0.10, _h, 0, 0.02, c, FRONT | LEFT | RIGHT | TOP)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.10, _h, 0.02, _dp * 0.62, c)
	box(0.025, _w - 0.025, 0.94, 0.98, 0.02, 0.15, c)
	var n := int((_w - 0.10) / 0.115)
	for q in n:
		if rng.randf() < 0.30:
			continue
		var x := 0.05 + (_w - 0.10) * (q + 0.5) / n
		var lean := Transform3D(Basis(Vector3.RIGHT, -0.09), Vector3(x, 0.105, 0.20))
		var hunting := rng.randf() < 0.55
		var wood: Color = St.pick(rng, [Color(0.36, 0.20, 0.10), Color(0.46, 0.28, 0.14), Color(0.28, 0.17, 0.10)])
		var stock := Color(wood, K.OAK / 255.0) if hunting else Color(0.09, 0.09, 0.10, K.PLASTIC / 255.0)
		var steel := Color(0.10, 0.10, 0.11, K.STEEL / 255.0)
		inside(lean, func():
			thing("hunting_rifle" if hunting else "tactical_rifle")
			post(Vector3(0, 0.0, 0.0), Vector2(0.018, 0.055), Vector3(0, 0.27, 0.035), Vector2(0.016, 0.026), stock)
			post(Vector3(0, 0.27, 0.035), Vector2(0.016, 0.026), Vector3(0, 0.37, 0.02), Vector2(0.017, 0.030), stock)
			box(-0.017, 0.017, 0.36, 0.58, -0.012, 0.045, steel)
			if hunting:
				post(Vector3(0, 0.50, 0.022), Vector2(0.018, 0.024), Vector3(0, 0.80, 0.014), Vector2(0.014, 0.015), stock)
			else:
				box(-0.021, 0.021, 0.58, 0.83, -0.010, 0.036, steel)
				post(Vector3(0, 0.44, 0.045), Vector2(0.012, 0.012), Vector3(0, 0.41, 0.19), Vector2(0.012, 0.020), steel)
			rod(Vector3(0, 0.55, 0.004), Vector3(0, 1.10 if hunting else 1.0, 0.004), 0.010, steel, 6)
			detail(true)
			bar([Vector3(0, 0.36, 0.05), Vector3(0, 0.38, 0.085), Vector3(0, 0.44, 0.085), Vector3(0, 0.46, 0.05)], 0.004, steel, 4)
			if hunting and x * 7.0 - floorf(x * 7.0) < 0.6:
				rod(Vector3(0, 0.38, -0.045), Vector3(0, 0.66, -0.045), 0.016, steel, 8)
			detail(false)
			done())


func _ammo_cans() -> void:
	var c: Color = _l.body
	var n := maxi(3, int(_w / 0.17))
	var w := _w / n
	var y := 0.0
	var row := 0
	while y + 0.18 <= _h + 0.02:
		for q in n:
			if row > 0 and rng.randf() < 0.35 * row:
				continue
			var x := q * w
			var tone := c.darkened(rng.randf() * 0.2)
			thing("ammo_can")
			box(x + 0.006, x + w - 0.006, y, y + 0.165, 0.015, _dp - 0.015, tone, ALL & ~BOTTOM)
			box(x + 0.002, x + w - 0.002, y + 0.150, y + 0.182, 0.010, _dp - 0.010, tone.darkened(0.1))
			detail(true)
			box(x + w * 0.3, x + w * 0.7, y + 0.06, y + 0.16, _dp - 0.012, _dp - 0.004, St.NICKEL)
			box(x + 0.02, x + w - 0.02, y + 0.03, y + 0.05, _dp - 0.015, _dp - 0.0135, Color(0.80, 0.72, 0.24, K.ENAMEL / 255.0), FRONT)
			detail(false)
			done()
		y += 0.186
		row += 1


## A desk with short-wave sets on it, a microphone and a chair's room in front.
func _radio_desk() -> void:
	var c: Color = _l.body
	box(0, _w, _h - 0.04, _h, 0, _dp, c)
	box(0, 0.40, 0.04, _h - 0.04, 0.02, _dp - 0.04, c)
	detail(true)
	for q in 3:
		box(0.02, 0.38, 0.07 + q * 0.21, 0.26 + q * 0.21, _dp - 0.04, _dp - 0.030, c.lightened(0.05))
		box(0.14, 0.26, 0.19 + q * 0.21, 0.205 + q * 0.21, _dp - 0.03, _dp - 0.015, St.CHROME)
	detail(false)
	for z: float in [0.03, _dp - 0.07]:
		box(_w - 0.05, _w - 0.01, 0, _h - 0.04, z, z + 0.04, c, SIDES)
	var x := 0.08
	var gear: Color = St.pick(rng, [Color(0.30, 0.34, 0.27), Color(0.22, 0.23, 0.24), Color(0.44, 0.45, 0.44)])
	gear.a = K.STEEL / 255.0
	var y := _h
	for q in 3:
		var w := rng.randf_range(0.34, 0.46)
		if x + w > _w - 0.06:
			break
		var h := rng.randf_range(0.18, 0.30)
		var many := 2 if q == 0 else 1
		for k in many:
			thing("shortwave_radio")
			_radio_set(x, x + w, y + k * (h + 0.012), h, gear.darkened(0.1 * k))
			done()
		x += w + 0.05
	# The microphone.
	thing("microphone")
	turned(_w * 0.62, _dp - 0.15, [Vector2(0.055, _h), Vector2(0.050, _h + 0.02), Vector2(0.0, _h + 0.022)], 10, St.BLACK_IRON)
	rod(Vector3(_w * 0.62, _h + 0.02, _dp - 0.15), Vector3(_w * 0.62, _h + 0.17, _dp - 0.15), 0.007, St.CHROME)
	rod(Vector3(_w * 0.62, _h + 0.16, _dp - 0.17), Vector3(_w * 0.62, _h + 0.20, _dp - 0.11), 0.022, St.CHROME, 8)
	done()
	thing("notepad")
	flat(_w - 0.42, _w - 0.20, _dp - 0.36, _dp - 0.06, _h + 0.003, Color(0.86, 0.85, 0.78, K.ENAMEL / 255.0))
	done()


## A radio set: dials, knobs and a loudspeaker.
func _radio_set(x0: float, x1: float, y: float, h: float, c: Color) -> void:
	var z := 0.36
	box(x0, x1, y, y + h, 0.04, z, c)
	var w := x1 - x0
	turned_out(x0 + w * 0.26, y + h * 0.62, z, [Vector2(h * 0.24, 0.0), Vector2(h * 0.24, 0.008), Vector2(0.0, 0.009)], 12, Color(0.90, 0.82, 0.52, K.ENAMEL / 255.0))
	detail(true)
	box(x0 + w * 0.26 - 0.002, x0 + w * 0.26 + 0.002, y + h * 0.60, y + h * 0.60 + h * 0.18, z + 0.009, z + 0.011, Color(0.1, 0.05, 0.05, K.ENAMEL / 255.0), FRONT)
	for q in 4:
		box(x0 + w * 0.56, x1 - 0.025, y + h * (0.50 + q * 0.10), y + h * (0.54 + q * 0.10), z, z + 0.003, c.darkened(0.5), FRONT)
	for q in 5:
		turned_out(x0 + w * (0.14 + q * 0.18), y + h * 0.20, z, [Vector2(0.014, 0.0), Vector2(0.012, 0.016), Vector2(0.0, 0.017)], 7, St.BLACK_IRON)
	box(x1 - 0.05, x1 - 0.035, y + h * 0.92 - 0.012, y + h * 0.92, z, z + 0.004, Color(0.75, 0.10, 0.06, K.ENAMEL / 255.0))
	detail(false)


func _generator() -> void:
	var c: Color = _l.body
	for z: float in [0.08, _dp - 0.16]:
		box(0, _w, 0, 0.09, z, z + 0.08, St.BLACK_IRON)
	var split := _w * 0.60
	# The engine with its cylinders, and the dynamo.
	box(0.12, split, 0.09, _h * 0.62, 0.14, _dp - 0.14, c)
	var n := 4
	for q in n:
		var x := lerpf(0.18, split - 0.06, (q + 0.5) / n)
		box(x - 0.05, x + 0.05, _h * 0.62, _h * 0.80, 0.22, _dp - 0.22, c.darkened(0.25))
		detail(true)
		rod(Vector3(x, _h * 0.70, _dp - 0.22), Vector3(x, _h * 0.70, _dp - 0.13), 0.018, St.BLACK_IRON)
		detail(false)
	rod(Vector3(0.16, _h * 0.70, _dp - 0.12), Vector3(split - 0.03, _h * 0.70, _dp - 0.12), 0.032, St.BLACK_IRON, 8)
	bar([Vector3(split - 0.05, _h * 0.70, _dp - 0.12), Vector3(split - 0.05, _h + 0.1, _dp - 0.12), Vector3(split - 0.05, CEILING - 0.1, 0.10)], 0.032, St.BLACK_IRON, 8)
	rod(Vector3(split, _h * 0.38, _dp * 0.5), Vector3(_w - 0.06, _h * 0.38, _dp * 0.5), _dp * 0.27, c.lightened(0.08), 14)
	turned_out(split * 0.5, _h * 0.36, _dp - 0.14, [Vector2(0.11, 0.0), Vector2(0.11, 0.05), Vector2(0.0, 0.055)], 12, St.BLACK_IRON)
	box(0.02, 0.12, 0.16, _h * 0.72, 0.10, _dp - 0.10, Color(0.12, 0.12, 0.12, K.STEEL / 255.0))
	# The panel.
	box(_w - 0.34, _w - 0.08, _h * 0.72, _h, 0.10, 0.24, Color(0.40, 0.41, 0.41, K.STEEL / 255.0))
	detail(true)
	for q in 2:
		turned_out(_w - 0.27 + q * 0.12, _h * 0.90, 0.24, [Vector2(0.040, 0.0), Vector2(0.040, 0.008), Vector2(0.0, 0.009)], 10, Color(0.90, 0.89, 0.84, K.ENAMEL / 255.0))
		box(_w - 0.28 + q * 0.12, _w - 0.26 + q * 0.12, _h * 0.76, _h * 0.80, 0.24, 0.25, Color(0.70, 0.10, 0.08, K.PLASTIC / 255.0))
	detail(false)


## A drum of charcoal with a blower that is turned by hand.
func _air_filter() -> void:
	var c: Color = _l.body
	turned(_w * 0.5, _dp * 0.46, [Vector2(0.23, 0.0), Vector2(0.23, 0.72), Vector2(0.20, 0.76), Vector2(0.06, 0.80), Vector2(0.06, 0.92)], 14, c)
	turned_out(_w * 0.5, 1.06, 0.12, [Vector2(0.17, 0.0), Vector2(0.17, 0.16), Vector2(0.0, 0.17)], 14, c.lightened(0.06))
	bar([Vector3(_w * 0.5 + 0.13, 1.10, 0.20), Vector3(_w * 0.5 + 0.13, _h, 0.20), Vector3(_w * 0.5 + 0.13, CEILING - 0.05, 0.20)], 0.05, St.NICKEL, 8)
	rod(Vector3(_w * 0.5, 1.06, 0.29), Vector3(_w * 0.5, 1.06, 0.36), 0.015, St.CHROME)
	bar([Vector3(_w * 0.5, 1.06, 0.36), Vector3(_w * 0.5 - 0.16, 0.95, 0.36)], 0.013, St.CHROME)
	rod(Vector3(_w * 0.5 - 0.16, 0.95, 0.35), Vector3(_w * 0.5 - 0.16, 0.95, 0.48), 0.018, Color(0.50, 0.12, 0.08, K.PLASTIC / 255.0), 8)
	front(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.36, 0.54, _dp * 0.46 + 0.232, Color(0.86, 0.80, 0.34, K.ENAMEL / 255.0))


func _batteries() -> void:
	var c: Color = _l.body
	for p in _corners(0.02):
		box(p.x - 0.018, p.x + 0.018, 0, _h, p.y - 0.018, p.y + 0.018, c, SIDES)
	for y: float in [0.12, 0.58]:
		box(0, _w, y - 0.03, y, 0, _dp, c)
		var n := int((_w - 0.06) / 0.20)
		for q in n:
			var x := 0.03 + (_w - 0.06) * q / n
			var w := (_w - 0.06) / n - 0.02
			box(x, x + w, y, y + 0.24, 0.06, _dp - 0.05, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0))
			detail(true)
			for k in 2:
				var red := k == 0
				turned(x + w * (0.25 + 0.5 * k), _dp - 0.12, [Vector2(0.016, y + 0.24), Vector2(0.016, y + 0.27), Vector2(0.0, y + 0.27)], 6, Color(0.62, 0.08, 0.06, K.PLASTIC / 255.0) if red else St.BLACK_IRON)
			if q < n - 1:
				rod(Vector3(x + w * 0.75, y + 0.262, _dp - 0.12), Vector3(x + w * 1.25 + 0.02, y + 0.262, _dp - 0.12), 0.008, Color(0.62, 0.08, 0.06, K.PLASTIC / 255.0), 5)
			detail(false)
	box(0.06, _w * 0.5, _h - 0.12, _h + 0.10, 0.04, 0.20, Color(0.30, 0.42, 0.52, K.STEEL / 255.0))


func _wall_map() -> void:
	var c: Color = _l.body
	box(0, _w, 0, _h, 0, 0.012, c)
	print_front(0.03, _w - 0.03, 0.03, _h - 0.03, 0.013, Color(1, 1, 1, K.MAP / 255.0))


func _camp_table() -> void:
	var c: Color = _l.body
	box(0, _w, _h - 0.035, _h, 0, _dp, c)
	for x: float in [0.10, _w - 0.10]:
		for s_: float in [1.0, -1.0]:
			rod(Vector3(x, 0, _dp * 0.5 + s_ * _dp * 0.42), Vector3(x, _h - 0.035, _dp * 0.5 - s_ * _dp * 0.42), 0.014, St.NICKEL)
	if rng.randf() < 0.8:
		thing("lantern")
		turned(_w * 0.3, _dp * 0.5, [Vector2(0.075, _h), Vector2(0.075, _h + 0.05), Vector2(0.050, _h + 0.07), Vector2(0.056, _h + 0.20), Vector2(0.07, _h + 0.23), Vector2(0.0, _h + 0.26)], 10, Color(0.24, 0.32, 0.20, K.ENAMEL / 255.0))
		done()
	for q in 2:
		if rng.randf() < 0.7:
			thing("tin_cup")
			turned(_w * (0.5 + 0.2 * q), _dp * (0.35 + 0.3 * q), [Vector2(0.036, _h), Vector2(0.040, _h + 0.09), Vector2(0.034, _h + 0.088), Vector2(0.0, _h + 0.02)], 9, Color(0.80, 0.81, 0.80, K.ENAMEL / 255.0))
			done()


func _camp_bench() -> void:
	var c: Color = _l.body
	box(0, _w, _h - 0.04, _h, 0, _dp, c)
	for x: float in [0.12, _w - 0.16]:
		box(x, x + 0.04, 0, _h - 0.04, 0.03, _dp - 0.03, c, SIDES)


# ------------------------------------------------------------------ basements (furniture_cellar.gd)

const DUCT := Color(0.64, 0.66, 0.68, K.GALVANIZED / 255.0)
const CEILING := 2.42          ## where ducts and pipes go in under the joists


## A gas furnace: the cabinet, the duct on top of it and the one coming back beside it.
func _furnace() -> void:
	var c: Color = _l.body
	var top := minf(float(_opt("tall", 2.32)) + 0.10, CEILING)
	soft(0, _w, 0.03, _h, 0.04, _dp, 0.010, c)
	box(0.04, _w - 0.04, _h, top, 0.10, _dp - 0.12, DUCT, SIDES)
	for y: float in [_h + 0.02, lerpf(_h, top, 0.55)]:
		box(0.03, _w - 0.03, y, y + 0.03, 0.09, _dp - 0.11, DUCT.darkened(0.12), ALL)
	# The flue.
	bar([Vector3(_w * 0.78, _h * 0.92, _dp * 0.9), Vector3(_w * 0.86, _h + 0.25, _dp - 0.04), Vector3(_w * 0.86, top, _dp - 0.04)], 0.05, DUCT.lightened(0.08), 8)
	detail(true)
	for y: float in [_h * 0.50, _h * 0.97]:
		box(0.03, _w - 0.03, y, y + 0.012, _dp, _dp + 0.004, c.darkened(0.25), ALL)
	for q in 6:
		var y := _h * 0.62 + q * 0.028
		box(_w * 0.18, _w * 0.82, y, y + 0.012, _dp, _dp + 0.003, Color(0.08, 0.08, 0.08, K.STEEL / 255.0), ALL)
	box(_w * 0.10, _w * 0.42, _h * 0.20, _h * 0.32, _dp, _dp + 0.004, Color(0.86, 0.80, 0.34, K.PAINT / 255.0), ALL)
	bar([Vector3(0.0, _h * 0.30, _dp * 0.7), Vector3(-0.05, _h * 0.30, _dp * 0.7), Vector3(-0.05, top, _dp * 0.7)], 0.012, St.BLACK_IRON, 6)
	detail(false)


## The round furnaces of old farmhouses, with ducts like arms.
func _octopus() -> void:
	var c: Color = _l.body
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(0.94, 0.0), Vector2(0.94, _h * 0.62), Vector2(0.98, _h * 0.63), Vector2(0.98, _h * 0.67), Vector2(0.92, _h * 0.68), Vector2(0.80, _h * 0.90), Vector2(0.55, _h), Vector2(0.0, _h)], 20, c, _w * 0.5, _dp * 0.5)
	for q in 6:
		var a := TAU * (q + 0.5) / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		bar([Vector3(x, _h * 0.80, z) + d * _w * 0.28, Vector3(x, _h + 0.35, z) + d * _w * 0.46, Vector3(x, CEILING - 0.02, z) + d * _w * 0.52], 0.10, c.lightened(0.04), 8)
	for y: Array in [[0.34, 0.62], [0.10, 0.26]]:
		soft(x - 0.17, x + 0.17, float(y[0]) * _h, float(y[1]) * _h, _dp * 0.90, _dp * 0.99, 0.012, St.BLACK_IRON)
	detail(true)
	box(x - 0.10, x + 0.10, _h * 0.30, _h * 0.315, _dp * 0.99, _dp + 0.02, St.BLACK_IRON, ALL)
	detail(false)


## The boiler of a bigger building: a tank lying down, its burner and its pipes.
func _big_boiler() -> void:
	var c: Color = _l.body
	var y := _h * 0.52
	var r := minf(_h * 0.40, _dp * 0.46)
	for x: float in [_w * 0.16, _w * 0.72]:
		box(x, x + 0.10, 0, y - r * 0.6, _dp * 0.5 - r * 0.8, _dp * 0.5 + r * 0.8, St.BLACK_METAL, SIDES)
	rod(Vector3(0.02, y, _dp * 0.5), Vector3(_w * 0.86, y, _dp * 0.5), r, c, 18)
	for e: float in [0.02, _w * 0.86]:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5 if e < 0.1 else -PI * 0.5), Vector3(e, y, _dp * 0.5)), func():
			turned(0, 0, [Vector2(r, 0.0), Vector2(r * 0.96, 0.04), Vector2(0.0, 0.07)], 18, c.darkened(0.12)))
	soft(_w * 0.86, _w, y - 0.20, y + 0.16, _dp * 0.5 - 0.17, _dp * 0.5 + 0.17, 0.02, Color(0.72, 0.16, 0.10, K.ENAMEL / 255.0))
	bar([Vector3(_w * 0.24, y + r * 0.9, _dp * 0.5), Vector3(_w * 0.24, 2.60, _dp * 0.5)], 0.13, DUCT, 10)
	for x: float in [_w * 0.48, _w * 0.64]:
		bar([Vector3(x, y + r * 0.9, _dp * 0.5), Vector3(x, 2.60, _dp * 0.5)], 0.045, St.COPPER if x < _w * 0.5 else Color(0.80, 0.79, 0.74, K.PAINT / 255.0), 8)
	detail(true)
	turned_out(_w * 0.42, y + r * 0.55, _dp * 0.5 + r * 0.86, [Vector2(0.06, 0.0), Vector2(0.06, 0.03), Vector2(0.0, 0.032)], 14, Color(0.90, 0.90, 0.87, K.ENAMEL / 255.0))
	detail(false)


## Salt goes into the short tank, hard water through the tall one.
func _softener() -> void:
	var c: Color = _l.body
	var r := _dp * 0.42
	turned(_dp * 0.36, _dp * 0.5, [Vector2(0.75, 0.0), Vector2(1.0, 0.04), Vector2(1.0, _h - 0.30), Vector2(0.55, _h - 0.20), Vector2(0.0, _h - 0.19)], 14, Color(0.24, 0.30, 0.36, K.PLASTIC / 255.0), r * 0.75, r * 0.75)
	soft(_dp * 0.36 - 0.09, _dp * 0.36 + 0.09, _h - 0.20, _h - 0.02, _dp * 0.5 - 0.08, _dp * 0.5 + 0.10, 0.02, Color(0.12, 0.12, 0.13, K.PLASTIC / 255.0))
	var x := _w - _dp * 0.46
	turned(x, _dp * 0.5, [Vector2(0.92, 0.0), Vector2(1.0, 0.03), Vector2(1.0, _h * 0.64), Vector2(1.04, _h * 0.645), Vector2(1.04, _h * 0.68), Vector2(0.0, _h * 0.70)], 16, c, _dp * 0.45, _dp * 0.45)
	detail(true)
	for s: float in [-0.05, 0.05]:
		bar([Vector3(_dp * 0.36 + s, _h - 0.10, _dp * 0.42), Vector3(_dp * 0.36 + s, _h - 0.10, 0.03), Vector3(_dp * 0.36 + s, CEILING, 0.03)], 0.011, St.COPPER, 6)
	bar([Vector3(_dp * 0.36 + 0.09, _h - 0.12, _dp * 0.6), Vector3(x - 0.10, _h - 0.16, _dp * 0.6), Vector3(x - 0.10, _h * 0.68, _dp * 0.6)], 0.006, Color(0.15, 0.15, 0.15, K.PLASTIC / 255.0), 5)
	detail(false)


## Where there is no city water.
func _pressure() -> void:
	var c: Color = _l.body
	turned(_dp * 0.52, _dp * 0.5, [Vector2(0.55, 0.0), Vector2(0.60, 0.08), Vector2(0.98, 0.14), Vector2(1.0, 0.22), Vector2(1.0, _h - 0.16), Vector2(0.80, _h - 0.04), Vector2(0.0, _h)], 16, c, _dp * 0.48, _dp * 0.48)
	rod(Vector3(_w - 0.34, 0.20, _dp * 0.5), Vector3(_w - 0.04, 0.20, _dp * 0.5), 0.10, Color(0.20, 0.32, 0.50, K.ENAMEL / 255.0), 10)
	box(_w - 0.32, _w - 0.06, 0.0, 0.12, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, St.BLACK_IRON, SIDES)
	bar([Vector3(_w - 0.30, 0.24, _dp * 0.5), Vector3(_w - 0.30, 0.42, _dp * 0.3), Vector3(_w - 0.30, CEILING, 0.05)], 0.016, St.COPPER, 6)
	detail(true)
	turned_out(_w - 0.30, 0.46, _dp * 0.34, [Vector2(0.035, 0.0), Vector2(0.035, 0.02), Vector2(0.0, 0.022)], 10, Color(0.90, 0.90, 0.87, K.ENAMEL / 255.0))
	detail(false)


func _tub_sink() -> void:
	var c: Color = _l.body if not _opt("double", false) else Color(0.62, 0.61, 0.58, K.TERRAZZO / 255.0)
	var n := 2 if _opt("double", false) else 1
	var y0 := _h - 0.36
	for p in _corners(0.05):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, y0 + 0.05, p.y), 0.016, St.CHROME if n == 1 else St.BLACK_IRON, 6)
	for q in n:
		var a := _w * q / n
		var b := _w * (q + 1) / n
		box(a + 0.012, b - 0.012, y0, _h, 0.012, _dp - 0.012, c, SIDES | BOTTOM)
		flat(a + 0.04, b - 0.04, 0.10, _dp - 0.04, _h - 0.26, c.darkened(0.18))
		# The rim, and the inside.
		for e: Array in [[a, b, 0.0, 0.10], [a, b, _dp - 0.045, _dp], [a, a + 0.04, 0.10, _dp - 0.045], [b - 0.04, b, 0.10, _dp - 0.045]]:
			box(e[0], e[1], _h - 0.03, _h, e[2], e[3], c, ALL)
		front(a + 0.04, b - 0.04, _h - 0.26, _h, 0.10, c.darkened(0.10))
		side(a + 0.04, _h - 0.26, _h, 0.10, _dp - 0.04, c.darkened(0.14), true)
		side(b - 0.04, _h - 0.26, _h, 0.10, _dp - 0.04, c.darkened(0.14), false)
	detail(true)
	bar([Vector3(_w * 0.5, _h, 0.05), Vector3(_w * 0.5, _h + 0.20, 0.05), Vector3(_w * 0.5, _h + 0.22, 0.14), Vector3(_w * 0.5, _h + 0.13, 0.20)], 0.012, St.CHROME, 6)
	bar([Vector3(_w * 0.5, y0, _dp * 0.5), Vector3(_w * 0.5, 0.22, _dp * 0.5), Vector3(_w * 0.5, 0.18, 0.0)], 0.024, Color(0.88, 0.88, 0.86, K.PLASTIC / 255.0), 6)
	detail(false)


func _breakers() -> void:
	var c: Color = _l.body
	soft(0, _w, 0, _h, 0, _dp - 0.012, 0.004, c)
	soft(0.012, _w - 0.012, 0.012, _h - 0.012, _dp - 0.012, _dp, 0.003, c.lightened(0.05))
	rod(Vector3(_w * 0.5, _h, _dp * 0.5), Vector3(_w * 0.5, _h + 0.5, _dp * 0.5), 0.024, DUCT, 8)
	for q in 3:
		rod(Vector3(_w * (0.15 + 0.12 * q), _h, _dp * 0.4), Vector3(_w * (0.15 + 0.12 * q), _h + 0.5, 0.01), 0.006, Color(0.86, 0.84, 0.76, K.PLASTIC / 255.0), 5)
	detail(true)
	box(_w * 0.80, _w * 0.86, _h * 0.46, _h * 0.54, _dp, _dp + 0.008, St.BLACK_METAL, ALL)
	detail(false)


## A lid in the floor, and the pipe that takes the water out of the house.
func _sump() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(1.0, 0.0), Vector2(1.0, 0.018), Vector2(0.94, 0.024), Vector2(0.0, 0.024)], 20, _l.body, _w * 0.5, _dp * 0.5)
	var white := Color(0.88, 0.88, 0.85, K.PLASTIC / 255.0)
	bar([Vector3(_w * 0.5, 0.0, _dp * 0.42), Vector3(_w * 0.5, 1.95, _dp * 0.42), Vector3(_w * 0.5, 2.05, 0.0)], 0.028, white, 8)
	detail(true)
	for y: float in [0.55, 1.95]:
		rod(Vector3(_w * 0.5, y - 0.05, _dp * 0.42), Vector3(_w * 0.5, y + 0.05, _dp * 0.42), 0.036, white.darkened(0.06), 8)
	bar([Vector3(_w * 0.62, 0.02, _dp * 0.42), Vector3(_w * 0.60, 0.6, _dp * 0.42), Vector3(_w * 0.75, 1.1, 0.01)], 0.005, Color(0.10, 0.10, 0.10, K.PLASTIC / 255.0), 5)
	detail(false)


func _dehumidifier() -> void:
	var c: Color = _l.body
	soft(0, _w, 0.03, _h, 0, _dp, 0.025, c)
	for q in 8:
		var y := _h * 0.40 + q * _h * 0.055
		box(_w * 0.12, _w * 0.88, y, y + 0.010, _dp, _dp + 0.003, c.darkened(0.45), ALL)
	detail(true)
	soft(_w * 0.10, _w * 0.90, 0.06, _h * 0.30, _dp, _dp + 0.006, 0.004, c.darkened(0.10))
	box(_w * 0.60, _w * 0.68, _h * 0.90, _h * 0.92, _dp, _dp + 0.003, Color(0.10, 0.60, 0.22, K.ENAMEL / 255.0), ALL)
	detail(false)


## Boards full of what the garden gave: jars of tomatoes, beans, peaches, pickles.
func _canning() -> void:
	const FOOD := [Color(0.62, 0.12, 0.07), Color(0.62, 0.12, 0.07), Color(0.30, 0.40, 0.14), Color(0.86, 0.52, 0.16), Color(0.90, 0.72, 0.36), Color(0.42, 0.08, 0.16),
		Color(0.76, 0.70, 0.48), Color(0.28, 0.12, 0.20), Color(0.80, 0.36, 0.10)]
	const JARS := ["jar_tomatoes", "jar_tomatoes", "jar_beans", "jar_peaches", "canned_jar", "jar_beets", "jar_kraut", "jar_cherries", "jar_carrots"]
	var c: Color = _l.body
	for x: float in [0.0, _w - 0.028]:
		box(x, x + 0.028, 0, _h, 0, _dp, c, ALL & ~BOTTOM, true)
	var n: int = _opt("levels", 6)
	for q in n:
		var y := lerpf(0.10, _h - 0.02, float(q) / (n - 1))
		box(0.028, _w - 0.028, y - 0.022, y, 0, _dp, c, TOP | BOTTOM | FRONT)
		if q == n - 1:
			break
		var x := 0.045
		var food: Color = St.pick(rng, FOOD)
		var tall := 0.17 if rng.randf() < 0.6 else 0.13
		while x < _w - 0.13:
			if rng.randf() < 0.16:
				food = St.pick(rng, FOOD)
				tall = 0.17 if rng.randf() < 0.6 else 0.13
				x += rng.randf_range(0.0, 0.16)
				continue
			if rng.randf() < 0.12:
				x += 0.09
				continue
			var z := _dp - 0.055 - rng.randf_range(0.0, 0.03)
			thing(JARS[FOOD.find(food)])
			_jar(x + 0.040, y, z, tall, food)
			done()
			detail(true)
			if rng.randf() < 0.75:
				thing(JARS[FOOD.find(food)])
				_jar(x + 0.045, y, z - 0.095, tall, food)
				done()
			detail(false)
			x += 0.088


func _jar(x: float, y: float, z: float, h: float, food: Color) -> void:
	turned(x, z, [Vector2(0.036, y), Vector2(0.039, y + 0.01), Vector2(0.039, y + h * 0.76), Vector2(0.030, y + h * 0.86)], 7, Color(food.lightened(0.04), K.ENAMEL / 255.0))
	turned(x, z, [Vector2(0.033, y + h * 0.86), Vector2(0.033, y + h), Vector2(0.0, y + h)], 7, Color(0.74, 0.70, 0.58, K.BRUSHED / 255.0))


## A lattice with the necks of bottles looking out.
func _wine() -> void:
	const GLASS := [Color(0.05, 0.10, 0.06), Color(0.04, 0.07, 0.05), Color(0.16, 0.10, 0.05), Color(0.10, 0.16, 0.10)]
	var c: Color = _l.body
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h, 0, _dp, c, ALL & ~BOTTOM, true)
	box(0, _w, _h - 0.025, _h, 0, _dp, _l.top)
	var cols := maxi(4, int((_w - 0.06) / 0.105))
	var rows := maxi(5, int((_h - 0.10) / 0.115))
	var dx := (_w - 0.06) / cols
	var dy := (_h - 0.10) / rows
	for q in rows:
		var y := 0.06 + q * dy
		for z: float in [0.03, _dp - 0.045]:
			box(0.03, _w - 0.03, y - 0.012, y, z, z + 0.018, c, TOP | FRONT | BOTTOM)
		for p in cols:
			if rng.randf() < 0.34:
				continue
			var x := 0.03 + (p + 0.5) * dx
			var glass := Color(St.pick(rng, GLASS), K.ENAMEL / 255.0)
			thing("wine")
			rod(Vector3(x, y + 0.038, 0.02), Vector3(x, y + 0.038, _dp - 0.10), 0.036, glass, 7)
			rod(Vector3(x, y + 0.038, _dp - 0.10), Vector3(x, y + 0.038, _dp - 0.02), 0.015, glass, 6)
			detail(true)
			turned_out(x, y + 0.038, _dp - 0.02, [Vector2(0.017, -0.02), Vector2(0.017, 0.004), Vector2(0.0, 0.005)], 6, Color(St.pick(rng, [Color(0.44, 0.08, 0.10), Color(0.62, 0.52, 0.26), Color(0.12, 0.12, 0.13)]), K.ENAMEL / 255.0))
			detail(false)
			done()


func _keg() -> void:
	var c := Color(0.70, 0.71, 0.72, K.BRUSHED / 255.0)
	var n: int = _opt("stack", 1)
	var h := _h / n
	for q in n:
		var y := h * q
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.88, y), Vector2(0.88, y + 0.05), Vector2(0.94, y + 0.07), Vector2(1.0, y + h * 0.30), Vector2(0.98, y + h * 0.33), Vector2(1.0, y + h * 0.36), Vector2(1.0, y + h * 0.62),
			Vector2(0.98, y + h * 0.65), Vector2(1.0, y + h * 0.68), Vector2(0.94, y + h - 0.08), Vector2(0.88, y + h - 0.06), Vector2(0.88, y + h - 0.004), Vector2(0.82, y + h - 0.004), Vector2(0.80, y + h - 0.05), Vector2(0.0, y + h - 0.05)], 16, c, _w * 0.5, _dp * 0.5)


## Slate, felt and six pockets.
func _pool() -> void:
	var c: Color = _l.body
	var felt := Color(St.pick(rng, [Color(0.06, 0.34, 0.18), Color(0.06, 0.34, 0.18), Color(0.10, 0.22, 0.44), Color(0.46, 0.08, 0.10)]), K.CLOTH / 255.0)
	var y0 := _h - 0.20
	box(0.05, _w - 0.05, y0, _h - 0.03, 0.05, _dp - 0.05, c, SIDES | BOTTOM)
	for x: float in [0.28, _w - 0.28]:
		for z: float in [0.26, _dp - 0.26]:
			turned(x, z, [Vector2(0.055, 0.0), Vector2(0.075, 0.03), Vector2(0.055, 0.10), Vector2(0.085, 0.30), Vector2(0.06, 0.44), Vector2(0.095, y0)], 10, c)
	flat(0.10, _w - 0.10, 0.10, _dp - 0.10, _h - 0.045, felt)
	for z: float in [0.0, _dp - 0.115]:
		for x: float in [0.0, _w * 0.5]:
			soft(x + 0.055, x + _w * 0.5 - 0.055, _h - 0.05, _h, z, z + 0.115, 0.012, c)
			var f := z + 0.115 if z < 0.1 else z
			box(x + 0.10, x + _w * 0.5 - 0.10, _h - 0.05, _h - 0.008, f - 0.03, f + 0.03, felt, SIDES | TOP)
	for x: float in [0.0, _w - 0.115]:
		soft(x, x + 0.115, _h - 0.05, _h, 0.055, _dp - 0.055, 0.012, c)
		var f := x + 0.115 if x < 0.1 else x
		box(f - 0.03, f + 0.03, _h - 0.05, _h - 0.008, 0.10, _dp - 0.10, felt, SIDES | TOP)
	for x: float in [0.075, _w * 0.5, _w - 0.075]:
		for z: float in [0.07, _dp - 0.07]:
			turned(x, z, [Vector2(0.066, _h - 0.02), Vector2(0.066, _h + 0.003), Vector2(0.052, _h + 0.003), Vector2(0.046, _h - 0.03), Vector2(0.0, _h - 0.03)], 10, Color(0.05, 0.05, 0.05, K.LEATHER / 255.0))
	detail(true)
	const BALLS := [Color(0.90, 0.88, 0.80), Color(0.86, 0.66, 0.10), Color(0.10, 0.18, 0.46), Color(0.70, 0.10, 0.08), Color(0.30, 0.12, 0.40), Color(0.84, 0.34, 0.08), Color(0.06, 0.32, 0.16),
		Color(0.40, 0.08, 0.08), Color(0.04, 0.04, 0.04)]
	for b: Color in BALLS:
		if rng.randf() < 0.7:
			var x := rng.randf_range(0.22, _w - 0.22)
			var z := rng.randf_range(0.22, _dp - 0.22)
			var y := _h - 0.045
			thing("pool_ball")
			turned(x, z, [Vector2(0.0, y), Vector2(0.021, y + 0.009), Vector2(0.0285, y + 0.0285), Vector2(0.021, y + 0.048), Vector2(0.0, y + 0.057)], 8, Color(b, K.ENAMEL / 255.0))
			done()
	var a := Vector3(rng.randf_range(0.3, _w * 0.4), _h + 0.012, rng.randf_range(0.2, _dp - 0.2))
	thing("pool_cue")
	rod(a, Vector3(a.x + 1.42, _h + 0.012, clampf(a.z + rng.randf_range(-0.4, 0.4), 0.1, _dp - 0.1)), 0.010, Color(0.78, 0.62, 0.40, K.MAPLE / 255.0), 6)
	done()
	detail(false)


func _pingpong() -> void:
	var c := Color(St.pick(rng, [Color(0.07, 0.26, 0.20), Color(0.09, 0.20, 0.42)]), K.PAINT / 255.0)
	var white := Color(0.90, 0.90, 0.88, K.PAINT / 255.0)
	box(0, _w, _h - 0.022, _h, 0, _dp, c)
	for z: float in [0.0, _dp * 0.5 - 0.004, _dp - 0.02]:
		flat(0, _w, z, z + (0.008 if z > 0.1 and z < _dp - 0.1 else 0.02), _h + 0.001, white)
	for x: float in [0.0, _w - 0.02]:
		flat(x, x + 0.02, 0, _dp, _h + 0.001, white)
	for x: float in [0.35, _w - 0.35]:
		for z: float in [0.16, _dp - 0.16]:
			box(x - 0.018, x + 0.018, 0, _h - 0.022, z - 0.018, z + 0.018, _l.body, SIDES)
		box(x - 0.012, x + 0.012, _h - 0.10, _h - 0.06, 0.16, _dp - 0.16, _l.body, SIDES | BOTTOM)
	quad(Vector3(_w * 0.5, _h, -0.10), Vector3(_w * 0.5, _h, _dp + 0.10), Vector3(_w * 0.5, _h + 0.15, _dp + 0.10), Vector3(_w * 0.5, _h + 0.15, -0.10), Vector3.RIGHT, Color(0.16, 0.17, 0.18, K.MESH / 255.0),
		Vector2(0, 0), Vector2(_dp + 0.2, 0), Vector2(_dp + 0.2, 0.15), Vector2(0, 0.15))
	box(_w * 0.5 - 0.002, _w * 0.5 + 0.002, _h + 0.142, _h + 0.152, -0.10, _dp + 0.10, white)
	detail(true)
	for q in 2:
		var x := _w * (0.18 if q == 0 else 0.80)
		var z := rng.randf_range(0.3, _dp - 0.3)
		thing("ping_pong_paddle")
		turned(x, z, [Vector2(0.078, _h + 0.002), Vector2(0.078, _h + 0.014), Vector2(0.0, _h + 0.014)], 12, Color(St.pick(rng, [Color(0.62, 0.08, 0.07), Color(0.07, 0.07, 0.07)]), K.PEBBLED / 255.0))
		rod(Vector3(x + 0.07, _h + 0.008, z), Vector3(x + 0.17, _h + 0.008, z), 0.011, Color(0.74, 0.56, 0.36, K.MAPLE / 255.0), 6)
		done()
	detail(false)


func _foosball() -> void:
	var c: Color = _l.body
	box(0.0, _w, _h - 0.30, _h, 0.0, 0.03, c, ALL)
	box(0.0, _w, _h - 0.30, _h, _dp - 0.03, _dp, c, ALL)
	for x: float in [0.0, _w - 0.08]:
		box(x, x + 0.08, _h - 0.30, _h, 0.03, _dp - 0.03, c, ALL)
	flat(0.08, _w - 0.08, 0.03, _dp - 0.03, _h - 0.12, Color(0.10, 0.40, 0.20, K.PAINT / 255.0))
	flat(0.0, _w, 0.0, _dp, _h - 0.30, c.darkened(0.2), false)
	for p in _corners(0.08):
		post(Vector3(p.x, 0, p.y), Vector2(0.045, 0.045), Vector3(p.x, _h - 0.30, p.y), Vector2(0.055, 0.055), c)
	detail(true)
	for q in 8:
		var x := lerpf(0.18, _w - 0.18, q / 7.0)
		var out := 0.14 if q % 2 == 0 else -0.14
		var team := Color(0.66, 0.10, 0.08, K.PLASTIC / 255.0) if q % 2 == 0 else Color(0.10, 0.20, 0.52, K.PLASTIC / 255.0)
		rod(Vector3(x, _h - 0.05, -0.12), Vector3(x, _h - 0.05, _dp + 0.12), 0.008, St.CHROME, 5)
		rod(Vector3(x, _h - 0.05, _dp + 0.12 if out > 0.0 else -0.12), Vector3(x, _h - 0.05, _dp + 0.22 if out > 0.0 else -0.22), 0.016, Color(0.08, 0.08, 0.08, K.PLASTIC / 255.0), 6)
		var n: int = [1, 2, 3, 5, 5, 3, 2, 1][q]
		for m in n:
			var z := lerpf(0.03, _dp - 0.03, (m + 1.0) / (n + 1.0))
			box(x - 0.010, x + 0.010, _h - 0.115, _h - 0.015, z - 0.015, z + 0.015, team, ALL)
	detail(false)


func _darts() -> void:
	# The open cabinet, and the board in it.
	soft(0, _w, 0, _h, 0, 0.018, 0.004, _l.body)
	var x := _w * 0.5
	var y := _h * 0.5
	var rings := [[0.226, Color(0.07, 0.07, 0.07)], [0.170, Color(0.72, 0.66, 0.50)], [0.162, Color(0.60, 0.10, 0.08)], [0.152, Color(0.72, 0.66, 0.50)], [0.107, Color(0.08, 0.32, 0.16)], [0.097, Color(0.12, 0.11, 0.10)],
		[0.016, Color(0.08, 0.32, 0.16)], [0.007, Color(0.60, 0.10, 0.08)]]
	for q in rings.size():
		var r: float = rings[q][0]
		turned_out(x, y, 0.018, [Vector2(r, 0.0), Vector2(r, 0.016 + q * 0.0012), Vector2(0.0, 0.016 + q * 0.0012)], 20, Color(rings[q][1], K.CORK / 255.0))
	detail(true)
	for q in rng.randi_range(0, 3):
		var p := Vector2(rng.randfn(0.0, 0.06), rng.randfn(0.0, 0.06))
		thing("dart")
		rod(Vector3(x + p.x, y + p.y, 0.03), Vector3(x + p.x, y + p.y - 0.01, 0.13), 0.004, St.BRASS, 5)
		box(x + p.x - 0.012, x + p.x + 0.012, y + p.y - 0.012, y + p.y - 0.010, 0.12, 0.16, Color(0.72, 0.12, 0.10, K.PLASTIC / 255.0), ALL)
		done()
	detail(false)


func _weights() -> void:
	var c: Color = _l.body
	var x := _w * 0.5
	var pad := Color(0.09, 0.09, 0.10, K.LEATHER / 255.0)
	soft(x - 0.14, x + 0.14, 0.40, 0.47, 0.18, _dp, 0.02, pad)
	for z: float in [0.26, _dp - 0.12]:
		box(x - 0.025, x + 0.025, 0.0, 0.40, z - 0.025, z + 0.025, c, SIDES)
		box(x - 0.24, x + 0.24, 0.0, 0.05, z - 0.025, z + 0.025, c)
	box(x - 0.025, x + 0.025, 0.33, 0.38, 0.26, _dp - 0.12, c)
	for s: float in [-0.45, 0.45]:
		box(x + s - 0.025, x + s + 0.025, 0.0, _h - 0.06, 0.10, 0.15, c, ALL)
		box(x + s - 0.025, x + s + 0.025, 0.0, 0.05, 0.0, 0.50, c)
	box(x - 0.45, x + 0.45, 0.28, 0.33, 0.10, 0.15, c)
	rod(Vector3(0.0, _h - 0.04, 0.18), Vector3(_w, _h - 0.04, 0.18), 0.014, St.CHROME, 8)
	for s: float in [-1.0, 1.0]:
		var n := rng.randi_range(1, 3)
		for q in n:
			var p := x + s * (0.55 + q * 0.045)
			rod(Vector3(p - 0.018, _h - 0.04, 0.18), Vector3(p + 0.018, _h - 0.04, 0.18), 0.20 - 0.03 * q, St.BLACK_IRON, 16)
			for e: float in [-0.018, 0.018]:
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.5 if e < 0.0 else -PI * 0.5), Vector3(p + e, _h - 0.04, 0.18)), func():
					turned(0, 0, [Vector2(0.20 - 0.03 * q, 0.0), Vector2(0.0, 0.002)], 16, St.BLACK_IRON))
	detail(true)
	for q in 3:
		var z := _dp - 0.25 - q * 0.22
		thing("dumbbell")
		rod(Vector3(0.10, 0.06, z), Vector3(0.34, 0.06, z), 0.013, St.CHROME, 6)
		for e: float in [0.10, 0.28]:
			rod(Vector3(e, 0.06, z), Vector3(e + 0.06, 0.06, z), 0.055, St.BLACK_IRON, 8)
		done()
	detail(false)


func _treadmill() -> void:
	var c: Color = _l.body
	soft(0.02, _w - 0.02, 0.04, 0.20, 0.05, _dp, 0.03, c)
	flat(0.13, _w - 0.13, 0.30, _dp - 0.03, 0.2015, Color(0.07, 0.07, 0.07, K.PEBBLED / 255.0))
	soft(0.02, _w - 0.02, 0.05, 0.27, 0.0, 0.30, 0.04, c.darkened(0.15))
	for x: float in [0.06, _w - 0.06]:
		post(Vector3(x, 0.18, 0.36), Vector2(0.022, 0.035), Vector3(x, _h - 0.08, 0.24), Vector2(0.022, 0.03), c)
		bar([Vector3(x, _h - 0.14, 0.24), Vector3(x, _h - 0.18, 0.70)], 0.020, Color(0.08, 0.08, 0.08, K.PEBBLED / 255.0), 7)
	soft(0.03, _w - 0.03, _h - 0.14, _h, 0.14, 0.28, 0.025, c)
	print_front(_w * 0.28, _w * 0.72, _h - 0.11, _h - 0.03, 0.281, Color(0.5, 0.5, 0.5, K.CONTROLS / 255.0))


func _bag() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(1.0, 0.0), Vector2(1.0, 0.20), Vector2(0.80, 0.34), Vector2(0.22, 0.38), Vector2(0.20, 0.60)], 16, Color(0.10, 0.10, 0.11, K.PEBBLED / 255.0), _w * 0.5, _dp * 0.5)
	turned(x, z, [Vector2(0.0, 0.58), Vector2(0.145, 0.60), Vector2(0.17, 0.70), Vector2(0.17, _h - 0.08), Vector2(0.13, _h - 0.01), Vector2(0.0, _h)], 14, _l.body)
	for y: float in [0.86, _h - 0.30]:
		turned(x, z, [Vector2(0.1705, y), Vector2(0.172, y + 0.01), Vector2(0.172, y + 0.05), Vector2(0.1705, y + 0.06)], 14, Color(0.80, 0.78, 0.70, K.PLASTIC / 255.0))
