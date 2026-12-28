class_name BarnInside
extends FarmMachines
## What is inside a barn: the bare boards and the frame, a hay loft with its ladder, stalls, pens, machines, and things
## that can be searched. Built when somebody comes near (FarmStreamer). Safe on a worker thread.

const STEP := 0.29                       ## between the rungs of a ladder
const DARK := 0.92
const FOR_BARNS := ["toolbox", "crate_wood", "crate_wood", "barrel", "bucket", "footlocker", "workbench", "lumber_shelves", "ammo_can", "tackle_box", "crate_milk"]
const FOR_SHOPS := ["workbench", "tool_chest", "steel_shelves", "wide_shelving", "garage_tall", "toolbox", "barrel", "bucket", "paint_cabinet", "tool_tower", "workbench_drawers"]
const FOR_SHEDS := ["potting_bench", "lumber_shelves", "bucket", "toolbox", "crate_wood", "plastic_shelves", "barrel", "crate_milk"]
const MACHINES := ["tractor", "tractor", "wagon", "gravity", "plow", "disc", "spreader", "rake"]

var _post_rows := []                   ## z of the rows of posts
var taken: Array = []            ## what is full or has to stay free, seen from above (Rect2 of x and z)
var ways := []                   ## ladders, as in RoofAccess
var sheets := PackedVector3Array()       ## to bump into, bullets go through
var _wood: Color


## {"main", "fine", "shadow", "shapes", "containers", "ways", "signs"}, all in the space of the tile.
static func build(barn: Dictionary, tile: Dictionary) -> Dictionary:
	var kit := BarnInside.new()
	kit.t = tile
	kit.b = barn
	kit._all()
	var out := {"main": kit.main.mesh(), "fine": kit.fine.mesh(), "shadow": kit.shadow.mesh(), "containers": kit.containers, "ways": kit.ways, "signs": kit.signs}
	for part: Array in [["hard", kit.solid], ["boards", kit.sheets]]:
		if not part[1].is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(part[1])
			out[part[0]] = shape
	for n in kit.containers.size():
		kit.containers[n]["key"] = "%s/%d" % [barn.id, n]
		kit.containers[n]["room"] = "barn" if not barn.type in ["coop", "hut", "crib"] else {"coop": "chicken coop", "hut": "shed", "crib": "corn crib"}[barn.type]
	return out


func _all() -> void:
	rng.seed = hash([b.seed, "inside"])
	_metal = b.metal
	_wood = Color(_shade(IN_WOOD, rng.randf_range(0.85, 1.15)), K.BARN / 255.0)
	for n in b.shapes.size():
		p = b.shapes[n]
		home = Farmyards.space(p.r, b.floor)
		at = home
		shift = Vector2(rng.randf(), rng.randf())
		taken = []
		_keep_ways()
		_skin()
		_frame_of()
		at = home
		match p.type:
			"gambrel", "gable", "round":
				_old_barn()
			"pole", "wing":
				_shed_of_machines()
			"long":
				_pens()
			"cows":
				_free_stalls()
			"coop":
				_coop()
			"crib":
				_ears()
			_:
				_hut()
	at = Transform3D.IDENTITY


# ------------------------------------------------------------------ walls, roof and frame

## Doors, and where one walks in.
func _keep_ways() -> void:
	for q in 4:
		for o: Dictionary in p.walls[q].holes:
			if not o.kind in DOORS or o.kind == "pop":
				continue
			var from := _wall_place(q, o.t0 - 0.1, 0.0)
			var to := _wall_place(q, o.t1 + 0.1, minf(2.2, p.r.hw * 0.9))
			taken.append(Rect2(from, Vector2.ZERO).expand(to))


## A place (x, z) at a wall, `into` the barn.
func _wall_place(q: int, x: float, into: float) -> Vector2:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	return [Vector2(x, hw - into), Vector2(-x, into - hw), Vector2(hl - into, -x), Vector2(into - hl, x)][q]


func _skin() -> void:
	var concrete: bool = b.type in ["cows", "long"] or b.type == "pole" and int(b.seed) % 2
	flat(-p.r.hl + THICK, p.r.hl - THICK, -p.r.hw + THICK, p.r.hw - THICK, 0.0, Color(CONCRETE * 0.85, K.PAINT / 255.0) if concrete else skin(K.FM_DIRT))
	var inner := _wood if not _metal else Color(Color(0.66, 0.67, 0.66), K.RIBBED / 255.0)
	inner = _shade(inner, DARK + 0.1)
	if b.type == "crib":
		return
	for q in 4:
		_at_wall(q, func():
			var x := cuts(p, q, 2.7)
			for k in x.size() - 1:
				var yl := top(p, q, x[k])
				var yr := top(p, q, x[k + 1])
				var c := _tone(inner, 0.07)
				for part: Vector2 in between(p.walls[q].holes, x[k], x[k + 1], 0.0, maxf(yl, yr)):
					var last := part.y > maxf(yl, yr) - 0.001
					var y0 := part.x
					var y1 := maxf(yl if last else part.y, y0)
					var y2 := maxf(yr if last else part.y, y0)
					quad(Vector3(x[k], y0, -THICK), Vector3(x[k + 1], y0, -THICK), Vector3(x[k + 1], y2, -THICK), Vector3(x[k], y1, -THICK), Vector3.FORWARD, c, _uv(x[k], y0), _uv(x[k + 1], y0), _uv(x[k + 1], y2), _uv(x[k], y1)))
	# Under the roof.
	var c := _shade(_wood, DARK * 0.9) if not _metal else Color(Color(0.60, 0.61, 0.60) * DARK, K.RIBBED / 255.0)
	c.a = (K.BARN if not _metal else K.RIBBED) / 255.0
	var hl: float = p.r.hl
	var knots: Array = p.knots
	var gone: Array = p.get("gone", [])
	var over := OVER
	var n := maxi(1, roundi((hl + over) * 2.0 / 2.8)) * (2 if not gone.is_empty() else 1)
	for q in knots.size() - 1:
		var a: Vector2 = knots[q]
		var e: Vector2 = knots[q + 1]
		var long := a.distance_to(e)
		var nrm := -Vector3(0, a.x - e.x, e.y - a.y).normalized()
		if nrm.y > 0.0:
			nrm = -nrm
		var rise := 1 if gone.is_empty() or long < 2.5 else roundi(long / 1.6)
		for m in n:
			for r in rise:
				if [q, m, r] in gone:
					continue
				var xa := clampf(lerpf(-hl - over, hl + over, float(m) / n), -hl, hl)
				var xb := clampf(lerpf(-hl - over, hl + over, float(m + 1) / n), -hl, hl)
				var o: Vector2 = a.lerp(e, float(r) / rise)
				var u: Vector2 = a.lerp(e, float(r + 1) / rise)
				var v0 := long * r / rise
				var v1 := long * (r + 1) / rise
				var k := Vector2(0.22, 0.07) if _metal else Vector2.ONE
				quad(Vector3(xa, o.y, o.x), Vector3(xb, o.y, o.x), Vector3(xb, u.y, u.x), Vector3(xa, u.y, u.x), nrm, _tone(c, 0.06), Vector2(xa, v0) * k, Vector2(xb, v0) * k, Vector2(xb, v1) * k, Vector2(xa, v1) * k)


