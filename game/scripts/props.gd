class_name Props
extends RefCounted
## The loose things in a furnished room, house, shop or tent: what FurnitureKit.thing() marked, and the rows of books, cans and boxes on
## open shelves (the "goods" of containers). They are part of the furniture's meshes. When somebody takes one, its corners all move
## to one point, so it can't be seen any more; what was behind it is there anyway.

const PLACE := 50.0                  ## things are told apart by what they are and where, in steps of 1/50 m

var things: Array[Dictionary] = []   ## see FurnitureKit.things, and "key", "props"
var made: Array[Dictionary] = []     ## see FurnitureMaker.made
var goods: Array[Dictionary] = []    ## containers with rows of goods in them
var box := AABB()                    ## round all of them, in the space of the tile
var meshes: Array = []               ## main, fine, shadow
var shape: ConcavePolygonShape3D
var node: Node3D                     ## what they are drawn under
var _bare := {}                      ## number of a piece -> TriangleMesh, see surface()
var _round := AABB()                 ## round all of `made`, in the space of the tile, ...
var _round_of := -1                  ## ... when it had so many pieces


## Of what a maker made, before it becomes meshes. gone: keys of things somebody took from here. less: key of a container -> what
## is left of its goods, see show_goods().
static func of(kit: FurnitureKit, gone := {}, less := {}) -> Props:
	var out := Props.new()
	var bufs := [kit.main, kit.fine, kit.shadow]
	if kit is FurnitureMaker:
		for n in kit.made.size():
			var m: Dictionary = kit.made[n]
			if gone.is_empty() or not gone.has(piece_key(m)):
				continue
			# Somebody carried off all of it.
			m["gone"] = true
			for part in 3:
				_shut(bufs[part].v, m.v, part)
			_bury(kit.solid, m.v[5], m.v[11])
		if kit.made.any(func(m): return m.has("gone")):
			kit.containers.assign(kit.containers.filter(func(c): return not kit.made[c.piece].has("gone")))
		for c: Dictionary in kit.containers:
			c["props"] = weakref(out)
	for t in kit.things:
		t["key"] = key_of(t)
		if t.has("of") and kit is FurnitureMaker and kit.made[t.of].has("gone"):
			continue
		if gone.has(t.key):
			for part in 3:
				_shut(bufs[part].v, t.v, part)
			_bury(kit.solid, t.v[5], t.v[11])
			if kit is FurnitureMaker and t.has("of"):
				_mark(kit.made[t.of], t)
			continue
		t["props"] = weakref(out)
		out.things.append(t)
		var there: AABB = (t.at as Transform3D) * (t.box as AABB)
		out.box = there if out.things.size() == 1 else out.box.merge(there)
	if kit is FurnitureMaker:
		out.made = kit.made
		for c: Dictionary in kit.containers:
			if not c.has("goods"):
				continue
			out.goods.append(c)
			for g: Dictionary in c.goods:
				g["pos"] = bufs[g.part].v.slice(g.v[0], g.v[1])
				g["uv"] = bufs[g.part].uv.slice(g.v[0], g.v[1])
			if less.has(c.key):
				for change: Array in _shorter(c, less[c.key]):
					var b: FurnitureKit.Buf = bufs[change[0]]
					for q in change[2].size():
						b.v[change[1] + q] = change[2][q]
						b.uv[change[1] + q] = change[3][q]
	return out


static func key_of(t: Dictionary) -> String:
	var p: Vector3 = (t.at as Transform3D) * (t.box as AABB).get_center() * PLACE
	return "%s@%d,%d,%d" % [t.id, roundi(p.x), roundi(p.y), roundi(p.z)]


static func piece_key(m: Dictionary) -> String:
	var p: Vector3 = (m.at as Transform3D).origin * PLACE
	return "piece %s@%d,%d,%d" % [m.d, roundi(p.x), roundi(p.y), roundi(p.z)]


static func _shut(v: PackedVector3Array, range_: PackedInt32Array, part: int) -> void:
	for q in range(range_[part * 2], range_[6 + part * 2]):
		v[q] = v[range_[part * 2]]


## Something to bump into goes far under the floor: what is left of it must still be proper triangles.
static func _bury(solid: PackedVector3Array, from: int, to: int) -> void:
	for q in range(from, to):
		solid[q] = Vector3(solid[from].x + 0.01 * (q % 3), solid[from].y - 300.0, solid[from].z + (0.01 if q % 3 == 2 else 0.0))


## Remember that a piece has lost something, for surface().
static func _mark(piece: Dictionary, t: Dictionary) -> void:
	if not piece.has("lost"):
		piece["lost"] = {}
	piece.lost[int(t.n)] = true


# ------------------------------------------------------------------ taking

## Takes a thing out of the meshes. Returns the item it becomes.
func take(t: Dictionary) -> Dictionary:
	things.erase(t)
	for part in 3:
		var from: int = t.v[part * 2]
		var many: int = t.v[6 + part * 2] - from
		if many <= 0 or meshes.size() <= part or meshes[part] == null:
			continue
		var p := PackedVector3Array()
		p.resize(many)
		p.fill((t.at as Transform3D) * (t.box as AABB).get_center())
		(meshes[part] as ArrayMesh).surface_update_vertex_region(0, from * 12, p.to_byte_array())
	if shape != null and t.v[11] > t.v[5]:
		var faces := shape.get_faces()
		_bury(faces, t.v[5], t.v[11])
		shape.set_faces(faces)
	if t.has("of") and not made.is_empty():
		_mark(made[t.of], t)
		_bare.erase(t.of)
	return item(t)


