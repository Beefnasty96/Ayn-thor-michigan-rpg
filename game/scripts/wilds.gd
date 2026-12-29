class_name Wilds
extends RefCounted
## What there is to find far from the roads: boulders the ice has left (many together here and there, and more of them the farther
## north), trees the wind has thrown over, the chimney of a farm that is gone, somebody's shelter, a still, and now and then a cabin
## that is on no map, or a cave (Caves). The same in every game: it hangs on the place only.
## plan() decides with the tile, before the ground is painted; the cabins and other finds go into the plan of Campgrounds, which has
## doors, places to search and simple versions for models like that (CampWilds). build() makes the boulders. Safe on worker threads.

const TILE := 1000.0
const STEP := 12.5               ## one chance for a boulder on every square of this size
const PIECE := 250.0             ## a mesh covers so many meters of a tile
const VIEW := 520.0              ## to the middle of a piece
const EDGE := 34.0               ## finds keep this far from the edge of a tile
const SHAPES := 9
const SMALL_ONE := 0.55          ## smaller ones have few triangles

## Chance for boulders on a square, by the ground.
const CHANCE := {GroundPaint.TREE: 0.020, GroundPaint.SHRUB: 0.013, GroundPaint.SCRUB: 0.016, GroundPaint.MEADOW: 0.004, GroundPaint.MOSS: 0.018,
	GroundPaint.WETLAND: 0.004, GroundPaint.ROCK: 0.110, GroundPaint.SAND: 0.005, GroundPaint.BANK: 0.030}
const REGIONS := [0.55, 0.85, 1.35, 1.90]          ## south, north, eastern and western Upper Peninsula (Woods.regions_at)
const GRANITE := [Color(0.56, 0.55, 0.53), Color(0.48, 0.47, 0.46), Color(0.62, 0.52, 0.47), Color(0.42, 0.44, 0.43), Color(0.60, 0.57, 0.49), Color(0.50, 0.42, 0.39)]

## Cabins nobody knows of: in one of five wooded tiles, in the north in nearly one of three.
const CABINS := {"wild_trapper": 0.30, "wild_deercamp": 0.26, "wild_aframe": 0.16, "wild_stone": 0.14, "wild_hermit": 0.14}
const CABIN := 0.20
const CABIN_NORTH := 0.30
## Other finds: how many tiles of woods out of a hundred have one.
const FINDS := {"wild_ruin": 0.12, "wild_shelter": 0.16, "wild_still": 0.05, "wild_fire": 0.20}

static var _field: FastNoiseLite
static var _big := []            ## [corners of triangles, normals, light in x]
static var _small := []


## Once, on the main thread.
static func prepare() -> void:
	if _field != null:
		return
	_field = FastNoiseLite.new()
	_field.seed = 31
	_field.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_field.frequency = 1.0 / 230.0
	_field.fractal_octaves = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for q in SHAPES:
		_big.append(_shape(rng, 1))
		_small.append(_shape(rng, 0))


# ------------------------------------------------------------------ where