func _timber(k := 0.9) -> Color:
	return _tone(Color(_shade(IN_WOOD, k * DARK * 1.25), K.OLD_WOOD / 255.0), 0.12)


func _frame_of() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var old: bool = p.type in ["gambrel", "gable", "round"]
	if p.type in ["coop", "hut", "crib"]:
		detail(true)
		for q in maxi(2, roundi(hl * 2.0 / 0.8)) + 1:
			var x := lerpf(-hl + 0.1, hl - 0.1, float(q) / maxi(2, roundi(hl * 2.0 / 0.8)))
			for k in p.knots.size() - 1:
				_beam(_rafter(k, x, 0), _rafter(k, x, 1), 0.05, 0.10, _timber())
		detail(false)
		return
	# Rafters, or trusses in the newer ones.
	var each := 0.9 if old else 2.4
	var n := maxi(2, roundi(hl * 2.0 / each))
	detail(old)
	for q in n + 1:
		var x := lerpf(-hl + 0.12, hl - 0.12, float(q) / n)
		for k in p.knots.size() - 1:
			_beam(_rafter(k, x, 0), _rafter(k, x, 1), 0.05, 0.14, _timber())
		if not old and p.type != "wing":
			var e: float = p.eave
			var r: float = p.ridge
			_beam(Vector3(x, e + 0.02, -hw + 0.1), Vector3(x, e + 0.02, hw - 0.1), 0.05, 0.14, _timber())
			detail(true)
			for s: float in [-1.0, 1.0]:
				_beam(Vector3(x, e, s * hw * 0.5), Vector3(x, e + (r - e) * 0.48, s * hw * 0.5), 0.04, 0.09, _timber())
				_beam(Vector3(x, e, s * hw * 0.5), Vector3(x, r - 0.1, 0.0), 0.04, 0.09, _timber())
			detail(false)
	detail(false)
	# Posts along the walls.
	for q in 2:
		var s := 1.0 if q == 0 else -1.0
		var m := maxi(2, roundi(hl * 2.0 / (4.0 if old else 2.4)))
		for k in m + 1:
			var x := lerpf(-hl + 0.14, hl - 0.14, float(k) / m)
			if (p.walls[q].holes as Array).any(func(o): return o.kind in DOORS and absf(x * s - (o.t0 + o.t1) * 0.5) < (o.t1 - o.t0) * 0.5 + 0.12):
				continue
			var w := 0.17 if old else 0.13
			var y: float = p.knots[0].y if q == 0 else p.knots[-1].y
			box(x - w * 0.5, x + w * 0.5, 0.0, y, s * (hw - THICK) - (w if s > 0.0 else 0.0), s * (hw - THICK) + (0.0 if s > 0.0 else w), _timber(), SIDES, true)
	# Boards that hold the walls.
	detail(true)
	for q in 4:
		_at_wall(q, func():
			for y: float in ([1.05, 2.3] if not old else [1.1, 2.6]) + ([float(p.eave)] if q >= 2 else []):
				var free := [[-float(p.walls[q].half) + 0.1, float(p.walls[q].half) - 0.1]]
				for o: Dictionary in p.walls[q].holes:
					if y > o.y0 - 0.1 and y < o.y1 + 0.1 and o.kind != "gap":
						free = InteriorBuilder._cut(free, o.t0 - 0.08, o.t1 + 0.08)
				for iv: Array in free:
					box(iv[0], iv[1], y - 0.06, y + 0.06, -THICK - 0.05, -THICK, _timber(), BACK | TOP | BOTTOM))
	detail(false)


## The ends of a rafter under one face of the roof.
func _rafter(k: int, x: float, end: int) -> Vector3:
	var a: Vector2 = p.knots[k]
	var e: Vector2 = p.knots[k + 1]
	var d := (e - a).normalized().orthogonal()
	if d.y > 0.0:
		d = -d
	var o: Vector2 = (a if end == 0 else e) + d * 0.075
	return Vector3(x, o.y, o.x)


# ------------------------------------------------------------------ putting things down

func _free(r: Rect2) -> bool:
	return not taken.any(func(o): return (o as Rect2).intersects(r))


## A place for something `size` large (x along the wall, z out from it), its back at a wall. Transform of its left back corner.
func _at_the_wall(size: Vector2, walls := [0, 1, 2, 3], high := 1.0) -> Variant:
	for _try in 20:
		var q: int = walls[rng.randi() % walls.size()]
		var half: float = p.walls[q].half
		if half * 2.0 < size.x + 0.5:
			continue
		var x := rng.randf_range(-half + 0.25, half - 0.25 - size.x)
		var gap := 0.24 if p.type in ["gambrel", "gable", "round", "pole"] and q < 2 else 0.12
		if (p.walls[q].holes as Array).any(func(o): return o.y0 < high and o.kind != "gap" and x < o.t1 and x + size.x > o.t0):
			continue
		var a := _wall_place(q, x, gap)
		var e := _wall_place(q, x + size.x, gap + size.y)
		var r := Rect2(a, Vector2.ZERO).expand(e)
		if not _free(r):
			continue
		taken.append(r.grow(0.05))
		# As one stands before it, what is left at the wall from outside is on the right.
		var corner := _wall_place(q, x + size.x, gap)
		var n: Vector3 = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][q]
		return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), Vector3(corner.x, 0.0, corner.y))
	return null


## A place somewhere on the floor. `along`: its x runs along the barn. Transform of its middle.
func _on_the_floor(size: Vector2, along := true, area := Rect2()) -> Variant:
	if not area.has_area():
		area = Rect2(-p.r.hl + 0.4, -p.r.hw + 0.4, p.r.hl * 2.0 - 0.8, p.r.hw * 2.0 - 0.8)
	var s := size if along else Vector2(size.y, size.x)
	if s.x > area.size.x or s.y > area.size.y:
		return null
	for _try in 24:
		var o := area.position + Vector2(rng.randf_range(0.0, area.size.x - s.x), rng.randf_range(0.0, area.size.y - s.y))
		var r := Rect2(o, s)
		if not _free(r):
			continue
		taken.append(r.grow(0.15))
		var c := r.get_center()
		var turn := (0.0 if along else PI * 0.5) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.05, 0.05)
		return Transform3D(Basis(Vector3.UP, turn), Vector3(c.x, 0.0, c.y))
	return null


