class_name StorageBuilder
extends RefCounted
## The inside of a building of a self storage place (SelfStorage.lay()): the units with walls of sheet metal, the corridors with
## doors on both sides, the office and where people load their things. Everything stands square, so every room is a rectangle that
## draws its own walls, with holes where doors and other rooms are. What stands in them is StorageFurnish's work: the "homes" are
## "su_unit", "su_office", "su_store" (of a U-Howl), "su_load" and "su_hall". Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const Geo = InteriorBuilder.Geo
const HALF := SelfStorage.WALL * 0.5
const LAMP := Color(0.97, 0.97, 0.92, S.F_PAINTED / 255.0)
const SHEETS := [Color(0.80, 0.80, 0.78), Color(0.86, 0.85, 0.81), Color(0.70, 0.72, 0.73), Color(0.78, 0.75, 0.68)]

var sto: Dictionary
var plan: Dictionary
var fr: InteriorBuilder.Frame
var g: Geo
var z: float
var rooms := []                       ## {"r": Rect2, "what": "unit"/"hall"/"load"/"office", "top", "n": number of the unit}
var gaps := []                        ## holes: {"side": the side of the building or -1, "line": x or y, "a": 0 along x or 1, "t0", "t1", "h"}
var homes := []


static func build(b: Dictionary, _t: Dictionary, plan_: Dictionary) -> Dictionary:
	var it := StorageBuilder.new()
	it.sto = b.sto
	it.plan = plan_
	return it._build()


func _build() -> Dictionary:
	fr = SelfStorage.frame(sto)
	g = Geo.new(fr)
	z = plan.floor
	var high: float = float(sto.high) - 0.08
	var hall_top := minf(high, SelfStorage.CEILING)
	if (sto.office as Rect2).has_area():
		rooms.append({"r": sto.office, "what": "office", "top": minf(high, 3.4 if int(sto.kind) != SelfStorage.STORE else 4.2), "n": -1})
	if (sto.load as Rect2).has_area():
		rooms.append({"r": sto.load, "what": "load", "top": minf(high, 3.4), "n": -1})
	for r: Rect2 in sto.halls:
		rooms.append({"r": r, "what": "hall", "top": hall_top, "n": -1})
	for k in (sto.units as Array).size():
		rooms.append({"r": sto.units[k].r, "what": "unit", "top": sto.units[k].top, "n": k})
	_find_gaps()
	for m: Dictionary in rooms:
		_room(m)
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		InteriorBuilder._front_steps(g, d, z)
	for d: Dictionary in plan.get("inside", []):
		_jamb(d)
		_number(d)
	_homes()
	var res := g.result()
	if res.is_empty():
		return {}
	res["floors"] = 1
	res["closed"] = 0
	res["homes"] = homes
	res["over"] = null                      # (each unit is furnished by itself: FurnitureStreamer)
	res["windows"] = []
	if plan.has("roof"):
		res["ladder"] = plan.roof.instead
	return res


## Every door is a hole in the walls on both sides of it.
func _find_gaps() -> void:
	for d: Dictionary in InteriorBuilder.all_doors(plan) + plan.get("inside", []):
		var c := fr.to_f(d.c)
		var n := fr.dir_f(d["in"])
		var a := 0 if absf(n.y) > 0.5 else 1
		var half := InteriorBuilder.door_w(d) * 0.5
		gaps.append({"a": a, "line": c[1 - a], "t0": c[a] - half, "t1": c[a] + half, "h": InteriorBuilder.door_h(d)})
	# From the office to where people load, and to the corridors.
	if (sto.office as Rect2).has_area():
		var o: Rect2 = sto.office
		if (sto.load as Rect2).has_area():
			var y: float = o.end.y if o.position.y < sto.load.position.y else o.position.y
			gaps.append({"a": 0, "line": y, "t0": o.end.x * 0.62, "t1": o.end.x * 0.62 + 1.1, "h": 2.15})
		if sto.has("core"):
			var from := maxf(sto.core.position.y, o.position.y) + 0.3
			var to := minf(sto.core.end.y, o.end.y) - 0.3
			if to - from > 1.2:
				var mid := (from + to) * 0.5
				gaps.append({"a": 1, "line": o.end.x, "t0": mid - 0.6, "t1": mid + 0.6, "h": 2.15})