## Roads and buildings of a tile, to keep away from them.
class Around:
	const CELL := 40.0
	var lines := {}                  ## cell -> [[a, b, half the width, on foot], ...]
	var walls := {}                  ## cell -> corners of buildings and points along their walls

	func _init(t: Dictionary) -> void:
		for list: Array in [t.vec.get("roads", []), t.get("around", {}).get("roads", [])]:
			for r: Dictionary in list:
				var p: Variant = r.get("p", r.get("pts"))
				var flat := p is Array
				var foot: bool = r.get("c", "") in Campgrounds.Roads.ON_FOOT
				for q in range(0, p.size() - 5, 3) if flat else range(0, p.size() - 1):
					var a := Vector2(p[q], p[q + 1]) if flat else p[q] as Vector2
					var b := Vector2(p[q + 3], p[q + 4]) if flat else p[q + 1] as Vector2
					var to := Rect2(a, Vector2.ZERO).expand(b)
					for y in range(floori(to.position.y / CELL), floori(to.end.y / CELL) + 1):
						for x in range(floori(to.position.x / CELL), floori(to.end.x / CELL) + 1):
							lines.get_or_add(Vector2i(x, y), []).append([a, b, float(r.get("w", 6.0)) * 0.5, foot])
		for b: Dictionary in t.vec.get("buildings", []):
			var ring := InteriorBuilder._ring(b)
			for q in ring.size():
				var a := ring[q]
				var e := ring[(q + 1) % ring.size()]
				for n in ceili(a.distance_to(e) / 12.0):
					var p := a.move_toward(e, n * 12.0)
					walls.get_or_add(Vector2i((p / CELL).floor()), PackedVector2Array()).append(p)

	## Is a road (or, closer, a path) or a building that near?
	func near(p: Vector2, road: float, path: float, wall: float) -> bool:
		var far := maxf(road, maxf(path, wall)) + 6.0
		for y in range(floori((p.y - far) / CELL), floori((p.y + far) / CELL) + 1):
			for x in range(floori((p.x - far) / CELL), floori((p.x + far) / CELL) + 1):
				var c := Vector2i(x, y)
				for l: Array in lines.get(c, []):
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])) < l[2] + (path if l[3] else road):
						return true
				for w: Vector2 in walls.get(c, PackedVector2Array()):
					if w.distance_to(p) < wall:
						return true
		return false


## Leaves t.wilds = {"stones": [[place, radius, turned, tint, moss, shape], ...], "keep": where nothing grows, as "yard_keep"}, and puts
## its finds into t.camps.
static func plan(t: Dictionary, near: bool) -> void:
	if not near or t.get("open_water", false) or t.has("wilds"):
		return
	var out := {"stones": [], "keep": {"items": PackedFloat32Array(), "grid": {}}, "cabin": null}
	t["wilds"] = out
	var x0: float = t.i * TILE
	var y0: float = (t.j + 1) * TILE
	var region := Woods.regions_at(x0 + 500.0, y0 - 500.0)
	var lc: PackedByteArray = t.lc
	var woods := lc.count(GroundPaint.TREE) / float(lc.size())
	if woods < 0.02 and lc.count(GroundPaint.SHRUB) + lc.count(GroundPaint.SCRUB) + lc.count(GroundPaint.MEADOW) + lc.count(GroundPaint.ROCK) == 0:
		return
	var around := Around.new(t)
	if woods > 0.22:
		var cave := Caves.plan(t, around, region, woods, out)
		if not cave.is_empty():
			t["cave"] = cave
			_keep(out, cave.foot[0], cave.foot[1], cave.foot[2])
	if woods > 0.10:
		_finds(t, out, around, region, woods)
	_boulders(t, out, around, region)


static func _cover(t: Dictionary, p: Vector2) -> int:
	var m: int = t.m
	return t.lc[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)]


## Nothing may grow there, or be put there later (Bunkers, TreeHouses).
static func _keep(out: Dictionary, a: Vector2, b: Vector2, half: float) -> void:
	var id: int = out.keep.items.size() / 6
	out.keep.items.append_array([a.x, a.y, b.x, b.y, half, FrontYards.THING])
	StreetEdges._mark(out.keep.grid, a, b, half + FrontYards.MARGIN, [id])


## Does something of ours stand within `more` meters (up to FrontYards.MARGIN) of p?
static func taken(t: Dictionary, p: Vector2, more: float) -> bool:
	return FrontYards.crowded(t.get("wilds", {}).get("keep", {}), p, more)


