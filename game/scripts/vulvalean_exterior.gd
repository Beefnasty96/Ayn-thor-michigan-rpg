class_name VulvaleanExterior
extends McFatExterior
## The outside of the Vulvaleans and Family Steal Mechanics on a tile: the band over the bays with the name on
## it, the sign by the road, posts beside the doors, tires, drums and cars that wait. Drawn in the tile's
## coordinates like McFatExterior. Safe on worker threads.

const CONCRETE := Color(0.62, 0.61, 0.58, K.TERRAZZO / 255.0)

var _vv: Dictionary
var _lay: Dictionary
var _land: Dictionary
var _occ: Dictionary


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if (t.get("vv", []) as Array).is_empty():
		return {}
	var near := VulvaleanExterior.new()
	var tall := VulvaleanExterior.new()
	for o: VulvaleanExterior in [near, tall]:
		o._land = t
		o._occ = occ
	for vv: Dictionary in t.vv:
		var plan: Dictionary = plans[vv.bi]
		if plan.is_empty():
			continue
		for u: Dictionary in plan.get("units", []):
			if u.kind == "mechanic":
				vv.lay = u.lay
		if (vv.lay as Dictionary).is_empty():
			continue
		for o: VulvaleanExterior in [near, tall]:
			o.rng.seed = int(vv.seed)
			o._begin(vv, plan)
		near._front(plan)
		tall._road_sign()
		near._yard(plan)
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(),
		"tris": [near.main.v, near.main.idx], "walls": solid_}               # for RoofAccess
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


func _begin(vv: Dictionary, plan: Dictionary) -> void:
	_vv = vv
	_lay = vv.lay
	_floor = plan.floor
	_l = {"theme": 0, "shop": vv.brand}
	shop = vv.brand


## Draw on the front wall from here on: x from the middle of q0..q1 to the right as you look at it.
func _on_front(q0: float, q1: float) -> void:
	_face(Vulvalean.point(_lay, 0.0, (q0 + q1) * 0.5), _floor, -(_lay.into as Vector2))


## Is the lobby at the left as you look at the front?
func _lobby_left() -> bool:
	return McFatface.right_of(-(_lay.into as Vector2)).dot(_lay.along) < 0.0


# ------------------------------------------------------------------ the front

