class_name McFatExterior
extends GunPawnMaker          # (so that the exteriors of all chains have it all)
## The outside of the McFatface restaurants on a tile: the roof edge and signs in one of four styles,
## the drive-through with its menu, windows and arrows, tables on the terrace, and the tall sign by
## the road. Drawn in the tile's coordinates with the furniture's textures (mcfatface.gdshader).
## Safe on worker threads.

const EDGE := McFatface.HEIGHT
const PLASTER := Color(0.88, 0.86, 0.80, K.PAINT / 255.0)
const POLE := Color(0.62, 0.62, 0.60, K.STEEL / 255.0)

var _floor := 0.0                 ## of the store being drawn
var _style := 0
var _land: Dictionary             ## the tile


## {"near": ArrayMesh, "fine": ArrayMesh (small things), "tall": ArrayMesh (signs seen from afar), "shape"} or {}.
static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if (t.get("mcf", []) as Array).is_empty():
		return {}
	return _build_all(t, t.mcf, plans, occ, QueenExterior.new(), QueenExterior.new())


## near, tall: two of whoever draws them.
static func _build_all(t: Dictionary, stores: Array, plans: Array, occ: Dictionary, near: McFatExterior, tall: McFatExterior) -> Dictionary:
	for mcf: Dictionary in stores:
		var plan: Dictionary = plans[mcf.bi]
		# (Weed shops, gun stores and pawn shops know theirs by the style.)
		near.brand = 0 if mcf.get("kind", "") in InteriorBuilder.SELLERS else int(mcf.brand)
		tall.brand = near.brand
		near._land = t
		near.rng.seed = int(mcf.seed)
		tall.rng.seed = int(mcf.seed)
		if not mcf.sign.is_empty():
			tall._l = {"theme": mcf.style}
			tall._roadside(t, mcf, occ)
		if plan.is_empty():
			continue
		near._store(t, mcf, plan, occ)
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