func _put_machine(kind: String, area := Rect2()) -> bool:
	var size: Vector2 = SIZES[kind]
	var first := rng.randf() < 0.5
	for along: bool in [first, not first]:
		var where = _on_the_floor(size, along, area)
		if where != null:
			inside(where, func(): machine(kind, rng.randi()))
			return true
	return false


## A piece of furniture with its back to a wall.
func _furnish(id: String, walls := [0, 1, 2, 3], y := 0.0) -> bool:
	var d := FurnitureCatalog.design(id)
	var size := FurnitureCatalog.size(rng, d)
	var where = _at_the_wall(Vector2(size.x, size.z), walls, size.y)
	if where == null:
		return false
	_piece(d, size, home * Transform3D(where.basis, where.origin + Vector3(0, y, 0)))
	return true


func _piece(d: Dictionary, size: Vector3, where: Transform3D) -> void:
	var look := FurnitureCatalog.look(rng, d, String(FurnitureStyles.pick(rng, FurnitureStyles.HOUSEHOLDS)))
	var seed_ := rng.randi()
	var state := rng.state
	var s := rng.seed
	var keep := at
	make(d, size, look, where, seed_)
	rng.seed = s
	rng.state = state
	at = keep
	shift = Vector2.ZERO


func _furnish_some(list: Array, many: int) -> void:
	var left := list.duplicate()
	for _n in many:
		if left.is_empty():
			return
		_furnish(left.pop_at(rng.randi() % left.size()))


## Something of the farm's own that can be searched.
func _holder(name_: String, lb: int, box_: AABB) -> void:
	containers.append({"id": containers.size() + 1, "name": name_, "design": "farm", "lb": lb, "box": box_, "at": at, "part": ""})


func _straw(r: Rect2, y := 0.012) -> void:
	flat(r.position.x, r.end.x, r.position.y, r.end.y, y, skin(K.FM_STRAW))


# ------------------------------------------------------------------ an old barn

func _old_barn() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var way: int = p.r["in"]
	var door := 0.0
	for o: Dictionary in p.walls[way].holes:
		if o.kind == "slide":
			door = (o.t0 + o.t1) * 0.5 * (1.0 if way == 0 else -1.0)
	var y: float = maxf(minf(float(p.eave) - 0.12, 3.6), 2.75)
	var lofts := []
	var through := way < 2
	var bay := Rect2()
	if through:
		bay = Rect2(door - 2.2, -hw, 4.4, hw * 2.0)
		if door - 2.2 + hl > 2.8:
			lofts.append(Rect2(-hl, -hw, door - 2.2 + hl, hw * 2.0))
		if hl - door - 2.2 > 2.8:
			lofts.append(Rect2(door + 2.2, -hw, hl - door - 2.2, hw * 2.0))
		if lofts.size() > 1 and rng.randf() < 0.35:
			lofts.remove_at(rng.randi() % 2)
	else:
		var aisle := minf(hw * 0.42, 2.0)
		bay = Rect2(-hl, -aisle, hl * 2.0, aisle * 2.0)
		var long := hl * rng.randf_range(0.9, 1.35)
		lofts.append(Rect2(-hl if way == 2 else hl - long, -hw, long, hw * 2.0))
	# The frame: posts in rows, beams over them.
	var rows := [-hw * 0.40, hw * 0.40] if through else [bay.position.y - 0.12, bay.end.y + 0.12]
	_post_rows = rows
	var n := maxi(2, roundi(hl * 2.0 / 4.0))
	for q in n + 1:
		var x := lerpf(-hl + 0.16, hl - 0.16, float(q) / n)
		if through and x > bay.position.x - 0.1 and x < bay.end.x + 0.1:
			x = bay.position.x - 0.1 if x < bay.get_center().x else bay.end.x + 0.1
		for z: float in rows:
			var high := roof_y(p, z) - 0.16
			box(x - 0.10, x + 0.10, 0.0, high, z - 0.10, z + 0.10, _timber(), SIDES, true)
			bump(x - 0.10, x + 0.10, 0.0, high, z - 0.10, z + 0.10)
			taken.append(Rect2(x, z, 0, 0).grow(0.14))
			for s: float in [-1.0, 1.0]:
				if absf(x + s * 0.8) < hl:
					_beam(Vector3(x, high - 0.9, z), Vector3(x + s * 0.8, high - 0.05, z), 0.08, 0.10, _timber())
		_beam(Vector3(x, float(p.eave) - 0.02, -hw + 0.1), Vector3(x, float(p.eave) - 0.02, hw - 0.1), 0.16, 0.20, _timber())
	for z: float in rows:
		_beam(Vector3(-hl + 0.1, roof_y(p, z) - 0.12, z), Vector3(hl - 0.1, roof_y(p, z) - 0.12, z), 0.14, 0.18, _timber())
	# The rail for the hay fork, under the ridge.
	detail(true)
	box(-hl + 0.1, hl - 0.1, float(p.ridge) - 0.42, float(p.ridge) - 0.34, -0.03, 0.03, _iron(0.8))
	detail(false)
	for l: Rect2 in lofts:
		_loft(l, y, bay, through)
	if bay.has_area():
		_below(lofts, bay, through)
	# Something in the way in, or room for whoever hides here.
	taken.append(Rect2(bay.get_center(), Vector2.ZERO).grow(0.3))
	_lantern(Vector3(bay.get_center().x, float(p.eave) - 0.2, bay.get_center().y + (0.9 if through else 0.0)))