func _p(x: float, y: float, h: float) -> Vector3:
	var u := fr.to_uv(Vector2(x, y))
	return Vector3(u.x, z + h, u.y)


func _colors(m: Dictionary) -> Array:
	var rnd := int(sto.site.seed)
	var brand: Array = SelfStorage.BRANDS[sto.site.brand]
	match String(m.what):
		"office":
			return [S.tint(S.PAINT, Color(0.90, 0.88, 0.82).lerp(brand[2], 0.06)), S.tint(S.PAINT, (brand[2] as Color).lerp(Color(0.8, 0.8, 0.78), 0.18)), S.tint(S.VCT if rnd % 3 != 0 else S.CARPET_TILES, Color(0.66, 0.65, 0.62)), S.tint(S.CEILING_2X4, Color(0.88, 0.88, 0.86))]
		"load", "hall":
			return [S.tint(S.BOX_RIB, Color(0.88, 0.88, 0.86)), S.tint(S.BOX_RIB, Color(0.88, 0.88, 0.86)), S.tint(S.CONCRETE_FLOOR if rnd % 2 == 0 else S.EPOXY, Color(0.60, 0.60, 0.58)), S.tint(S.METAL_DECK, Color(0.74, 0.75, 0.75))]
	var sheet: Color = SHEETS[rnd / 7 % SHEETS.size()]
	var layer: int = [S.BOX_RIB, S.BOX_RIB, S.CORRUGATED, S.GROOVE_PANEL if rnd % 5 == 0 else S.BOX_RIB][rnd / 3 % 4]
	return [S.tint(layer, sheet), S.tint(layer, sheet), S.tint(S.CONCRETE_FLOOR, Color(0.56, 0.55, 0.53)), S.tint(S.METAL_DECK, Color(0.70, 0.71, 0.71))]


func _room(m: Dictionary) -> void:
	var r: Rect2 = m.r
	var c := _colors(m)
	var ring := fr.rect_uv(r)
	g.flat(ring, z, true, c[2], true)
	g.flat(ring, z + float(m.top), false, c[3], false)
	for side in 4:
		_wall(m, side, c)
	if m.what in ["hall", "load", "office"]:
		_lamps(m)


func _wall(m: Dictionary, side: int, c: Array) -> void:
	var r: Rect2 = m.r
	var a := 0 if side in [0, 2] else 1
	var line: float = [r.position.y, r.end.x, r.end.y, r.position.x][side]
	var t0 := r.position[a]
	var t1 := r.end[a]
	var last: float = [0.0, sto.long, sto.wide, 0.0][side]
	var outside := absf(line - last) < 0.02
	if side == 3 and outside and int((plan.facade.walls[3] as Dictionary).n) > 0:
		_front(m, c)
		return
	var inward: float = [1.0, -1.0, -1.0, 1.0][side]
	var at := line + (HALF * inward if not outside else 0.0)
	# What is open: doors up to their height, other rooms all the way (a corridor or where people load, never a unit).
	var holes := []
	for o: Dictionary in gaps:
		if o.a == a and absf(float(o.line) - line) < 0.03 and float(o.t1) > t0 and float(o.t0) < t1:
			holes.append([maxf(o.t0, t0), minf(o.t1, t1), o.h])
	if m.what in ["hall", "load"]:
		for o: Dictionary in rooms:
			if not is_same(o, m) and o.what in ["hall", "load"]:
				var other: float = [o.r.end.y, o.r.position.x, o.r.position.y, o.r.end.x][side]
				if absf(other - line) < 0.03:
					var x0 := maxf(t0, o.r.position[a])
					var x1 := minf(t1, o.r.end[a])
					if x1 - x0 > 0.05:
						holes.append([x0, x1, minf(o.top, m.top)])
	holes.sort_custom(func(x, y): return x[0] < y[0])
	var t := t0
	for h: Array in holes:
		_face(m, side, at, t, h[0], 0.0, m.top, c, inward)
		_face(m, side, at, maxf(t, h[0]), h[1], h[2], m.top, c, inward)
		t = maxf(t, h[1])
	_face(m, side, at, t, t1, 0.0, m.top, c, inward)