## Draw from here on with x to the right as you look at a wall from outside, z away from it.
## at: a point of the wall, out: the way it faces.
func _face(p: Vector2, y: float, out: Vector2) -> void:
	at = Transform3D(Basis(Vector3(out.y, 0, -out.x), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(p.x, y, p.y))


## Height of what is under a place in front of a door, over the floor inside (mostly below it): the ground, or the
## steps InteriorBuilder makes. x, z as after _face(d.c, ...).
func _under(d: Dictionary, x: float, z: float) -> float:
	var p := at * Vector3(x, 0, z)
	var ground := _low(_land, Vector2(p.x, p.z), 0.2) - _floor
	var up := _floor - float(d.get("ground", _floor))
	if up <= 0.06 or d.has("stoop") or absf(x) > InteriorBuilder.STEPS_HALF or z > InteriorBuilder.steps_long(up):
		return ground
	var n := InteriorBuilder.steps_count(up)
	return maxf(ground, -up * floorf(z / InteriorBuilder.steps_long(up) * n) / n)


## The colours of the chain, and its version of a print. (WeedExterior has others.)
func _first() -> Color:
	return RED


func _second() -> Color:
	return YELLOW


func _art(skin: int) -> Color:
	return print_of(skin)


func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	_floor = plan.floor
	_style = mcf.style
	_l = {"theme": _style}
	var b: Dictionary = t.vec.buildings[mcf.bi]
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
		var mid := (p0 + p1) * 0.5
		walls.append({"q": q, "a": p0, "b": p1, "seg": seg, "out": out, "mid": mid, "free": not InteriorBuilder._inside_other(occ, mid + out * 1.0, mcf.bi)})
	var units: Array = plan.get("units", [])
	if mcf.to == Vector2.ZERO:
		# Part of a larger building: a name over its door.
		var d: Dictionary = plan
		for u: Dictionary in units:
			if u.kind == mcf.get("kind", "mcfatface"):
				d = InteriorBuilder.all_doors(plan)[int(u.door)]
		var out: Vector2 = -(d["in"] as Vector2)
		var high := float(b.e if b.has("g") else b.t) - _floor
		_face(d.c, _floor, out)
		_shopfront(minf(high, 5.4))
		return
	var high: float = 3.62 if mcf.tall else mcf.get("high", EDGE)
	_roof_edge(ring, area, walls, high, mcf.tall)
	_signs(mcf, walls, high, plan)
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		_over_door(d)
	if mcf.lane != Vector2.ZERO and not (mcf.get("way", PackedVector2Array()) as PackedVector2Array).is_empty():
		_drive_through(t, mcf, walls)
	if not mcf.tall:
		_terrace(t, mcf, walls, plan, occ)
		_roof_things(ring, mcf)


# ------------------------------------------------------------------ the roof's edge

## Points `d` meters outside a footprint, one for each corner.
static func _grown(ring: PackedVector2Array, area: float, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ring.size()
	for q in n:
		var e0 := (ring[q] - ring[(q + n - 1) % n]).normalized()
		var e1 := (ring[(q + 1) % n] - ring[q]).normalized()
		var n0 := Vector2(e0.y, -e0.x) if area > 0.0 else Vector2(-e0.y, e0.x)
		var n1 := Vector2(e1.y, -e1.x) if area > 0.0 else Vector2(-e1.y, e1.x)
		out.append(ring[q] + (n0 + n1) / maxf(1.0 + n0.dot(n1), 0.35) * d)
	return out


## Pull a profile of [meters out, height over the floor] round the building.
func _sweep(ring: PackedVector2Array, area: float, walls: Array, profile: Array, col: Color) -> void:
	at = Transform3D.IDENTITY
	for k in profile.size() - 1:
		var p: Vector2 = profile[k]
		var o: Vector2 = profile[k + 1]
		var r0 := _grown(ring, area, p.x)
		var r1 := _grown(ring, area, o.x)
		for w: Dictionary in walls:
			if not w.free:
				continue
			var q: int = w.q
			var n := (q + 1) % ring.size()
			var slope := Vector2(o.y - p.y, p.x - o.x)
			var nrm := (Vector3(w.out.x, 0, w.out.y) * slope.x + Vector3.UP * slope.y).normalized()
			var l: float = w.seg
			var d := p.distance_to(o)
			quad(Vector3(r0[q].x, _floor + p.y, r0[q].y), Vector3(r0[n].x, _floor + p.y, r0[n].y), Vector3(r1[n].x, _floor + o.y, r1[n].y), Vector3(r1[q].x, _floor + o.y, r1[q].y),
				nrm, col, Vector2(0, 0), Vector2(l, 0), Vector2(l, d), Vector2(0, d))


func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	match _style if not tall else McFatface.BRICK:
		McFatface.MANSARD:
			# A steep red roof all round, with yellow ribs.
			_sweep(ring, area, walls, [Vector2(0.0, 2.95), Vector2(0.62, 2.95)], PLASTER)
			_sweep(ring, area, walls, [Vector2(0.62, 2.95), Vector2(0.66, 3.12)], Color(0.92, 0.88, 0.78, K.PAINT / 255.0))
			_sweep(ring, area, walls, [Vector2(0.66, 3.12), Vector2(0.14, high + 0.55)], Color(0.58, 0.13, 0.10, K.RIBBED / 255.0))
			_sweep(ring, area, walls, [Vector2(0.14, high + 0.55), Vector2(-0.16, high + 0.55), Vector2(-0.16, high)], Color(0.45, 0.10, 0.08, K.STEEL / 255.0))
			for w: Dictionary in walls:
				if not w.free or float(w.seg) < 1.6:
					continue
				var n := maxi(1, roundi(float(w.seg) / 2.6))
				for k in n:
					var p: Vector2 = (w.a as Vector2).lerp(w.b, (k + 0.5) / n)
					_face(p, _floor, w.out)
					var lean := atan2(0.52, high + 0.55 - 3.12)
					inside(Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, 3.10, 0.68)), func():
						box(-0.07, 0.07, 0.0, Vector2(0.52, high - 2.57).length() + 0.02, -0.02, 0.07, YELLOW, ALL & ~BACK))
		McFatface.MODERN:
			# A plain dark band, and a yellow line of light under a thin roof over the windows.
			_sweep(ring, area, walls, [Vector2(0.06, 3.55), Vector2(0.06, high + 0.35), Vector2(-0.2, high + 0.35), Vector2(-0.2, high)], Color(0.20, 0.20, 0.21, K.STEEL / 255.0))
			_sweep(ring, area, walls, [Vector2(0.0, 3.55), Vector2(0.06, 3.55)], BLACK)
			_canopy(ring, area, walls, 2.82, 1.15, Color(0.24, 0.24, 0.25, K.STEEL / 255.0), YELLOW)
		McFatface.RETRO:
			# White walls with red stripes, and a roof edge that leans out.
			_sweep(ring, area, walls, [Vector2(0.0, high - 0.55), Vector2(0.50, high + 0.45), Vector2(-0.2, high + 0.45), Vector2(-0.2, high)], WHITE)
			_sweep(ring, area, walls, [Vector2(0.51, high + 0.33), Vector2(0.52, high + 0.46)], RED)
			for q in 3:
				var y := 3.02 + 0.26 * q
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.03, y), Vector2(0.03, y + 0.15), Vector2(0.0, y + 0.15)], RED)
			_canopy(ring, area, walls, 2.72, 0.95, WHITE, RED)
		_:
			# A red band with a yellow line above and below.
			_sweep(ring, area, walls, [Vector2(0.0, 2.92), Vector2(0.10, 2.92), Vector2(0.10, 3.60), Vector2(0.0, 3.60)], RED)
			for y: float in [2.90, 3.56]:
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.13, y), Vector2(0.13, y + 0.07), Vector2(0.0, y + 0.07)], YELLOW)
			if not tall:
				_sweep(ring, area, walls, [Vector2(0.0, high - 0.05), Vector2(0.16, high - 0.02), Vector2(0.16, high + 0.30), Vector2(-0.2, high + 0.30), Vector2(-0.2, high)], Color(0.34, 0.24, 0.18, K.STEEL / 255.0))