static func _boulders(t: Dictionary, out: Dictionary, around: Around, region: PackedFloat32Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.i, t.j, "boulders"])
	var x0: float = t.i * TILE
	var y0: float = (t.j + 1) * TILE
	var share := 0.0
	for r in 4:
		share += region[r] * REGIONS[r]
	var up := region[2] + region[3]
	var camps: Dictionary = t.get("camps", {}).get("keep", {})
	var walks: Dictionary = t.get("walks", {}).get("keep", {})
	if t.has("cave"):
		# More of the rock the cave is in, but none before its mouth.
		var c: Dictionary = t.cave
		for q in rng.randi_range(7, 12):
			var a := (c.dir as Vector2).angle() + rng.randf_range(-2.0, 2.0)
			var size := rng.randf_range(0.4, 1.7)
			_lay(t, out, around, camps, walks, rng, (c.p as Vector2) + c.dir * 6.0 + Vector2.from_angle(a) * rng.randf_range(7.0, 19.0), size, GRANITE[rng.randi() % GRANITE.size()])
	var n := int(TILE / STEP)
	for r in n:
		for c in n:
			var roll := rng.randf()
			if roll > 0.9:
				continue
			var p := (Vector2(c, r) + Vector2(rng.randf(), rng.randf())) * STEP
			var chance: float = CHANCE.get(_cover(t, p), 0.0) * share
			if roll >= chance * 7.0:
				continue
			# Where the ice melted, many lie together.
			if roll >= chance * (0.6 + 6.4 * smoothstep(0.24, 0.55, _field.get_noise_2d(x0 + p.x, y0 - p.y))):
				continue
			var luck := rng.randf()
			var size := rng.randf_range(0.30, 0.85)
			if luck < 0.035:
				size = rng.randf_range(1.8, 3.0 + 0.8 * up)
			elif luck < 0.24:
				size = rng.randf_range(0.85, 1.8)
			var tint: Color = GRANITE[rng.randi() % GRANITE.size()]
			if not _lay(t, out, around, camps, walks, rng, p, size, tint):
				continue
			for q in rng.randi_range(0, 3 if size < 1.0 else 5):
				var small := clampf(size * rng.randf_range(0.22, 0.60), 0.18, 1.0)
				_lay(t, out, around, camps, walks, rng, p + Vector2.from_angle(rng.randf() * TAU) * (size + small * rng.randf_range(0.6, 2.2)), small, tint if rng.randf() < 0.6 else GRANITE[rng.randi() % GRANITE.size()])


static func _lay(t: Dictionary, out: Dictionary, around: Around, camps: Dictionary, walks: Dictionary, rng: RandomNumberGenerator, p: Vector2, size: float, tint: Color) -> bool:
	if p.x < size or p.y < size or p.x > TILE - size or p.y > TILE - size:
		return false
	var on := _cover(t, p) & 127
	if not CHANCE.has(on) or around.near(p, size + 1.6, size + 0.7, size + (5.0 if size < 0.8 else 14.0)):
		return false
	for q in 4 if size > 0.6 else 0:
		if not CHANCE.has(_cover(t, p + Vector2.from_angle(TAU * q / 4.0) * (size + 1.5)) & 127):
			return false
	if Airfields.covers(t, p) or Lighthouses.grounds(t).any(func(r: PackedVector2Array) -> bool: return Mall.away(p, r) < size + 1.0):
		return false
	if FrontYards.crowded(walks, p, size + 0.4) or taken(t, p, size * 0.5) or not camps.is_empty() and Campgrounds.crowds(camps, p, size * 3.0):
		return false
	var shade := rng.randf_range(0.86, 1.10)
	# Moss likes it in the woods.
	var moss := rng.randf_range(0.25, 1.0) if on in [GroundPaint.TREE, GroundPaint.MOSS, GroundPaint.WETLAND] else rng.randf_range(0.0, 0.35)
	var form := Vector3(size * rng.randf_range(0.85, 1.25), size * rng.randf_range(0.62, 1.05), size * rng.randf_range(0.85, 1.15))
	var way := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.30, 0.30)) * Basis.from_scale(form)
	var y := MapTileBuilder.height_at(t, p.x, p.y) + form.y * rng.randf_range(0.10, 0.36)
	out.stones.append([Transform3D(way, Vector3(p.x, y, p.y)), size, Color(tint.r * shade, tint.g * shade, tint.b * shade, moss), rng.randi() % SHAPES])
	_keep(out, p, p, size * 0.8)
	return true