func _face(_m: Dictionary, side: int, at: float, t0: float, t1: float, h0: float, h1: float, c: Array, inward: float) -> void:
	if t1 - t0 < 0.01 or h1 - h0 < 0.01:
		return
	var a := 0 if side in [0, 2] else 1
	var p := Vector2(t0, at) if a == 0 else Vector2(at, t0)
	var q := Vector2(t1, at) if a == 0 else Vector2(at, t1)
	var n2 := (Vector2(0, inward) if a == 0 else Vector2(inward, 0))
	var u := fr.ex * n2.x + fr.ey * n2.y
	var split := clampf(1.1, h0, h1)
	for part: Array in [[h0, split, c[1]], [split, h1, c[0]]]:
		if float(part[1]) - float(part[0]) > 0.005:
			g.quad(_p(p.x, p.y, part[0]), _p(q.x, q.y, part[0]), _p(q.x, q.y, part[1]), _p(p.x, p.y, part[1]), Vector3(u.x, 0, u.y), part[2], true,
				Geo._uvs(t0, t1, part[0], part[1]), Vector2(1.0, RoomFinish.SKIRT_NONE))


## The front wall of an office, with its windows, as Facade has them.
func _front(m: Dictionary, c: Array) -> void:
	var w: Dictionary = plan.facade.walls[3]
	var wide: float = sto.wide
	var ring3 := fr.to_uv(Vector2(0, wide))
	var e := (fr.to_uv(Vector2.ZERO) - ring3).normalized()
	var fin := {"wall": c[0], "low": c[1], "low_h": 1.1, "skirt": RoomFinish.SKIRT_NONE}
	var r: Rect2 = m.r
	var from := wide - r.end.y            # along the wall, which runs from the right to the left
	var to := wide - r.position.y
	for pc: Array in Facade.pieces(w, InteriorBuilder.door_gaps(InteriorBuilder.all_doors(plan), 3), z, z, plan.facade.storey, z + float(m.top)):
		var x0 := maxf(pc[0], from)
		var x1 := minf(pc[1], to)
		if x1 - x0 < 0.01:
			continue
		var p := pc.duplicate()
		p[0] = x0
		p[1] = x1
		p[3] = minf(p[3], z + float(m.top))
		if p[3] - p[2] > 0.01:
			g.outer_wall(plan.facade, w, ring3 + e * x0, ring3 + e * x1, p, z, Vector3(fr.ex.x, 0, fr.ex.y), fin)


## What one sees of the thickness of the wall round a door in a corridor.
func _jamb(d: Dictionary) -> void:
	var n: Vector2 = d["in"]
	var e: Vector2 = d.e
	var h := InteriorBuilder.door_h(d)
	var half := InteriorBuilder.door_w(d) * 0.5
	var steel := Color(0.62, 0.63, 0.63, S.F_METAL / 255.0)
	for s: float in [-1.0, 1.0]:
		var a: Vector2 = d.c + e * s * half - n * (HALF + 0.01)
		var b: Vector2 = d.c + e * s * half + n * (HALF + 0.01)
		g.quad(Vector3(a.x, z, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + h, b.y), Vector3(a.x, z + h, a.y), Vector3(-e.x * s, 0, -e.y * s), steel, false, Geo._uvs(0.0, HALF * 2.0, 0.0, h))
	var p: Vector2 = d.c - e * half - n * (HALF + 0.01)
	var q: Vector2 = d.c + e * half - n * (HALF + 0.01)
	var o := n * (HALF + 0.01) * 2.0
	g.quad(Vector3(p.x, z + h, p.y), Vector3(q.x, z + h, q.y), Vector3(q.x + o.x, z + h, q.y + o.y), Vector3(p.x + o.x, z + h, p.y + o.y), Vector3.DOWN, steel, false, Geo._uvs(0.0, half * 2.0, 0.0, HALF * 2.0))