func _front(plan: Dictionary) -> void:
	var b: Dictionary = _land.vec.buildings[_vv.bi]
	var long: float = _lay.long
	var top := float(b.e if b.has("g") else b.t) - _floor
	var door := 0.0
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") == "bay":
			door = maxf(door, d.h)
			_beside_door(d)
		elif d.get("use", "") == "back":
			_face(d.c, _floor, -(d["in"] as Vector2))
			detail(true)
			soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
			detail(false)
	# A band from over the doors to over the edge of the roof.
	var y0 := maxf(door, 2.65) + 0.30
	var y1 := clampf(top + 0.25, y0 + 1.0, y0 + (1.75 if not _vv.tall else 1.4))
	var out := 0.14
	_on_front(0.0, long)
	var half := long * 0.5
	var band := _c("main") if shop == 0 or int(_vv.seed) % 3 != 0 else _c("light")
	box(-half - 0.02, half + 0.02, y0, y1, -0.05, out, band, ALL & ~BACK)
	box(-half - 0.02, half + 0.02, y1, y1 + 0.07, -0.22, out + 0.04, Color(0.80, 0.80, 0.78, K.STEEL / 255.0), ALL)
	box(-half - 0.03, half + 0.03, y0 + 0.05, y0 + 0.17, out, out + 0.02, _c("second"), ALL & ~BACK)
	if y1 > top:
		box(-half, half, top - 0.1, y1, -0.20, -0.05, Color(0.55, 0.55, 0.53, K.PAINT / 255.0), BACK | LEFT | RIGHT)
	# The name, what they do, and the drop or the family: from the lobby's end.
	var room := y1 - y0 - 0.26
	var middle := (y0 + 0.17 + y1) * 0.5
	var left := -1.0 if _lobby_left() else 1.0
	var h := minf(room, 1.35)
	var name_w := minf(h * 5.0, (long - 0.5) * (0.62 if long > 9.5 else 1.0))
	h = name_w * 0.2
	var face := long > 7.0 + name_w * 0.2
	var pad := h * 1.05 if face else 0.0
	var x := left * (half - 0.3 - name_w * 0.5 - pad)
	if long <= 9.5:
		x = left * -pad * 0.5
	_lit_box(x, middle, name_w, h, out)
	brand_sign(x - name_w * 0.5, x + name_w * 0.5, middle - h * 0.5, middle + h * 0.5, out + 0.115)
	if face:
		var fx := x + left * (name_w * 0.5 + pad * 0.5 + 0.03)
		_lit_box(fx, middle, h, h, out)
		emblem(fx - h * 0.5, fx + h * 0.5, middle - h * 0.5, middle + h * 0.5, out + 0.115)
	var rest := long - name_w - pad - 1.1
	if rest > 2.0:
		var w := clampf(rest * 0.8, 1.9, minf(4.8, room * 4.0))
		var wx := -left * (half - 0.45 - rest * 0.5)
		_lit_box(wx, middle, w, w * 0.25, out)
		strip(wx - w * 0.5, wx + w * 0.5, middle - w * 0.125, middle + w * 0.125, out + 0.115, K.VV_OUT if shop == 0 else K.FS_OUT, int(_vv.type))
	# A poster between the lobby and the first bay, and one at the far end.
	detail(true)
	for q: float in ([_lay.lobby, long - 0.02] if float(_lay.lobby) > 0.0 else []):
		var pier := 0.62
		var bay: Array = _lay.bays[0]
		var free := (float(bay[1]) - float(bay[0]) - Vulvalean.DOOR_WIDE) * 0.5
		if free < 0.5 or q > long - 0.5:
			continue
		_on_front(q + 0.05, q + 0.05 + minf(pier, free - 0.05))
		var pw := minf(pier, free - 0.05) * 0.5
		box(-pw, pw, 1.15, 1.15 + pw * 2.0, 0.0, 0.03, BLACK, ALL & ~BACK)
		quarter(-pw + 0.02, pw - 0.02, 1.17, 1.13 + pw * 2.0, 0.032, K.VV_POSTERS, shop * 2 + rng.randi() % 2)
	detail(false)
	if not _vv.share and not _vv.tall:
		_cap(b, top)


func _lit_box(x: float, y: float, w: float, h: float, z: float) -> void:
	box(x - w * 0.5 - 0.03, x + w * 0.5 + 0.03, y - h * 0.5 - 0.03, y + h * 0.5 + 0.03, z, z + 0.11, DARK_STEEL, ALL & ~BACK)


## An edge of sheet metal round the roof.
func _cap(b: Dictionary, top: float) -> void:
	var ring := InteriorBuilder._ring(b)
	var area := InteriorBuilder._signed_area(ring)
	var walls := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < 0.05:
			continue
		var e := (p1 - p0) / seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		walls.append({"q": q, "a": p0, "b": p1, "seg": seg, "out": out, "free": not InteriorBuilder._inside_other(_occ, (p0 + p1) * 0.5 + out, _vv.bi) and out.dot(_lay.into) > -0.9})
	var c: Color = _c("main") if shop == 0 else [_c("second"), Color(0.45, 0.40, 0.34, K.STEEL / 255.0)][int(_vv.seed) / 5 % 2]
	_sweep(ring, area, walls, [Vector2(0.0, top - 0.16), Vector2(0.05, top - 0.16), Vector2(0.05, top + 0.12), Vector2(-0.18, top + 0.12), Vector2(-0.18, top)], c)