func _loft(l: Rect2, y: float, bay: Rect2, through: bool) -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	# The edge one looks down from: towards the bay, or the end where the door is.
	var edge := l.end.x if absf(l.position.x + hl) < 0.1 else l.position.x
	var s := 1.0 if edge == l.end.x else -1.0            # where the open side is
	if absf(edge) > hl - 0.1:
		return
	var c := _shade(_wood, DARK + 0.12)
	var n := maxi(1, roundi(l.size.x / 2.6))
	for q in n:
		var x0 := l.position.x + l.size.x * q / n
		var x1 := l.position.x + l.size.x * (q + 1) / n
		flat(x0, x1, -hw + THICK, hw - THICK, y, _tone(c, 0.08))
		flat(x0, x1, -hw + THICK, hw - THICK, y - 0.05, _shade(_tone(c, 0.08), 0.72), false)
	for q in maxi(2, roundi(l.size.x / 0.8)) + 1:
		var x := clampf(l.position.x + l.size.x * q / maxi(2, roundi(l.size.x / 0.8)), l.position.x + 0.05, l.end.x - 0.05)
		_beam(Vector3(x, y - 0.12, -hw + 0.1), Vector3(x, y - 0.12, hw - 0.1), 0.06, 0.14, _timber(0.8))
	box(edge - 0.05, edge + 0.05, y - 0.26, y + 0.01, -hw + 0.08, hw - 0.08, _timber(), ALL)
	sheets.append_array(_plate(l.position.x, l.end.x, -hw, hw, y))
	sheets.append_array(_plate(l.position.x, l.end.x, -hw, hw, y - 0.2))
	# The ladder up, at one of the posts.
	var side := (1.0 if rng.randf() < 0.5 else -1.0) if through else (-1.0 if rng.randf() < 0.5 else 1.0)
	var z := side * (hw - 0.75)
	if through and p.walls[0 if side > 0.0 else 1].holes.any(func(o): return o.kind == "slide"):
		# Not in the doorway.
		z = side * hw * 0.40 - side * 0.6
	# Where one gets off, the roof must be high enough to stand.
	while absf(z) > 0.7 and roof_y(p, z + signf(z) * 0.3) < y + 2.25:
		z -= signf(z) * 0.15
	# And no post may stand in front of it.
	for row: float in _post_rows:
		if absf(z - row) < 0.55:
			z = row - (signf(row) if absf(row) > 0.6 else -side) * 0.55
			break
	var x := edge + s * 0.09
	var c2 := _timber(1.15)
	for e: float in [-0.23, 0.23]:
		_beam(Vector3(x, -0.02, z + e), Vector3(x, y + 0.95, z + e), 0.075, 0.05, c2, true)
	var many := maxi(4, roundi(y / STEP))
	var step := y / many
	for q in many + 2:
		var h := step * (q + 0.5)
		box(x - 0.028, x + 0.028, h - 0.022, h + 0.022, z - 0.25, z + 0.25, _timber(1.1), ALL)
	var spot := func(q: Vector3) -> Vector3: return home * q
	var rung: Vector3 = spot.call(Vector3(x, 0, z))
	var body: Vector3 = spot.call(Vector3(x + s * RoofAccess.HANG, 0, z))
	var land: Vector3 = spot.call(Vector3(edge - s * 0.65, y + 0.02, z))
	ways.append({"p": Vector2(rung.x, rung.z), "in": (Vector2(rung.x, rung.z) - Vector2(body.x, body.z)).normalized(), "off": 0.1, "body": Vector2(body.x, body.z), "low": home.origin.y, "top": home.origin.y + y + 0.06, "rail": home.origin.y + y,
		"land": land, "hatch": false, "ceiling": home.origin.y + y - 0.2, "tint": Color.WHITE, "bi": -1, "rung": step, "first": home.origin.y + step * 0.5})
	taken.append(Rect2(x + s * 0.4, z, 0, 0).grow(0.55))
	# A rail along the edge, but for the ladder.
	for r: Array in InteriorBuilder._cut([[-hw + 0.1, hw - 0.1]], z - 0.45, z + 0.45):
		if r[1] - r[0] < 0.5 or rng.randf() < 0.3:
			continue
		for h: float in [0.5, 0.95]:
			box(edge - s * 0.06 - 0.02, edge - s * 0.06 + 0.02, y + h - 0.05, y + h + 0.05, r[0], r[1], _timber(1.1), ALL)
		for z1: float in [r[0] + 0.05, r[1] - 0.05]:
			box(edge - s * 0.10 - 0.04, edge - s * 0.10 + 0.04, y, y + 1.0, z1 - 0.04, z1 + 0.04, _timber(1.1), SIDES | TOP, true)
		sheets.append_array(_upright_plate(edge - s * 0.06, r[0], r[1], y, y + 1.0))
	# Hay: bales in a stack, a loose heap, something behind it.
	var keep := taken
	taken = [Rect2(edge - s * 0.9, z, 0, 0).grow(0.75)]
	var up := home * Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	at = up
	var room := Rect2(l.position.x + 0.2, -hw * 0.82, l.size.x - 0.4, hw * 1.64)
	for q in rng.randi_range(1, 3):
		var nx := rng.randi_range(2, maxi(2, mini(5, int(room.size.x / 1.1))))
		var nz := rng.randi_range(1, 3)
		var size := Vector2(nx * 0.94, nz * 0.92)
		var where = _on_the_floor(size + Vector2(0.4, 0.3), true, room)
		if where != null:
			var o: Vector3 = where.origin
			_stack(Vector3(o.x - size.x * 0.5, 0, o.z - size.y * 0.5), nx, nz, rng.randi_range(2, 5), 0.3)
	for q in 2:
		var where = _on_the_floor(Vector2(2.6, 2.2), true, room)
		if where != null:
			inside(where, func(): _heap(1.2, rng.randf_range(0.4, 0.9)))
	for q in rng.randi_range(1, 2):
		var d := FurnitureCatalog.design(["footlocker", "crate_wood", "toolbox", "suitcase_old", "ammo_can", "crate_wood"][rng.randi() % 6])
		var size := FurnitureCatalog.size(rng, d)
		var where = _on_the_floor(Vector2(size.x, size.z), true, room)
		if where != null:
			_piece(d, size, up * (where as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.5, 0, -size.z * 0.5)))
	at = home
	taken = keep


func _plate(x0: float, x1: float, z0: float, z1: float, y: float) -> PackedVector3Array:
	var q := [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]
	var out := PackedVector3Array()
	for k: int in [0, 1, 2, 0, 2, 3]:
		out.append(at * (q[k] as Vector3))
	return out


func _upright_plate(x: float, z0: float, z1: float, y0: float, y1: float) -> PackedVector3Array:
	var q := [Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0)]
	var out := PackedVector3Array()
	for k: int in [0, 1, 2, 0, 2, 3]:
		out.append(at * (q[k] as Vector3))
	return out