## The number over a door in a corridor.
func _number(d: Dictionary) -> void:
	var out: Vector2 = -(d["in"] as Vector2)
	var right := Vector2(out.y, -out.x)
	var h := InteriorBuilder.door_h(d) + 0.10
	var p: Vector2 = d.c + out * (HALF + 0.012)
	var n := Vector3(out.x, 0, out.y)
	var put := func(q: Vector2, more: float) -> Vector3: return Vector3(p.x + right.x * q.x + out.x * more, z + h + q.y, p.y + right.y * q.x + out.y * more)
	g.quad(put.call(Vector2(-0.24, -0.03), 0.0), put.call(Vector2(0.24, -0.03), 0.0), put.call(Vector2(0.24, 0.16), 0.0), put.call(Vector2(-0.24, 0.16), 0.0), n, Color(0.93, 0.92, 0.88, S.F_PAINTED / 255.0), false, Geo._uvs(0.0, 0.48, 0.0, 0.19))
	for l: PackedVector2Array in StorageExterior.strokes(str(d.no), 0.12, 0.42):
		g.quad(put.call(l[0], 0.004), put.call(l[1], 0.004), put.call(l[2], 0.004), put.call(l[3], 0.004), n, Color(0.10, 0.10, 0.12, S.F_PAINTED / 255.0), false, Geo._uvs(0.0, 0.1, 0.0, 0.1))


## Strip lights under the ceiling.
func _lamps(m: Dictionary) -> void:
	var r: Rect2 = m.r
	var a := 0 if r.size.x >= r.size.y else 1
	var lines := maxi(1, roundi(r.size[1 - a] / 4.5))
	var n := maxi(1, roundi(r.size[a] / 4.8))
	for l in lines:
		for k in n:
			var c := Vector2.ZERO
			c[a] = r.position[a] + r.size[a] * (k + 0.5) / n
			c[1 - a] = r.position[1 - a] + r.size[1 - a] * (l + 0.5) / lines
			var half := Vector2(0.62, 0.09) if a == 0 else Vector2(0.09, 0.62)
			g.block(fr.rect_uv(Rect2(c - half, half * 2.0)), z + float(m.top) - 0.09, z + float(m.top) - 0.005, LAMP)
			g.flat(fr.rect_uv(Rect2(c - half, half * 2.0)), z + float(m.top) - 0.09, false, LAMP, false)


# ------------------------------------------------------------------ for the furniture

func _homes() -> void:
	var halls := 0
	for m: Dictionary in rooms:
		var r: Rect2 = m.r
		var use := "su_" + String(m.what)
		var more := {}
		var id := 5000
		match String(m.what):
			"unit":
				var u: Dictionary = sto.units[m.n]
				id = m.n
				more = {"unit": m.n, "theme": u.theme, "state": u.state, "ways": u.ways, "n": u.n, "in": u["in"],
					"car": u.get("car"), "fate": Ransack.SEALED if u.state == "lock" else Ransack.SPARED if u.theme in SelfStorage.NOBODY_WANTS or StorageOddities.strange(u.theme) or u.state != "up" and int(u.seed) % 5 < 2 else Ransack.LOOTED if u.state == "up" else Ransack.PICKED}
			"office":
				if int(sto.kind) == SelfStorage.STORE or int(sto.site.brand) == SelfStorage.U_HOWL and r.get_area() > 45.0:
					use = "su_store"
			"load":
				id = 5001
			"hall":
				id = 5010 + halls
				halls += 1
		# Which parts of its sides are open.
		var open := []
		for o: Dictionary in gaps:
			for side in 4:
				var a := 0 if side in [0, 2] else 1
				var line: float = [r.position.y, r.end.x, r.end.y, r.position.x][side]
				if o.a == a and absf(float(o.line) - line) < 0.03 and float(o.t1) > r.position[a] and float(o.t0) < r.end[a]:
					open.append([side, o.t0, o.t1])
		var s := RoomSurvey.new()
		s.id = id
		s.role = "storage"
		s.frame = fr
		s.box = r.grow(-HALF - 0.01)
		s.area = s.box.get_area()
		s.height = m.top
		var e := {"room": s, "k": 0, "z": z, "c": fr.to_uv(r.get_center()), "of": SelfStorage.KIND, "use": use, "brand": sto.site.brand, "open": open, "ex": fr.ex, "half": r.size * 0.5,
			"home": sto.seed, "seed": sto.units[m.n].seed if m.n >= 0 else hash([sto.seed, use, id])}
		e.merge(more, true)
		if e.get("car") == null:
			e.erase("car")
		homes.append(e)