## Yellow posts and a lamp at a door for cars.
func _beside_door(d: Dictionary) -> void:
	var out: Vector2 = -(d["in"] as Vector2)
	var half: float = d.w * 0.5
	for s: float in [-1.0, 1.0]:
		var p: Vector2 = d.c + d.e * s * (half + 0.33) + out * 0.42
		var y := MapTileBuilder.height_at(_land, p.x, p.y)
		_face(p, y, out)
		turned(0.0, 0.0, [Vector2(0.075, -0.3), Vector2(0.075, 1.02), Vector2(0.05, 1.08), Vector2(0.0, 1.10)], 9, Color(0.90, 0.70, 0.08, K.PAINT / 255.0))
		bump(-0.07, 0.07, 0.0, 1.05, -0.07, 0.07)
	_face(d.c, _floor, out)
	# A frame round the opening.
	var frame := Color(0.32, 0.33, 0.34, K.STEEL / 255.0)
	for s: float in [-1.0, 1.0]:
		box(minf(s * half, s * (half + 0.09)), maxf(s * half, s * (half + 0.09)), 0.0, float(d.h) + 0.09, -0.02, 0.035, frame, ALL & ~BACK)
	box(-half, half, d.h, float(d.h) + 0.09, -0.02, 0.035, frame, ALL & ~BACK)
	detail(true)
	soft(-0.16, 0.16, float(d.h) + 0.12, float(d.h) + 0.24, 0.0, 0.26, 0.02, DARK_STEEL)
	detail(false)


# ------------------------------------------------------------------ around it

func _is_free(p: Vector2, r: float, road := 0.6) -> bool:
	if not Rect2(3, 3, McFatface.TILE - 6, McFatface.TILE - 6).has_point(p):
		return false
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r) * 0.7, Vector2(-r, r) * 0.7, Vector2(r, -r) * 0.7, Vector2(-r, -r) * 0.7]:
		if InteriorBuilder._inside_other(_occ, p + o, -1):
			return false
	return not _on_road(_land, p, road)


## Cars that wait for their turn, and what didn't fit inside.
func _yard(plan: Dictionary) -> void:
	var into: Vector2 = _lay.into
	var along: Vector2 = _lay.along
	var doors := InteriorBuilder.all_doors(plan)
	# Some way before the front, beside the way into the bays.
	var spots := []
	var x := 1.4
	while x < float(_lay.long) - 1.0:
		for far: float in [8.5, 11.5]:
			spots.append(Vulvalean.point(_lay, -far, x))
		x += 3.0
	var cars := 0
	var most := clampi(int(float(_lay.long) / 7.0), 1, 4) if not _vv.share else 1
	while not spots.is_empty() and cars < most:
		var p: Vector2 = spots.pop_at(rng.randi() % spots.size())
		if rng.randf() < 0.75 and _is_free(p, 2.6, 1.6) and p.distance_to(_vv.get("sign_at", Vector2.INF)) > 3.6 and _flat_enough(p, into, 2.2):
			var o := {}
			if int(_vv.type) == Vulvalean.BODY and rng.randf() < 0.6:
				o["bent"] = rng.randf_range(0.5, 1.0)
			_park(p, into if rng.randf() < 0.7 else -into, o)
			cars += 1
			# The one behind it would stand in it.
			spots = spots.filter(func(q): return q.distance_to(p) > 5.0 or absf((q - p).dot(into)) < 1.0 and q.distance_to(p) > 2.8)
	# Beside the building, off the way.
	var things := ["v_tirestack", "v_tirestack", "v_trash", "v_drum", "v_tirestack"]
	if shop == 1:
		things.append_array(["v_blocks", "v_exhausts", "v_drums", "v_converters", "v_tirestack", "v_bumpers"])
	if int(_vv.type) == Vulvalean.TIRES:
		things.append_array(["v_tireshow", "v_tireshow", "v_tirerack", "v_tirestack"])
	if _vv.share:
		things = things.slice(0, 2)
	var piers := []
	for k in _lay.bays.size():
		piers.append(float(_lay.bays[k][0]))
	piers.append(float(_lay.long) - 0.4)
	for q: float in piers:
		if rng.randf() < (0.35 if shop == 0 else 0.6):
			_set_down(things[rng.randi() % (mini(4, things.size()) if int(_vv.type) != Vulvalean.TIRES else things.size())], Vulvalean.point(_lay, -0.75, q), -into, doors)
	if _vv.share:
		return
	var ring := InteriorBuilder._ring(_land.vec.buildings[_vv.bi])
	var area := InteriorBuilder._signed_area(ring)
	var left := 2 + rng.randi() % 3 + shop * 3
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var seg := a.distance_to(c)
		var e := (c - a).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if seg < 4.0 or out.dot(into) < -0.5:
			continue
		var s := rng.randf_range(1.6, 3.5)
		while s < seg - 1.6 and left > 0:
			if _set_down(things[rng.randi() % things.size()], a + e * s + out * 0.12, out, doors):
				left -= 1
			s += rng.randf_range(3.0, 7.0)