## Loose hay.
func _heap(r: float, high: float) -> void:
	var c := skin(K.FM_STRAW)
	var n := 9
	var rim := []
	for k in n:
		var a := TAU * k / n
		var d := Vector2.from_angle(a) * r * rng.randf_range(0.8, 1.1)
		rim.append([Vector3(d.x, 0, d.y), Vector3(d.x * 0.62, high * rng.randf_range(0.55, 0.8), d.y * 0.62)])
	var tip := Vector3(0, high, 0)
	for k in n:
		var a: Array = rim[k]
		var e: Array = rim[(k + 1) % n]
		var out := ((a[0] + e[0]) as Vector3).normalized()
		quad(a[0], e[0], e[1], a[1], (out + Vector3(0, 0.7, 0)).normalized(), c, Vector2(a[0].x, a[0].z), Vector2(e[0].x, e[0].z), Vector2(e[1].x, e[1].z), Vector2(a[1].x, a[1].z))
		quad(a[1], e[1], tip, tip, (out * 0.4 + Vector3.UP).normalized(), c, Vector2(a[1].x, a[1].z), Vector2(e[1].x, e[1].z), Vector2.ZERO, Vector2.ZERO)
	bump(-r * 0.6, r * 0.6, 0.0, high * 0.55, -r * 0.6, r * 0.6)


## Under the lofts: stalls for horses or cows along the walls, and what a farmer needs.
func _below(lofts: Array, bay: Rect2, through: bool) -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var sides_ := []
	if through:
		if bay.position.x + hl > 2.8:
			sides_.append(Rect2(-hl, -hw, bay.position.x + hl, hw * 2.0))
		if hl - bay.end.x > 2.8:
			sides_.append(Rect2(bay.end.x, -hw, hl - bay.end.x, hw * 2.0))
	else:
		sides_ = [Rect2(-hl, -hw, hl * 2.0, bay.position.y + hw - 0.25), Rect2(-hl, bay.end.y + 0.25, hl * 2.0, hw - bay.end.y - 0.25)]
	var stalls := rng.randi() % 3
	for n in sides_.size():
		var r: Rect2 = sides_[n]
		if (n + stalls) % 2 == 0 or not through and stalls == 2:
			if through:
				_stalls_across(r)
			else:
				_stalls_along(r)
		elif through and rng.randf() < 0.6:
			_put_machine(MACHINES[rng.randi() % MACHINES.size()], r.grow(-0.5))
	taken.append(bay.grow(-0.6) if rng.randf() < 0.65 else Rect2())
	if through and rng.randf() < 0.3:
		_put_machine(["wagon", "tractor", "tractor"][rng.randi() % 3], bay)
	_furnish_some(FOR_BARNS, rng.randi_range(3, 5))
	for q in rng.randi_range(0, 2):
		_put_machine("pallet")
	var where = _on_the_floor(Vector2(2.0, 1.1))
	if where != null:
		inside(Transform3D(where.basis, where.origin), func(): _stack(Vector3(-0.94, 0, -0.46), 2, 1, rng.randi_range(1, 3), 0.3))


## Box stalls along both long walls of a part that lies beside the bay.
func _stalls_across(r: Rect2) -> void:
	var hw: float = p.r.hw
	var deep := minf(3.0, hw * 0.62)
	for s: float in [-1.0, 1.0]:
		var n := maxi(1, int(r.size.x / 2.9))
		var wide := r.size.x / n
		for q in n:
			var o := Rect2(r.position.x + q * wide, (-hw if s < 0.0 else hw - deep), wide, deep)
			_stall(o, s)


func _stalls_along(r: Rect2) -> void:
	var s := -1.0 if r.position.y < 0.0 else 1.0
	var n := maxi(1, int(r.size.x / 3.0))
	var wide := r.size.x / n
	if r.size.y < 1.6:
		return
	for q in n:
		if q == n / 2 and rng.randf() < 0.5:
			continue                          # room for tools
		_stall(Rect2(r.position.x + q * wide, r.position.y, wide, r.size.y), s)


## One stall: the wall of the barn behind it (s: at which side), its front open or with a door.
func _stall(o: Rect2, s: float) -> void:
	if not _free(o.grow(-0.35)):
		return
	taken.append(o)
	_straw(o.grow(-0.06))
	var c := _shade(_wood, DARK + 0.15)
	var front_z := o.end.y if s < 0.0 else o.position.y
	var high := 1.35
	for x: float in [o.position.x, o.end.x]:
		if absf(x) > float(p.r.hl) - 0.3:
			continue
		box(x - 0.03, x + 0.03, 0.05, high, o.position.y + 0.1, o.end.y, _tone(c), LEFT | RIGHT | TOP | FRONT | BACK)
		sheets.append_array(_upright_plate(x, o.position.y + 0.1, o.end.y, 0.0, high))
		box(x - 0.07, x + 0.07, 0.0, high + 0.5, front_z - 0.07, front_z + 0.07, _timber(), SIDES | TOP, true)
	# The front: boards, and a way in that stands open.
	var gap := 1.15
	var left := rng.randf() < 0.5
	var x0 := o.position.x + (gap if left else 0.0)
	var x1 := o.end.x - (0.0 if left else gap)
	if x1 - x0 > 0.3:
		for y: float in [0.12, 0.45, 0.78, 1.10]:
			box(x0, x1, y, y + 0.22, front_z - 0.02, front_z + 0.02, _tone(c), ALL)
		for z: float in [front_z]:
			var q := [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, high, z), Vector3(x0, high, z)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				sheets.append(at * (q[k] as Vector3))
	# A manger at the back, hay in it. Somebody may have hidden something there.
	var back := o.position.y + 0.2 if s < 0.0 else o.end.y - 0.2
	var z0 := back if s < 0.0 else back - 0.5
	var mx := clampf(o.get_center().x, o.position.x + 0.7, o.end.x - 0.7)
	if o.size.y > 1.9:
		box(mx - 0.6, mx + 0.6, 0.35, 0.80, z0, z0 + 0.5, _tone(c), ALL & ~TOP)
		flat(mx - 0.58, mx + 0.58, z0 + 0.02, z0 + 0.48, 0.72, skin(K.FM_STRAW))
		bump(mx - 0.6, mx + 0.6, 0.0, 0.80, z0, z0 + 0.5)
		if rng.randf() < 0.35:
			inside(Transform3D(Basis.IDENTITY, Vector3(mx - 0.6, 0.35, z0)), func(): _holder("Manger", 40, AABB(Vector3.ZERO, Vector3(1.2, 0.45, 0.5))))
	if rng.randf() < 0.5:
		var d := FurnitureCatalog.design("bucket")
		_piece(d, FurnitureCatalog.size(rng, d), at * Transform3D(Basis.IDENTITY, Vector3(o.end.x - 0.6 if left else o.position.x + 0.3, 0.012, o.get_center().y)))