func _canopy(ring: PackedVector2Array, area: float, walls: Array, y: float, d: float, col: Color, edge: Color) -> void:
	_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(d, y)], PLASTER)
	_sweep(ring, area, walls, [Vector2(d, y), Vector2(d, y + 0.10)], edge)
	_sweep(ring, area, walls, [Vector2(d, y + 0.10), Vector2(0.0, y + 0.16)], col)


# ------------------------------------------------------------------ signs

## A box with a print on its front, x and y around its middle.
func _sign_box(x: float, y: float, w: float, h: float, z0: float, z1: float, face: bool) -> void:
	box(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z0, z1, _first() if not face else _second(), ALL & ~FRONT)
	if face:
		print_front(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z1, _art(K.MF_FACE))
	else:
		name_sign(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z1)


func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	var to: Vector2 = mcf.to
	# The largest wall of the dining room on each side, and the kitchen's on the lane.
	var best := {}
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 2.4 or not mcf.glass[w.q]:
			continue
		var side := 0 if w.out.dot(to) > 0.8 else (1 if w.out.dot(McFatface.right_of(to)) > 0.8 else (2 if w.out.dot(McFatface.right_of(to)) < -0.8 else -1))
		if side >= 0 and (not best.has(side) or float(w.seg) > float(best[side].seg)):
			best[side] = w
	for side: int in best:
		var w: Dictionary = best[side]
		var long: float = w.seg
		_face(w.mid, _floor, w.out)
		var z := 0.0
		var y := high - 0.55
		var width := clampf(long * 0.62, 2.0, 5.2)
		match _style if not mcf.tall else McFatface.BRICK:
			McFatface.MANSARD:
				z = 0.62
				y = 3.95
			McFatface.MODERN:
				z = 0.10
				y = 4.10
			McFatface.RETRO:
				z = 0.58
				y = high - 0.02
			_:
				z = 0.14
				y = 4.16 if not mcf.tall else 3.26
				if mcf.tall:
					width = minf(width, 3.1)
		var tower: bool = side == 0 and long > 5.0 and not mcf.tall and _style in [McFatface.MODERN, McFatface.BRICK, McFatface.RETRO]
		if tower:
			# A wall that rises over the roof, with the face on it.
			var x := long * 0.5 - 1.45
			var c: Color = [RED, Color(0.62, 0.46, 0.31, K.SLATS / 255.0), RED, Color(0.62, 0.36, 0.26, K.PAINT / 255.0)][_style]
			box(x - 1.15, x + 1.15, 2.98, high + 1.35, -0.25, z + 0.10, c)
			_sign_box(x, high - 0.05, 1.75, 1.75, z + 0.10, z + 0.22, true)
			var room := long - 2.6
			width = minf(width, room - 0.3)
			_sign_box(-long * 0.5 + room * 0.5, y, width, width * 0.2, z, z + 0.14, false)
			continue
		var faces := long > width + 2.6
		if faces:
			_sign_box(width * 0.5 + 0.35, y, 1.05, 1.05, z, z + 0.14, true)
			_sign_box(-0.55, y, width, width * 0.2, z, z + 0.14, false)
		else:
			_sign_box(0.0, y, width, width * 0.2, z, z + 0.14, false)