# ------------------------------------------------------------------ finds

static func _finds(t: Dictionary, out: Dictionary, around: Around, region: PackedFloat32Array, woods: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.i, t.j, "finds"])
	var camps: Dictionary = t.get("camps", {})
	if camps.is_empty():
		camps = {"items": [], "pads": [], "keep": {}, "numbers": [], "names": [], "huts": []}
	var before: int = camps.items.size()
	var id := "wild/%d_%d" % [t.i, t.j]
	# (The first number of a generator hangs too much on its seed.)
	if float(absi(hash([id, "cabin"])) % 1000) < 1000.0 * lerpf(CABIN_NORTH, CABIN, region[0]) * smoothstep(0.18, 0.40, woods):
		_cabin(t, out, camps, around, rng, id)
	for name: String in FINDS:
		if rng.randf() < FINDS[name] * smoothstep(0.10, 0.45, woods):
			var p := _place(t, out, around, rng, 45.0, 14.0, 60.0, 5.0, 0.10)
			if p != Vector2.INF:
				var it := _erect(t, out, camps, name, p, Vector2.from_angle(rng.randf() * TAU), id)
				if name == "wild_fire" and rng.randf() < 0.5:
					# Somebody has slept here.
					var away := Vector2.from_angle(rng.randf() * TAU)
					_erect(t, out, camps, ["dome_small", "tunnel", "tent_flat"][rng.randi() % 3], p + away * 4.6, -away, id).tint = Campgrounds.TENTS[rng.randi() % Campgrounds.TENTS.size()]
				it.room = "tent"
	# Trees the wind has thrown.
	for q in int(woods * 11.0 * rng.randf_range(0.4, 1.3) + rng.randf()):
		var p := _place(t, out, around, rng, 12.0, 8.0, 18.0, 4.0, 0.22)
		if p != Vector2.INF:
			_erect(t, out, camps, ["wild_thrown", "wild_thrown_old", "wild_snapped"][rng.randi() % 3], p, Vector2.from_angle(rng.randf() * TAU), "%s/%d" % [id, q])
	if camps.items.size() > before:
		t["camps"] = camps


## A place in the woods that far from roads, paths and buildings, with trees `clear` meters around it, not steeper than that; or Vector2.INF.
static func _place(t: Dictionary, out: Dictionary, around: Around, rng: RandomNumberGenerator, road: float, path: float, wall: float, clear: float, steep: float, tries := 26) -> Vector2:
	var camps: Dictionary = t.get("camps", {}).get("keep", {})
	for _n in tries:
		var p := Vector2(rng.randf_range(EDGE, TILE - EDGE), rng.randf_range(EDGE, TILE - EDGE))
		if _cover(t, p) != GroundPaint.TREE:
			continue
		var ok := true
		for q in 16:
			ok = ok and _cover(t, p + Vector2.from_angle(TAU * q / 8.0) * clear * (1.0 if q < 8 else 2.2)) & 127 in [GroundPaint.TREE, GroundPaint.SHRUB, GroundPaint.MOSS]
		if not ok:
			continue
		var h := MapTileBuilder.height_at(t, p.x, p.y)
		for q in 8:
			ok = ok and absf(MapTileBuilder.height_at(t, p.x + cos(TAU * q / 8.0) * clear, p.y + sin(TAU * q / 8.0) * clear) - h) < steep * clear
		if t.has("cave") and (t.cave.bb as AABB).grow(clear + 6.0).has_point(Vector3(p.x, t.cave.z, p.y)):
			continue
		if ok and not around.near(p, road, path, wall) and not taken(t, p, 2.4) and (camps.is_empty() or not Campgrounds.crowds(camps, p, 40.0)):
			return p
	return Vector2.INF