## A lantern on a hook, long out of oil.
func _lantern(q: Vector3) -> void:
	detail(true)
	var iron := Color(0.16, 0.15, 0.15, K.STEEL / 255.0)
	rod(q, q + Vector3(0, -0.6, 0), 0.006, iron, 4)
	turned(q.x, q.z, [Vector2(0.0, q.y - 0.95), Vector2(0.075, q.y - 0.94), Vector2(0.085, q.y - 0.88), Vector2(0.05, q.y - 0.86)], 8, Color(0.44, 0.12, 0.10, K.PAINT / 255.0))
	turned(q.x, q.z, [Vector2(0.05, q.y - 0.86), Vector2(0.062, q.y - 0.79), Vector2(0.045, q.y - 0.72)], 8, Color(0.78, 0.76, 0.66, K.ENAMEL / 255.0))
	turned(q.x, q.z, [Vector2(0.055, q.y - 0.72), Vector2(0.06, q.y - 0.68), Vector2(0.0, q.y - 0.63)], 8, Color(0.44, 0.12, 0.10, K.PAINT / 255.0))
	detail(false)


# ------------------------------------------------------------------ the newer ones

func _shed_of_machines() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var area := hl * hw * 4.0
	if p.type == "wing" and area < 60.0:
		_furnish_some(FOR_SHEDS, 3)
		return
	# A way through from the door stays free.
	var way: int = p.r["in"]
	var hay := rng.randf() < 0.3
	_furnish_some(FOR_SHOPS, clampi(int(area / 40.0), 2, 6))
	if hay:
		for q in clampi(int(area / 60.0), 1, 5):
			_put_machine("round_bales" if rng.randf() < 0.5 else "bales")
	var left := MACHINES.duplicate()
	for q in clampi(int(area / 45.0), 1, 6):
		_put_machine(left.pop_at(rng.randi() % left.size()) if left.size() > 0 else "pallet")
	for q in rng.randi_range(1, 3):
		_put_machine("pallet")
	var where = _on_the_floor(Vector2(1.7, 1.7))
	if where != null:
		inside(where, func(): _tires())
	if way >= 0:
		detail(true)
		for x: float in ([0.0] if hl < 7.0 else [-hl * 0.5, hl * 0.5]):
			# Lamps that have no power any more.
			rod(Vector3(x, float(p.eave) + 0.1, 0), Vector3(x, float(p.eave) - 0.35, 0), 0.008, _iron(0.5), 4)
			turned(x, 0, [Vector2(0.20, float(p.eave) - 0.55), Vector2(0.06, float(p.eave) - 0.38), Vector2(0.0, float(p.eave) - 0.34)], 10, Color(0.55, 0.56, 0.55, K.GALVANIZED / 255.0))
		detail(false)


func _tires() -> void:
	for q in rng.randi_range(2, 5):
		var r := 0.42
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-0.05, 0.05), q * 0.22, rng.randf_range(-0.05, 0.05))), func():
			turned(0, 0, [Vector2(r * 0.6, 0.02), Vector2(r * 0.96, 0.0), Vector2(r, 0.05), Vector2(r, 0.17), Vector2(r * 0.96, 0.22), Vector2(r * 0.6, 0.20), Vector2(r * 0.6, 0.02)], 14, Color(RUBBER, K.PLASTIC / 255.0)))
	bump(-0.36, 0.36, 0.0, 0.8, -0.36, 0.36)


## A long house for chickens or pigs: pens on both sides of an aisle.
func _pens() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var aisle := 0.95
	var hens: bool = int(b.seed) % 5 < 3
	var steel := Color(0.52, 0.52, 0.50, K.GALVANIZED / 255.0)
	var n := maxi(2, roundi(hl * 2.0 / 4.6))
	for s: float in [-1.0, 1.0]:
		_straw(Rect2(-hl + 0.1, aisle if s > 0.0 else -hw + 0.1, hl * 2.0 - 0.2, hw - aisle - 0.1))
		for q in n:
			var x0 := lerpf(-hl, hl, float(q) / n)
			var x1 := lerpf(-hl, hl, float(q + 1) / n)
			var z := s * aisle
			var gate := rng.randf() < 0.3
			var a := x0 + 0.03
			var e := x1 - (1.2 if gate else 0.03)
			for y: float in ([0.25, 0.55, 0.85] if not hens else [0.05, 0.9]):
				rod(Vector3(a, y, z), Vector3(e, y, z), 0.017, steel, 5)
			box(x0 - 0.03, x0 + 0.03, 0.0, 1.0 if not hens else 1.9, z - 0.03, z + 0.03, steel, SIDES | TOP)
			detail(true)
			for k in range(1, int((e - a) / 0.16)):
				rod(Vector3(a + k * 0.16, 0.05, z), Vector3(a + k * 0.16, 0.9 if hens else 0.85, z), 0.005, steel, 3)
			detail(false)
			sheets.append_array(_rail_plate(a, e, z, 0.95))
			if q > 0:
				for y: float in [0.3, 0.8]:
					rod(Vector3(x0, y, z), Vector3(x0, y, s * (hw - 0.2)), 0.015, steel, 5)
				sheets.append_array(_upright_plate(x0, minf(z, s * (hw - 0.2)), maxf(z, s * (hw - 0.2)), 0.0, 0.85))
			var mid := (x0 + x1) * 0.5
			if hens:
				# Feeders and drinkers on ropes.
				for k in 2:
					var fx := lerpf(x0, x1, 0.3 + 0.4 * k)
					var fz := s * lerpf(aisle, hw, 0.45)
					turned(fx, fz, [Vector2(0.0, 0.12), Vector2(0.22, 0.13), Vector2(0.23, 0.19), Vector2(0.10, 0.20), Vector2(0.13, 0.55), Vector2(0.0, 0.62)], 8, Color(0.62, 0.12, 0.09, K.PLASTIC / 255.0) if k == 0 else Color(0.72, 0.60, 0.14, K.PLASTIC / 255.0))
					detail(true)
					rod(Vector3(fx, 0.6, fz), Vector3(fx, float(p.eave), fz), 0.006, _iron(0.5), 3)
					detail(false)
				_nests(Vector3(mid, 0.0, s * (hw - 0.16)), s, minf(3.0, x1 - x0 - 0.4))
			else:
				var fz := s * (hw - 0.55)
				box(mid - 0.8, mid + 0.8, 0.0, 0.30, fz - 0.2, fz + 0.2, steel, ALL)
				flat(mid - 0.76, mid + 0.76, fz - 0.16, fz + 0.16, 0.304, Color(0.50, 0.36, 0.18, K.PEBBLED / 255.0))
				bump(mid - 0.8, mid + 0.8, 0.0, 0.30, fz - 0.2, fz + 0.2)
	taken.append(Rect2(-hl, -hw, hl * 2.0, hw * 2.0))
	taken.clear()
	_keep_ways()
	# Feed at the end of the aisle.
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), func():
		_sack(Vector3(-hl + 0.6, 0.0, -0.4 if hens else 0.4)))
	b["hens"] = hens