## A McFatface inside something bigger: a red front with its name round the door.
func _shopfront(high: float) -> void:
	var y := clampf(high - 0.75, 2.62, 3.35)
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, _first(), ALL & ~BACK)
	box(-3.0, 3.0, y - 0.48, y - 0.42, 0.0, 0.20, _second(), ALL & ~BACK)
	_sign_box(-0.45, y, 3.7, 0.74, 0.16, 0.20, false)
	_sign_box(2.25, y, 0.84, 0.84, 0.16, 0.24, true)
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, _t("metal"))
		print_front(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, _art(K.MF_POSTER_A + rng.randi() % 3))
	detail(false)


func _over_door(d: Dictionary) -> void:
	_face(d.c, _floor, -(d["in"] as Vector2))
	if d.has("back"):
		# A lamp and a step at the back.
		detail(true)
		soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
		detail(false)
		return
	if _style in [McFatface.MANSARD, McFatface.BRICK]:
		soft(-1.10, 1.10, 2.50, 2.64, 0.0, 1.05, 0.02, RED)
		box(-1.11, 1.11, 2.54, 2.60, 1.04, 1.06, YELLOW)
	detail(true)
	for x: float in [-0.66, 0.66]:
		box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, _t("metal"))
	detail(false)


# ------------------------------------------------------------------ the drive-through

func _drive_through(t: Dictionary, mcf: Dictionary, walls: Array) -> void:
	var to: Vector2 = mcf.to
	var lane: Vector2 = mcf.lane
	var way: PackedVector2Array = mcf.way
	# The kitchen's wall on the lane: two windows to pay and pick up at.
	var best := {}
	for w: Dictionary in walls:
		if w.free and not mcf.glass[w.q] and w.out.dot(lane) > 0.95 and float(w.seg) > 2.2 and (best.is_empty() or float(w.seg) > float(best.seg)):
			best = w
	if not best.is_empty():
		var a: Vector2 = best.a
		var b: Vector2 = best.b
		if (b - a).dot(to) < 0.0:
			var c := a
			a = b
			b = c
		# From the back to the front.
		var n := 2 if float(best.seg) > 5.0 else 1
		for q in n:
			var p := b - to * (1.25 + 3.1 * q) if n > 1 else (a + b) * 0.5
			_face(p, _floor, lane)
			_window(q)
	# The menu stands behind the building, on the driver's side; the speaker beside it.
	var back := way[1]
	var ground := func(p: Vector2) -> float: return MapTileBuilder.height_at(t, p.x, p.y)
	var m := back + to * (McFatface.LANE_W * 0.5 + 0.55) - lane * 0.2
	_face(m, ground.call(m), (-to - lane * 0.35).normalized())
	for x: float in [-0.75, 0.75]:
		box(x - 0.05, x + 0.05, -0.2, 0.75, -0.05, 0.05, DARK_STEEL, SIDES)
	soft(-1.35, 1.35, 0.70, 2.10, -0.13, 0.10, 0.03, DARK_STEEL)
	for q in 3:
		print_front(-1.28 + 0.86 * q, -0.45 + 0.86 * q, 0.78, 1.82, 0.104, _art(K.MF_DRIVE if q != 1 else K.MF_MENU_A))
	name_sign(-0.60, 0.60, 1.85, 2.08, 0.104)
	bump(-1.35, 1.35, 0.0, 2.10, -0.13, 0.10)
	var s := m + lane * 1.9 - to * 0.15
	_face(s, ground.call(s), (-to - lane * 0.35).normalized())
	_speaker()
	# A bar to warn whoever is too high, and arrows at the way in and out.
	var g := way[0] + lane * 1.2
	var side_ := to * (McFatface.LANE_W * 0.5 + 0.45)
	_face(g + side_, ground.call(g + side_), -lane)
	box(-0.07, 0.07, -0.3, 3.05, -0.07, 0.07, _second(), SIDES | TOP)
	box(-0.05, McFatface.LANE_W * 0.8, 2.92, 3.02, -0.05, 0.05, _second())
	bump(-0.10, 0.10, 0.0, 3.0, -0.10, 0.10)
	inside(Transform3D(Basis.IDENTITY, Vector3(McFatface.LANE_W * 0.42, 2.55, 0.0)), func():
		for x: float in [-0.7, 0.7]:
			rod(Vector3(x, 0.10, 0), Vector3(x, 0.42, 0), 0.012, DARK_STEEL, 4)
		soft(-0.95, 0.95, -0.08, 0.10, -0.03, 0.03, 0.02, _first()))
	for e: Array in [[way[0] - to * (McFatface.LANE_W * 0.5 + 0.7), -lane], [way[way.size() - 1] + lane * (McFatface.LANE_W * 0.5 + 0.7) - to * 1.0, to]]:
		_face(e[0], ground.call(e[0]), e[1])
		box(-0.04, 0.04, -0.2, 0.62, -0.03, 0.03, DARK_STEEL, SIDES)
		box(-0.42, 0.42, 0.55, 1.35, -0.06, 0.06, _first())
		print_front(-0.40, 0.40, 0.57, 1.33, 0.062, _art(K.MF_THRU))
		bump(-0.42, 0.42, 0.0, 1.35, -0.06, 0.06)