## Takes a whole piece of furniture out of the meshes, with the small things that belong to it.
func take_piece(n: int) -> void:
	var m := made[n]
	m["gone"] = true
	things.assign(things.filter(func(t): return int(t.get("of", -1)) != n))
	goods.assign(goods.filter(func(c): return int(c.piece) != n))
	for part in 3:
		var from: int = m.v[part * 2]
		var many: int = m.v[6 + part * 2] - from
		if many <= 0 or meshes.size() <= part or meshes[part] == null:
			continue
		var p := PackedVector3Array()
		p.resize(many)
		p.fill((m.at as Transform3D).origin)
		(meshes[part] as ArrayMesh).surface_update_vertex_region(0, from * 12, p.to_byte_array())
	if shape != null and m.v[11] > m.v[5]:
		var faces := shape.get_faces()
		_bury(faces, m.v[5], m.v[11])
		shape.set_faces(faces)
	_bare.erase(n)


func item(t: Dictionary) -> Dictionary:
	var more: Dictionary = (t.more as Dictionary).duplicate(true)
	if Books.is_a(t):
		# Something to read looks like its cover from the moment somebody takes it.
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([key_of(t), made[t.of].r if t.has("of") and not made.is_empty() else 0])
		more["book"] = Books.pick(t.id, rng)
		return Items.make(t.id, more)
	if t.has("of") and not made.is_empty() and not more.has("v"):
		var m := made[t.of]
		more["of"] = {"d": m.d, "s": m.s, "l": m.l, "r": m.r, "n": t.n}
	return Items.make(t.id, more)


## What of the row of goods in a container is to be seen. left: what kind -> how many of them are in there.
func show_goods(c: Dictionary, left: Dictionary) -> void:
	for change: Array in _shorter(c, left):
		var mesh: ArrayMesh = meshes[change[0]] if meshes.size() > change[0] else null
		if mesh == null:
			continue
		mesh.surface_update_vertex_region(0, change[1] * 12, (change[2] as PackedVector3Array).to_byte_array())
		var format := mesh.surface_get_format(0)
		var many := mesh.surface_get_array_len(0)
		var wide := RenderingServer.mesh_surface_get_format_attribute_stride(format, many)
		var skip := RenderingServer.mesh_surface_get_format_offset(format, many, Mesh.ARRAY_TEX_UV)
		var uv: PackedVector2Array = change[3]
		for q in uv.size():
			mesh.surface_update_attribute_region(0, (change[1] + q) * wide + skip, PackedVector2Array([uv[q]]).to_byte_array())


## [[which mesh, first corner, corners, their places in the picture], ...] of a container's rows of goods, which get shorter from
## the right, the last row first.
static func _shorter(c: Dictionary, left: Dictionary) -> Array:
	var out := []
	var have := left.duplicate()
	var n := 0
	for g: Dictionary in c.goods:
		if not g.get("also", false):
			n = mini(int(have.get(g.k, 0)), int(g.n))
			have[g.k] = int(have.get(g.k, 0)) - n
		var pos: PackedVector3Array = g.pos.duplicate()
		var uv: PackedVector2Array = g.uv.duplicate()
		var at: Transform3D = g.at
		var back := at.affine_inverse()
		var end := lerpf(g.x[0], g.x[1], float(n) / float(g.n))
		for q in pos.size():
			var p := back * pos[q]
			if n == 0:
				pos[q] = pos[0]
			elif p.x > end:
				uv[q].x -= (p.x - end) * float(g.get("per", 1.0))
				p.x = end
				pos[q] = at * p
		out.append([g.part, g.v[0], pos, uv])
	return out


# ------------------------------------------------------------------ finding

## Things within reach of a point in the space of the tile: [thing, how far], ...
func near(p: Vector3, within: float) -> Array:
	var out := []
	if things.is_empty() or not box.grow(within).has_point(p):
		return out
	for t in things:
		var at: Transform3D = t.at
		if at.origin.distance_squared_to(p) > 36.0:
			continue
		var b: AABB = t.box
		var q := at.affine_inverse() * p
		var far := q.distance_to(q.clamp(b.position, b.end))
		if far < within:
			out.append([t, far])
	return out


## Where a line meets the furniture itself, boards of shelves and all, in the space of the tile: {"position", "normal", "piece": number of
## the piece in `made`} or {}.
func surface(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	# (Asked for every room around, twelve times a second: most of them the line doesn't come near.)
	if _round_of != made.size():
		_round_of = made.size()
		for n in made.size():
			var b: AABB = (made[n].at as Transform3D) * (made[n].box as AABB)
			_round = b if n == 0 else _round.merge(b)
		_round = _round.grow(0.05)
	if not _round.has_point(from) and _round.intersects_segment(from, to) == null:
		return best
	for n in made.size():
		var m := made[n]
		if m.has("gone"):
			continue
		var back := (m.at as Transform3D).affine_inverse()
		var a := back * from
		var b := back * to
		if (m.box as AABB).intersects_segment(a, b) == null and not (m.box as AABB).has_point(a):
			continue
		if not _bare.has(n):
			_bare[n] = ItemLooks.triangles(m)
		if _bare[n] == null:
			continue
		var hit: Dictionary = (_bare[n] as TriangleMesh).intersect_segment(a, b)
		if hit.is_empty():
			continue
		var p: Vector3 = (m.at as Transform3D) * (hit.position as Vector3)
		if best.is_empty() or p.distance_squared_to(from) < (best.position as Vector3).distance_squared_to(from):
			var nrm: Vector3 = ((m.at as Transform3D).basis * (hit.normal as Vector3)).normalized()
			best = {"position": p, "normal": nrm if nrm.dot(to - from) < 0.0 else -nrm, "piece": n}
	return best


## Forget what surface() worked out.
func rest() -> void:
	_bare.clear()