func _rail_plate(x0: float, x1: float, z: float, y: float) -> PackedVector3Array:
	var q := [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, y, z), Vector3(x0, y, z)]
	var out := PackedVector3Array()
	for k: int in [0, 1, 2, 0, 2, 3]:
		out.append(at * (q[k] as Vector3))
	return out


## Nest boxes in two rows at a wall (s: at which side), `wide` in all. Eggs may be in them.
func _nests(q: Vector3, s: float, wide: float) -> void:
	var c := _tone(Color(0.60, 0.50, 0.36, K.OLD_WOOD / 255.0))
	c = _shade(c, 0.85)
	var n := maxi(2, int(wide / 0.36))
	var each := 0.36
	var d := 0.36
	inside(Transform3D(Basis(Vector3.UP, PI if s > 0.0 else 0.0), q), func():
		# Its back is at 0, it looks along +z.
		var x0 := -n * each * 0.5
		for row in 2:
			var y := 0.55 + row * 0.42
			box(x0, -x0, y, y + 0.025, 0.0, d, c, ALL)
			box(x0, -x0, y + 0.025, y + 0.11, d - 0.02, d, c, FRONT | TOP | BACK)
			flat(x0, -x0, 0.02, d - 0.03, y + 0.05, skin(K.FM_STRAW))
			for k in n + 1:
				box(x0 + k * each - 0.01, x0 + k * each + 0.01, y, y + 0.40, 0.0, d, c, LEFT | RIGHT | FRONT)
			detail(true)
			for k in n:
				if rng.randf() < 0.3:
					var ex := x0 + (k + 0.5) * each
					turned(ex, 0.18, [Vector2(0.0, y + 0.05), Vector2(0.021, y + 0.065), Vector2(0.018, y + 0.09), Vector2(0.0, y + 0.105)], 6, Color(0.80, 0.68, 0.55, K.ENAMEL / 255.0))
			detail(false)
			rod(Vector3(x0, y - 0.02, d + 0.12), Vector3(-x0, y - 0.02, d + 0.12), 0.016, c, 5)
		quad(Vector3(x0, 1.38, d + 0.04), Vector3(-x0, 1.38, d + 0.04), Vector3(-x0, 1.62, 0.0), Vector3(x0, 1.62, 0.0), Vector3(0, 0.8, 0.5).normalized(), c, Vector2(x0, 0), Vector2(-x0, 0), Vector2(-x0, 0.45), Vector2(x0, 0.45))
		bump(x0, -x0, 0.5, 1.5, 0.0, d)
		_holder("Nest boxes", 12, AABB(Vector3(x0, 0.5, 0.0), Vector3(n * each, 0.95, d))))


## Where cows lie between bars of steel, and the lane from which they are fed.
func _free_stalls() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var steel := Color(0.50, 0.51, 0.50, K.GALVANIZED / 255.0)
	var lane := 2.3
	for s: float in [-1.0, 1.0]:
		var z := s * lane
		# Bars through which they reach their feed.
		for y: float in [0.45, 1.25]:
			rod(Vector3(-hl + 3.0, y, z), Vector3(hl - 3.0, y, z), 0.028, steel, 6)
		var x := -hl + 3.0
		while x < hl - 3.0:
			box(x - 0.05, x + 0.05, 0.0, 1.35, z - 0.05, z + 0.05, steel, SIDES)
			detail(true)
			for k in range(1, 6):
				rod(Vector3(x + k * 0.4, 0.45, z), Vector3(x + k * 0.4 - 0.10, 1.25, z), 0.016, steel, 4)
			detail(false)
			x += 2.4
		box(-hl + 3.0, hl - 3.0, 0.0, 0.28, z - 0.08, z + 0.08, Color(CONCRETE, K.PAINT / 255.0), ALL)
		sheets.append_array(_rail_plate(-hl + 3.0, hl - 3.0, z, 1.3))
		# Feed swept against the bars.
		var fz := s * (lane - 0.45)
		for k in int((hl * 2.0 - 6.0) / 2.4):
			if rng.randf() < 0.75:
				inside(Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.38)), Vector3(-hl + 4.2 + k * 2.4, 0, fz)), func():
					_heap_of(Color(0.42, 0.37, 0.17, K.PEBBLED / 255.0), 1.1, 0.24))
		# Beds with loops between them.
		var bz := s * lerpf(lane, hw, 0.70)
		if hw - lane < 4.0:
			continue
		for side: float in [-1.0, 1.0]:
			x = -hl + 3.4
			while x < hl - 3.4:
				var z0 := bz
				var z1 := bz + side * 1.75
				bar([Vector3(x, 1.15, z0), Vector3(x, 1.15, z1 - side * 0.2), Vector3(x, 0.95, z1), Vector3(x, 0.55, z1 - side * 0.15), Vector3(x, 0.40, z0)], 0.024, steel, 5)
				x += 1.25
			var r := Rect2(-hl + 3.4, minf(bz, bz + side * 1.75), hl * 2.0 - 6.8, 1.75)
			_straw(r, 0.10)
			box(r.position.x, r.end.x, 0.0, 0.16, bz + side * 1.75 - 0.05, bz + side * 1.75 + 0.05, Color(CONCRETE, K.PAINT / 255.0), ALL)
			sheets.append_array(_rail_plate(-hl + 3.4, hl - 3.4, bz, 1.15))
		rod(Vector3(-hl + 3.4, 1.15, bz), Vector3(hl - 3.4, 1.15, bz), 0.03, steel, 6)
	# Posts under the ridge, water, and what stands about.
	var n := maxi(2, roundi(hl * 2.0 / 7.3))
	for q in range(1, n):
		var px := lerpf(-hl, hl, float(q) / n)
		for s: float in [-1.0, 1.0]:
			var pz := s * lerpf(lane, hw, 0.70)
			box(px - 0.09, px + 0.09, 0.0, roof_y(p, pz) - 0.1, pz - 0.09, pz + 0.09, _timber(1.1), SIDES, true)
			bump(px - 0.09, px + 0.09, 0.0, 3.0, pz - 0.09, pz + 0.09)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (hl - 1.5), 0, s * (lane + 1.6))), func(): machine("trough", rng.randi()))
		taken.append(Rect2(s * (hl - 1.5), s * (lane + 1.6), 0, 0).grow(1.2))
	taken.append(Rect2(-hl + 2.8, -hw, hl * 2.0 - 5.6, hw * 2.0))
	_furnish_some(FOR_BARNS, 3)
	if rng.randf() < 0.6:
		var keep := taken
		taken = []
		_put_machine(["tractor", "gravity", "spreader"][rng.randi() % 3], Rect2(-hl * 0.7, -lane + 0.65, hl * 1.4, lane * 2.0 - 1.3))
		taken = keep