## What you order at.
func _speaker() -> void:
	box(-0.05, 0.05, -0.2, 1.0, -0.05, 0.05, DARK_STEEL, SIDES)
	soft(-0.17, 0.17, 0.95, 1.40, -0.09, 0.09, 0.03, _first())
	box(-0.11, 0.11, 1.02, 1.18, 0.09, 0.095, Color(0.20, 0.20, 0.20, K.MESH / 255.0), FRONT)
	bump(-0.17, 0.17, 0.0, 1.40, -0.09, 0.09)


## A bay with a sliding window. q: 0 pick up, 1 pay.
func _window(q: int) -> void:
	box(-0.95, 0.95, 0.0, 0.98, 0.0, 0.42, _t("wood") if _style != McFatface.RETRO else WHITE, ALL & ~BACK)
	box(-0.95, 0.95, 2.18, 2.50, 0.0, 0.42, _first(), ALL & ~BACK)
	for x: float in [-0.95, -0.05, 0.87]:
		box(x, x + 0.08, 0.98, 2.18, 0.34, 0.42, DARK_STEEL)
	soft(-1.0, 1.0, 0.96, 1.01, 0.0, 0.60, 0.01, STEEL)
	front(-0.90, 0.90, 1.0, 2.18, 0.37, Color(0.16, 0.20, 0.22, K.ENAMEL / 255.0))
	side(-0.93, 1.0, 2.18, 0.0, 0.36, Color(0.16, 0.20, 0.22, K.ENAMEL / 255.0), false)
	side(0.93, 1.0, 2.18, 0.0, 0.36, Color(0.16, 0.20, 0.22, K.ENAMEL / 255.0), true)
	soft(-1.35, 1.35, 2.62, 2.76, 0.0, 1.45, 0.03, _first())
	box(-1.36, 1.36, 2.66, 2.72, 1.44, 1.46, _second())
	print_front(-0.55, -0.27, 2.20, 2.48, 0.425, _art(K.MF_FACE))
	detail(true)
	print_front(0.10, 0.80, 1.35, 2.05, 0.375, _art(K.MF_POSTER_A if q == 0 else K.MF_TILL))
	detail(false)
	bump(-0.95, 0.95, 0.0, 2.50, 0.0, 0.42)


# ------------------------------------------------------------------ around the building

func _terrace(t: Dictionary, mcf: Dictionary, walls: Array, plan: Dictionary, occ: Dictionary) -> void:
	# On the side away from the drive-through: tables with parasols, and the fat man himself.
	var away: Vector2 = -McFatface.right_of(mcf.to)
	var spots := []
	for w: Dictionary in walls:
		if not w.free or not mcf.glass[w.q] or float(w.seg) < 3.0 or not (w.out.dot(away) > 0.9 or w.out.dot(mcf.to) > 0.9):
			continue
		var n := int(float(w.seg) / 3.2)
		for k in n:
			var p: Vector2 = (w.a as Vector2).lerp(w.b, (k + 0.5) / n) + w.out * 2.1
			var ok := not InteriorBuilder._inside_other(occ, p + w.out * 1.4, mcf.bi)
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				ok = ok and (absf((p - d.c).dot(Vector2(-w.out.y, w.out.x))) > 1.9 or (w.out as Vector2).dot(d["in"]) > -0.5)
			if ok and not _on_road(t, p, 2.4):
				spots.append([p, w.out])
	if spots.is_empty():
		return
	var first := rng.randi() % spots.size()
	if int(mcf.seed) / 5 % 2 == 0:
		var e: Array = spots.pop_at(first)
		var p: Vector2 = e[0] - e[1] * 0.7
		_face(p, _low(t, p, 0.45), e[1])
		_statue()
	for n in mini(spots.size(), int(mcf.seed) / 3 % 4):
		var e: Array = spots[n]
		_face(e[0], _low(t, e[0], 0.8), e[1])
		_parasol_table()