static func _erect(t: Dictionary, out: Dictionary, camps: Dictionary, name: String, p: Vector2, front: Vector2, id: String, level := false) -> Campgrounds.Item:
	var it := Campgrounds._put(t, camps, name, p, front, "%s/%s" % [id, name], level)
	var box := CampModels.of(name).box
	var a := it.at * Vector3(box.position.x, 0, box.get_center().z)
	var b := it.at * Vector3(box.end.x, 0, box.get_center().z)
	var half := box.size.z * 0.5
	var long := box.size.x
	if box.size.z > box.size.x:
		a = it.at * Vector3(box.get_center().x, 0, box.position.z)
		b = it.at * Vector3(box.get_center().x, 0, box.end.z)
		half = box.size.x * 0.5
		long = box.size.z
	var from := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	# (Round ends: they start inside.)
	_keep(out, from.lerp(to, minf(half * 0.6 / long, 0.5)), to.lerp(from, minf(half * 0.6 / long, 0.5)), half + 0.1)
	return it


## A cabin on level ground deep in the woods, and what its owner needs around it.
static func _cabin(t: Dictionary, out: Dictionary, camps: Dictionary, around: Around, rng: RandomNumberGenerator, id: String) -> void:
	var p := _place(t, out, around, rng, 110.0, 38.0, 150.0, 11.0, 0.09, 90)
	if p == Vector2.INF:
		p = _place(t, out, around, rng, 75.0, 30.0, 110.0, 9.0, 0.12, 60)
		if p == Vector2.INF:
			return
	var name := Campgrounds._pick(rng, CABINS)
	var front := Vector2.from_angle(rng.randf() * TAU)
	var hut := {"p": p, "foot": Campgrounds._corners(p, front, CampModels.of(name).box)}
	Campgrounds._level(t, [hut])
	var it := _erect(t, out, camps, name, p, front, id, true)
	it.at.origin.y = hut.z
	it.room = "cabin"
	camps.huts.append(hut.foot)
	out.cabin = {"p": p, "front": front, "name": name}
	var box := CampModels.of(name).box
	var side := Vector2(front.y, -front.x)
	var on := func(x: float, z: float) -> Vector2: return p + side * x + front * z
	var hand := 1.0 if rng.randf() < 0.5 else -1.0
	var x1 := box.end.x if hand > 0.0 else -box.position.x
	_erect(t, out, camps, "wild_fire", on.call(-hand * rng.randf_range(0.5, 1.5), box.end.z + rng.randf_range(4.0, 5.0)), front, id)
	_erect(t, out, camps, "wild_woodrack", on.call(hand * (x1 + 1.6), rng.randf_range(-1.5, 0.5)), front.rotated(rng.randf_range(-0.2, 0.2)), id)
	_erect(t, out, camps, "wild_block", on.call(hand * (x1 + 2.0), box.end.z + 1.2), front.rotated(rng.randf() * TAU), id)
	# The outhouse, a walk away behind it.
	var back: Vector2 = on.call(-hand * rng.randf_range(4.0, 8.0), box.position.z - rng.randf_range(8.0, 12.0))
	if _cover(t, back) & 127 == GroundPaint.TREE:
		_erect(t, out, camps, "wild_outhouse", back, (on.call(0.0, box.position.z) - back).normalized(), id).room = "vault"
	# Trodden earth before the door and round the fire.
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var cell := TILE / m
	for y in range(-3, 4):
		for x in range(-3, 4):
			var q := p + front * (box.end.z * 0.5 + 1.0) + Vector2(x, y) * cell
			if q.distance_to(p + front * (box.end.z * 0.5 + 1.0)) < box.size.z * 0.5 + 1.6 and _cover(t, q) == GroundPaint.TREE:
				lc[int(q.y / cell) * m + int(q.x / cell)] = GroundPaint.DIRT
	t.lc = lc


# ------------------------------------------------------------------ from the plan to meshes