func _heap_of(c: Color, r: float, high: float) -> void:
	turned(0, 0, [Vector2(r, 0.0), Vector2(r * 0.6, high * 0.75), Vector2(0.0, high)], 8, c)


func _coop() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	_straw(Rect2(-hl + THICK, -hw + THICK, (hl - THICK) * 2.0, (hw - THICK) * 2.0))
	var way: int = p.r["in"]
	# Nest boxes at a wall without the door.
	var wall := 1 if way != 1 else 0
	var s := 1.0 if wall == 0 else -1.0
	var wide := minf(hl * 1.3, 2.6)
	_nests(Vector3(-hl * 0.15, 0, s * (hw - THICK - 0.01)), s, wide)
	taken.append(Rect2(-hl * 0.15, s * (hw - 0.3), 0, 0).grow(0.3).expand(Vector2(-hl * 0.15 + wide * 0.5, s * hw)).expand(Vector2(-hl * 0.15 - wide * 0.5, s * hw)))
	# Poles to sleep on.
	var end := -1.0 if way != 3 else 1.0
	var c := _timber(1.2)
	for q in 3:
		var x := end * (hl - 0.35 - q * 0.32)
		rod(Vector3(x, 1.15 - q * 0.28, -hw + 0.1), Vector3(x, 1.15 - q * 0.28, hw - 0.1), 0.022, c, 5)
	taken.append(Rect2(end * (hl - 0.7), 0, 0, 0).grow_individual(0.6, hw, 0.6, hw))
	var fx := -end * hl * 0.35
	turned(fx, 0.0, [Vector2(0.0, 0.0), Vector2(0.20, 0.01), Vector2(0.21, 0.07), Vector2(0.10, 0.08), Vector2(0.12, 0.40), Vector2(0.0, 0.48)], 9, Color(0.60, 0.61, 0.60, K.GALVANIZED / 255.0))
	taken.append(Rect2(fx, 0, 0, 0).grow(0.25))
	_furnish_some(["bucket", "crate_wood", "crate_milk", "barrel"], 2)
	var where = _on_the_floor(Vector2(0.55, 0.9))
	if where != null:
		inside(where, func(): _sack(Vector3.ZERO))


## A corn crib: ears behind the boards on both sides, a way through the middle.
func _ears() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	var aisle := 0.5
	for o: Dictionary in p.walls[2].holes:
		if o.kind == "way":
			aisle = (o.t1 - o.t0) * 0.5
	for s: float in [-1.0, 1.0]:
		var z := s * aisle
		var wide := hw - aisle - 0.08
		if wide < 0.3:
			continue
		var level := rng.randf_range(1.0, 2.5)
		var c := _shade(_timber(1.2), 1.1)
		var y := 0.15
		while y < 2.9:
			box(-hl + 0.03, hl - 0.03, y, y + 0.11, z - 0.012, z + 0.012, _tone(c, 0.1), ALL & ~(LEFT | RIGHT))
			y += 0.19
		front_back(-hl + 0.05, hl - 0.05, 0.1, level, z + s * 0.03, skin(K.FM_EARS), s < 0.0)
		quad(Vector3(-hl + 0.05, level, z), Vector3(hl - 0.05, level, z), Vector3(hl - 0.05, level + 0.25, s * (hw - 0.06)), Vector3(-hl + 0.05, level + 0.25, s * (hw - 0.06)), Vector3.UP, skin(K.FM_EARS), Vector2(-hl, 0), Vector2(hl, 0), Vector2(hl, wide), Vector2(-hl, wide))
		for x: float in [-hl + 0.1, 0.0, hl - 0.1]:
			box(x - 0.05, x + 0.05, 0.0, 3.0, z - 0.05, z + 0.05, _timber(), SIDES, true)
		bump(-hl, hl, 0.0, 2.9, minf(z, s * hw), maxf(z, s * hw))
		inside(Transform3D(Basis.IDENTITY, Vector3(-hl * 0.5, 0.1, minf(z, z + s * 0.4))), func(): _holder("Corn crib", 600, AABB(Vector3.ZERO, Vector3(hl, 1.6, 0.4))))
		taken.append(Rect2(-hl, minf(z, s * hw), hl * 2.0, absf(s * hw - z)))
	if aisle > 1.3 and rng.randf() < 0.5:
		_put_machine("wagon" if aisle > 1.5 and hl > 3.4 else "pallet", Rect2(-hl + 0.3, -aisle + 0.05, hl * 2.0 - 0.6, aisle * 2.0 - 0.1))


func _hut() -> void:
	_furnish_some(FOR_SHEDS, clampi(int(p.r.hl * p.r.hw), 2, 6))
	if p.r.hl > 2.6 and rng.randf() < 0.6:
		_put_machine(["bales", "pallet", "disc", "plow"][rng.randi() % 4])
	_tools()


## Fork, shovel and rake leaning at the wall.
func _tools() -> void:
	var where = _at_the_wall(Vector2(0.9, 0.22), [0, 1, 2, 3], 1.4)
	if where == null:
		return
	inside(where, func():
		detail(true)
		for q in 3:
			var x := 0.15 + q * 0.28
			rod(Vector3(x, 0.32, 0.20), Vector3(x + 0.03, 1.55, 0.03), 0.015, Color(0.56, 0.44, 0.30, K.OLD_WOOD / 255.0), 5)
			match q:
				0:
					for k in 4:
						rod(Vector3(x - 0.09 + k * 0.06, 0.02, 0.235), Vector3(x - 0.09 + k * 0.06, 0.32, 0.20), 0.006, _iron(0.8), 4)
					rod(Vector3(x - 0.09, 0.32, 0.20), Vector3(x + 0.09, 0.32, 0.20), 0.008, _iron(0.8), 4)
				1:
					box(x - 0.11, x + 0.11, 0.02, 0.34, 0.195, 0.21, _iron(1.1))
				2:
					box(x - 0.18, x + 0.18, 0.02, 0.06, 0.20, 0.22, _iron(0.9))
		detail(false))