## The lowest ground within r of a point.
static func _low(t: Dictionary, p: Vector2, r: float) -> float:
	var out := INF
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		out = minf(out, MapTileBuilder.height_at(t, p.x + o.x, p.y + o.y))
	return out


static func _on_road(t: Dictionary, p: Vector2, margin: float) -> bool:
	for r: Dictionary in t.vec.get("roads", []):
		if String(r.c).begins_with("water_") or r.has("br"):
			continue
		var o: Array = r.p
		if o.size() >= 6 and McFatface._near_line(o, p, float(r.w) * 0.5 + margin if not r.c in ["footway", "sidewalk", "path", "steps", "cycleway"] else 1.0):
			return true
	return false


func _statue() -> void:
	turned(0.0, 0.0, [Vector2(0.62, -0.3), Vector2(0.62, 0.38), Vector2(0.56, 0.42), Vector2(0.0, 0.42)], 20, RED)
	turned(0.0, 0.0, [Vector2(0.63, 0.22), Vector2(0.63, 0.30)], 20, YELLOW)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), func(): mascot(0.0, 0.0, 2.15))
	bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5)


func _parasol_table() -> void:
	var c := Color(0.72, 0.70, 0.66, K.PAINT / 255.0)
	turned(0.0, 0.0, [Vector2(0.24, -0.2), Vector2(0.18, 0.40), Vector2(0.16, 0.70)], 12, c)
	turned(0.0, 0.0, [Vector2(0.0, 0.70), Vector2(0.60, 0.70), Vector2(0.60, 0.77), Vector2(0.0, 0.77)], 20, c)
	for q in 4:
		var a := PI * 0.25 + PI * 0.5 * q
		var p := Vector2(cos(a), sin(a)) * 0.95
		turned(p.x, p.y, [Vector2(0.12, -0.2), Vector2(0.10, 0.36), Vector2(0.21, 0.40), Vector2(0.21, 0.46), Vector2(0.0, 0.46)], 10, c)
	rod(Vector3(0, 0.77, 0), Vector3(0, 2.35, 0), 0.025, WHITE, 7)
	for q in 8:
		var a0 := TAU * q / 8.0
		var a1 := TAU * (q + 1) / 8.0
		var p0 := Vector3(cos(a0) * 1.25, 2.05, sin(a0) * 1.25)
		var p1 := Vector3(cos(a1) * 1.25, 2.05, sin(a1) * 1.25)
		var n := Vector3(cos((a0 + a1) * 0.5), 3.0, sin((a0 + a1) * 0.5)).normalized()
		var col := _first() if q % 2 == 0 else _second()
		quad(p0, p1, Vector3(0, 2.48, 0), Vector3(0, 2.48, 0), n, Color(col, K.CLOTH / 255.0), Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1.2), Vector2(0.5, 1.2))
		var o := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		quad(p0 - Vector3.UP * 0.18, p1 - Vector3.UP * 0.18, p1, p0, o, Color(col, K.CLOTH / 255.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.18), Vector2(0, 0.18))
	detail(true)
	if rng.randf() < 0.5:
		_left_on_table()
	detail(false)
	bump(-0.6, 0.6, 0.0, 0.77, -0.6, 0.6)


func _left_on_table() -> void:
	_tray(0.05, 0.775, 0.2, rng.randf() * TAU)