func _flat_enough(p: Vector2, d: Vector2, r: float) -> bool:
	var y := [MapTileBuilder.height_at(_land, p.x, p.y), MapTileBuilder.height_at(_land, p.x + d.x * r, p.y + d.y * r), MapTileBuilder.height_at(_land, p.x - d.x * r, p.y - d.y * r),
		MapTileBuilder.height_at(_land, p.x + d.y * 0.9, p.y - d.x * 0.9), MapTileBuilder.height_at(_land, p.x - d.y * 0.9, p.y + d.x * 0.9)]
	return y.max() - y.min() < 0.55


func _park(p: Vector2, nose: Vector2, o: Dictionary) -> void:
	var y1 := MapTileBuilder.height_at(_land, p.x + nose.x * 1.4, p.y + nose.y * 1.4)
	var y0 := MapTileBuilder.height_at(_land, p.x - nose.x * 1.4, p.y - nose.y * 1.4)
	_face(p, (y0 + y1) * 0.5 + 0.01, nose.rotated(rng.randf_range(-0.08, 0.08)))
	at = at * Transform3D(Basis(Vector3.RIGHT, -atan2(y1 - y0, 2.8)), Vector3.ZERO)
	_any_car(o)
	bump(-0.92, 0.92, 0.0, 1.4, -2.25, 2.25)


## One of FurnitureVulvalean's designs with its back to a wall, if nothing is in the way there.
func _set_down(id: String, p: Vector2, out: Vector2, doors: Array) -> bool:
	var d: Dictionary = {}
	for e: Dictionary in FurnitureVulvalean.DESIGNS:
		if e.id == id:
			d = e
	var size := HomeFurnish.Cat.size(rng, d)
	var c := p + out * size.z * 0.5
	for door: Dictionary in doors:
		var o: Vector2 = c - door.c
		if o.dot(door["in"]) < 0.6 and absf(o.dot(door.e)) < InteriorBuilder.door_w(door) * 0.5 + size.x * 0.5 + 0.35 and absf(o.dot(door["in"])) < 5.0:
			return false
	var side := McFatface.right_of(out)
	for s: float in [-0.5, 0.0, 0.5]:
		var q := c + side * size.x * s
		if InteriorBuilder._inside_other(_occ, q, -1) or InteriorBuilder._inside_other(_occ, q + out * size.z * 0.5, -1) or _on_road(_land, q, 0.4) or not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(q):
			return false
	var l: Dictionary = HomeFurnish.Cat.look(rng, d, "budget")
	l["shop"] = shop
	_face(p, _low(_land, c, 0.5), out)
	var keep := _l
	make(d, size, l, at * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.5, 0, 0)), rng.randi())
	_l = keep
	return true


# ------------------------------------------------------------------ the sign by the road