## {"meshes": one for each piece of the tile that has boulders, "shape"}
static func build(t: Dictionary) -> Dictionary:
	var stones: Array = t.get("wilds", {}).get("stones", [])
	if stones.is_empty():
		return {}
	var out := {"meshes": []}
	var pieces := {}
	var hard := PackedVector3Array()
	for s: Array in stones:
		var at: Transform3D = s[0]
		var form: Array = (_big if s[1] > SMALL_ONE else _small)[s[3]]
		var key := Vector2i((Vector2(at.origin.x, at.origin.z) / PIECE).floor())
		if not pieces.has(key):
			pieces[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
		var p: Array = pieces[key]
		var v: PackedVector3Array = at * (form[0] as PackedVector3Array)
		p[0].append_array(v)
		p[1].append_array(_normals(at.basis, form[1]))
		p[2].append_array(form[2])
		var c := PackedColorArray()
		c.resize(v.size())
		c.fill(s[2])
		p[3].append_array(c)
		if s[1] > 0.3:
			hard.append_array(v)
	for key: Vector2i in pieces:
		var p: Array = pieces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = p[0]
		arrays[Mesh.ARRAY_NORMAL] = p[1]
		arrays[Mesh.ARRAY_TEX_UV] = p[2]
		arrays[Mesh.ARRAY_COLOR] = p[3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.meshes.append(mesh)
	out["shape"] = FenceKit._shape(hard)
	return out


## Normals of a shape that was stretched.
static func _normals(b: Basis, n: PackedVector3Array) -> PackedVector3Array:
	var out: PackedVector3Array = Transform3D(b.inverse().transposed(), Vector3.ZERO) * n
	for q in range(0, out.size(), 3):
		var one := out[q].normalized()
		out[q] = one
		out[q + 1] = one
		out[q + 2] = one
	return out


static func show(node: Node3D, made: Dictionary) -> void:
	for mesh: ArrayMesh in made.get("meshes", []):
		var mi := MeshInstance3D.new()
		mi.name = "Boulders"
		mi.mesh = mesh
		mi.material_override = WorldAssets.boulder_material()
		mi.visibility_range_end = VIEW
		node.add_child(mi, true)
	if made.get("shape") != null:
		var body := StaticBody3D.new()
		body.name = "Boulders_solid"
		body.collision_layer = FenceKit.SOLID_LAYER
		body.collision_mask = 0
		var faces := CollisionShape3D.new()
		faces.shape = made.shape
		body.add_child(faces)
		node.add_child(body)


## A boulder of radius 1: a ball from which flat pieces have come off.
static func _shape(rng: RandomNumberGenerator, times: int) -> Array:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var v := []
	for p: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		v.append(p.normalized())
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _n in times:
		var mids := {}
		var half := func(a: int, b: int) -> int:
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not mids.has(key):
				mids[key] = v.size()
				v.append(((v[a] + v[b]) as Vector3).normalized())
			return mids[key]
		var finer := []
		for e: Array in f:
			var a: int = half.call(e[0], e[1])
			var b: int = half.call(e[1], e[2])
			var c: int = half.call(e[2], e[0])
			finer.append_array([[e[0], a, c], [e[1], b, a], [e[2], c, b], [a, b, c]])
		f = finer
	for _n in rng.randi_range(6, 9) if times > 0 else 4:
		var n := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.2, rng.randfn()).normalized()
		var d := rng.randf_range(0.60, 0.84)
		for q in v.size():
			var over: float = (v[q] as Vector3).dot(n) - d
			if over > 0.0:
				v[q] -= n * over
	for q in v.size():
		v[q] *= rng.randf_range(0.95, 1.05)
	var out := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	for e: Array in f:
		var p := [v[e[0]], v[e[1]], v[e[2]]]
		if maxf(p[0].y, maxf(p[1].y, p[2].y)) < -0.45:
			continue                         # deep in the ground
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		if n.dot(p[0] + p[1] + p[2]) < 0.0:
			n = -n
			p = [p[0], p[2], p[1]]
		for q: Vector3 in p:
			out[0].append(q)
			out[1].append(n)
			out[2].append(Vector2(lerpf(0.55, 1.0, smoothstep(-0.35, 0.45, q.y)), 0.0))
	return out