## Air conditioners and the kitchen's exhausts.
func _roof_things(ring: PackedVector2Array, mcf: Dictionary) -> void:
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side_ := McFatface.right_of(to)
	for q in 4:
		var p := to * lerpf(ext[0][0], ext[0][1], [0.22, 0.40, 0.68, 0.28][q]) + side_ * lerpf(ext[1][0], ext[1][1], [0.34, 0.66, 0.48, 0.70][q])
		if not Geometry2D.is_point_in_polygon(p, ring):
			continue
		_face(p, _floor + EDGE, to)
		if q in [1, 2]:
			soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, Color(0.70, 0.70, 0.68, K.STEEL / 255.0))
			turned(0.35, 0.0, [Vector2(0.42, 0.95), Vector2(0.42, 1.03), Vector2(0.0, 1.03)], 14, DARK_STEEL)
		else:
			turned(0.0, 0.0, [Vector2(0.34, 0.0), Vector2(0.34, 0.45), Vector2(0.46, 0.55), Vector2(0.46, 0.72), Vector2(0.2, 0.84), Vector2(0.0, 0.84)], 14, Color(0.62, 0.65, 0.67, K.GALVANIZED / 255.0))


# ------------------------------------------------------------------ the tall sign

## By the main road, across it, so that drivers from both sides read it. Near a highway it stands
## as high as a house on a house.
func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	var style: int = mcf.style
	var y := _low(t, p, 0.6)
	var high: bool = mcf.sign.tall
	_face(p, y, mcf.sign.dir)
	# scale 1: a sign about 6.5 m high.
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else 2.6
	if style == McFatface.MODERN and not high:
		foot = 0.35
	var w := 2.6 * k
	var post_c: Color = [Color(0.30, 0.20, 0.15, K.STEEL / 255.0), DARK_STEEL, WHITE, Color(0.62, 0.36, 0.26, K.PAINT / 255.0)][style]
	if high:
		turned(0.0, 0.0, [Vector2(0.55, -0.6), Vector2(0.55, 0.3), Vector2(0.42, 0.32), Vector2(0.30, foot + 0.5)], 14, post_c)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	elif style in [McFatface.MANSARD, McFatface.RETRO]:
		box(-0.16, 0.16, -0.6, foot + 0.1, -0.16, 0.16, post_c, SIDES)
		bump(-0.2, 0.2, 0.0, foot, -0.2, 0.2)
	else:
		for x: float in [-w * 0.42, w * 0.42]:
			box(x - 0.13, x + 0.13, -0.6, foot + 0.1, -0.13, 0.13, post_c, SIDES)
		bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13)
		if style == McFatface.BRICK:
			box(-w * 0.5, w * 0.5, -0.6, 0.55, -0.4, 0.4, post_c)
	var d := 0.22 * k
	var y0 := foot
	# From below: letters to change, the name, the face.
	if not high:
		box(-w * 0.5, w * 0.5, y0, y0 + 1.15, -d * 0.6, d * 0.6, DARK_STEEL)
		_both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.09, d * 0.6 + 0.004, [K.MF_BOARD])
		bump(-w * 0.5, w * 0.5, y0, y0 + 1.15, -d * 0.6, d * 0.6)
		y0 += 1.22
	var name_w := w * (1.25 if style != McFatface.MODERN else 1.0)
	box(-name_w * 0.5, name_w * 0.5, y0, y0 + name_w * 0.24, -d, d, RED)
	_both(name_w * 0.48, y0 + name_w * 0.02, y0 + name_w * 0.215, d + 0.004, [K.MF_NAME_A, K.MF_NAME_B])
	y0 += name_w * 0.24 + 0.05 * k
	if style == McFatface.RETRO:
		# On a big round disc.
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y0 + w * 0.5, -d * 0.7)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.56, 0.0), Vector2(w * 0.56, d * 1.4), Vector2(0.0, d * 1.4)], 28, YELLOW))
	else:
		box(-w * 0.5, w * 0.5, y0, y0 + w, -d, d, YELLOW)
	var f := w * (0.5 if style != McFatface.RETRO else 0.37)
	var mid := y0 + w * 0.5
	_both(f - 0.05 * k, mid - f + 0.05 * k, mid + f - 0.05 * k, (d if style != McFatface.RETRO else d * 0.7) + 0.02, [K.MF_FACE])


## The same prints on the front and the back of a sign, side by side from -x to x.
func _both(x: float, y0: float, y1: float, z: float, skins: Array) -> void:
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
			for q in skins.size():
				print_front(lerpf(-x, x, float(q) / skins.size()), lerpf(-x, x, float(q + 1) / skins.size()), y0, y1, z, _art(skins[q])))