## Beside the road before the shop, else the one beside it: across it, for drivers from both sides.
func _road_sign() -> void:
	if _vv.share:
		return
	var long: float = _lay.long
	var into: Vector2 = _lay.into
	var along: Vector2 = _lay.along
	var ways := []           # [from, towards]
	for q: float in [0.6, long - 0.6, -2.0, long + 2.0, long * 0.5]:
		ways.append([Vulvalean.point(_lay, 0.0, q), -into])
	for p: float in [-4.0, -8.0, -1.5, -12.0]:
		ways.append([Vulvalean.point(_lay, p, -0.5), -along])
		ways.append([Vulvalean.point(_lay, p, long + 0.5), along])
	for w: Array in ways:
		var from := NAN
		for k in range(3, 75):
			var p: Vector2 = w[0] + w[1] * k * 0.6
			if InteriorBuilder._inside_other(_occ, p, -1) or not Rect2(3, 3, McFatface.TILE - 6, McFatface.TILE - 6).has_point(p):
				break
			if _on_road(_land, p, 0.9):
				from = k * 0.6
				break
		if is_nan(from) or from < 4.8:
			continue
		for back: float in [0.9, 1.6, 2.4]:
			var p: Vector2 = w[0] + w[1] * (from - back)
			if _is_free(p, 1.5, 0.9) and not _before_a_bay(p):
				_vv["sign_at"] = p
				_face(p, _low(_land, p, 0.6), McFatface.right_of(w[1]))
				_pole_sign()
				return


## Would it stand right in the way of the cars?
func _before_a_bay(p: Vector2) -> bool:
	var d := p - (_lay.at as Vector2)
	var far := -d.dot(_lay.into)
	var q := d.dot(_lay.along)
	return far > -1.0 and far < 7.0 and (_lay.bays as Array).any(func(b): return q > float(b[0]) - 0.3 and q < float(b[1]) + 0.3)


func _pole_sign() -> void:
	var w := 3.3
	var h := w * 0.2
	var d := 0.17
	var row: int = _vv.type
	if shop == 0:
		# One post, the drop on top.
		box(-0.13, 0.13, -0.6, 3.1, -0.13, 0.13, Color(0.78, 0.79, 0.80, K.STEEL / 255.0), SIDES)
		box(-0.45, 0.45, -0.6, 0.35, -0.35, 0.35, CONCRETE)
		bump(-0.3, 0.3, 0.0, 3.0, -0.3, 0.3)
		box(-1.25, 1.25, 2.45, 3.12, -d * 0.7, d * 0.7, _c("second"))
		_lines(1.20, 2.49, 3.08, d * 0.7 + 0.006, row)
		box(-w * 0.5 - 0.06, w * 0.5 + 0.06, 3.20, 3.32 + h, -d, d, _c("main"))
		_named(w * 0.5, 3.26, 3.26 + h, d + 0.006)
		box(-0.86, 0.86, 3.40 + h, 5.12 + h, -d, d, _c("light"))
		_faced(0.80, 3.46 + h, 5.06 + h, d + 0.006)
		return
	# Two posts that don't quite stand up, and boards somebody nailed to them.
	at = at * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.045, 0.045)), Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		box(s * 1.25 - 0.09, s * 1.25 + 0.09, -0.8, 4.9, -0.09, 0.09, RUST, SIDES | TOP)
		bump(s * 1.25 - 0.12, s * 1.25 + 0.12, 0.0, 3.0, -0.12, 0.12)
	box(-w * 0.5 - 0.05, w * 0.5 + 0.05, 2.95, 3.06 + h, -d, d, _c("main"))
	_named(w * 0.5, 3.0, 3.0 + h, d + 0.006)
	box(-0.82, 0.82, 3.10 + h, 4.74 + h, -d * 0.8, d * 0.8, _c("second"))
	_faced(0.77, 3.15 + h, 4.69 + h, d * 0.8 + 0.006)
	inside(Transform3D(Basis(Vector3(0, 0, 1), 0.05), Vector3(0, 2.55, 0)), func():
		box(-1.15, 1.15, -0.31, 0.31, -d * 0.6, d * 0.6, _c("light"))
		_lines(1.10, -0.275, 0.275, d * 0.6 + 0.006, row))


func _twice(what: Callable) -> void:
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), what)


func _named(x: float, y0: float, y1: float, z: float) -> void:
	_twice(func(): brand_sign(-x, x, y0, y1, z))


func _faced(x: float, y0: float, y1: float, z: float) -> void:
	_twice(func(): emblem(-x, x, y0, y1, z))


func _lines(x: float, y0: float, y1: float, z: float, row: int) -> void:
	_twice(func(): strip(-x, x, y0, y1, z, K.VV_OUT if shop == 0 else K.FS_OUT, row))
