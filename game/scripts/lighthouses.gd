class_name Lighthouses
extends RefCounted
## Every lighthouse of Michigan at its real place, to walk into and climb: data/lighthouses.json says what each is made of
## (tools/lighthouses.py), LighthouseHomes builds it, once, when its tile is built. The map's own building there goes away.
## FenceGates opens the doors, Ladders uses the ladders. plan() and build() run on worker threads.

const FILE := "res://data/lighthouses.json"
const TILE := 1000.0
const NEAR := 230.0              ## from here on one sees the simple version
const WORDS := 60.0
const BANK := 9.0                ## the ground is level under a light, and so many meters around it back to what it was
const STEEP := 1.2

static var all: Array = []       ## as in the file
static var _by_tile := {}
static var _made := {}
static var _read := false
static var _lock := Mutex.new()


static func load_list() -> void:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if data is Array:
			all = data
			for n in all.size():
				var k := Vector2i((Vector2(all[n].at[0], all[n].at[1]) / TILE).floor())
				_by_tile[k] = _by_tile.get(k, []) + [n]
	_lock.unlock()


static func on_tile(k: Vector2i) -> Array:
	load_list()
	return _by_tile.get(k, [])


## The model of one. Any thread may ask.
static func model(n: int) -> LighthouseKit.Light:
	_lock.lock()
	var m: LighthouseKit.Light = _made.get(n)
	_lock.unlock()
	if m == null:
		m = LighthouseHomes.new().light(all[n])
		_lock.lock()
		_made[n] = m
		_lock.unlock()
	return m


## By name, for the search of AddressBook, in the same form: the nearest to `here` first.
static func find(words: PackedStringArray, here: Vector2) -> Array:
	load_list()
	var telling := Array(" ".join(words).replace("-", " ").split(" ", false)).filter(func(w: String) -> bool: return not w in ["light", "lighthouse", "lights", "lighthouses", "station"])
	if words.is_empty():
		return []
	var out := []
	for l: Dictionary in all:
		var own := String(l.n).to_lower().replace("-", " ").replace("'", "").replace("(", "").replace(")", "").replace(".", "").split(" ", false)
		if not telling.all(func(w: String) -> bool: return Array(own).any(func(o: String) -> bool: return o.begins_with(w.replace("'", "").replace(".", "")))):
			continue
		var w := Vector2(l.at[0], l.at[1])
		var k := Vector2i((w / TILE).floor())
		out.append({"title": l.n, "place": "built %d" % int(l.y), "note": "lighthouse", "w": w, "k": k, "at": Vector2(w.x - k.x * TILE, (k.y + 1) * TILE - w.y), "flags": AddressBook.NO_BUILDING,
			"look": Vector2.ZERO, "rank": w.distance_to(here), "lighthouse": all.find(l)})
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.rank < q.rank)
	return out


## Where somebody stands who asked for light n, and what they look at: [feet, goal] in the scene. On land some steps away from it, else
## on its crib at the ladder. Empty if it isn't there.
static func arrive(tile: Dictionary, n: int, world: WorldStreamer) -> Array:
	for e: Dictionary in tile.get("lighthouses", []):
		if e.n != n:
			continue
		var there: Transform3D = (tile.node as Node3D).global_transform * (e.at as Transform3D)
		var l: Dictionary = all[n]
		var m := model(n)
		var goal := there * Vector3(0.0, m.deck * 0.6, 0.0)
		if l.has("roofed"):
			return [there * Vector3(0.0, 0.1, float(l.tower.r[0]) + 1.0), goal]
		if l.has("base") and not l.base.has("land"):
			if not l.base.has("pier"):
				return [there * (m.ladders[0].land as Vector3), goal]
			# Out on its pier, a few steps from it.
			var way: Array = Piers.ways.get(l.n, [])
			var foot := Vector3(0.0, 0.1, float(l.base.r) * float(l.base.get("long", 1.0)) - 0.4)
			for q in range(0, way.size(), 2):
				var a := Vector2(way[q] - l.at[0], way[q + 1] - l.at[1])
				if q > 0:
					var b := Vector2(way[q - 2] - l.at[0], way[q - 1] - l.at[1])
					a = b.lerp(a, clampf((14.0 - b.length()) / maxf(a.length() - b.length(), 0.1), 0.0, 1.0))
				if a.length() > 13.0 or q == way.size() - 2:
					var p := world.to_scene(Vector2(l.at[0], l.at[1]) + a, float(l.water) + float(l.base.h) + 0.1)
					return [p, goal]
			return [there * foot, goal]
		var space := world.get_world_3d().direct_space_state
		var cap := CapsuleShape3D.new()
		cap.radius = 0.4
		cap.height = Player.TALL
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = 1 | FenceKit.SOLID_LAYER
		for far: float in [13.0, 10.0, 17.0, 7.0, 5.0, 3.5]:
			for turn: float in [35.0, -35.0, 0.0, 60.0, -60.0, 90.0, -90.0]:
				var a := deg_to_rad(turn)
				var p := there * Vector3(sin(a) * (far + m.foot[0][1] * 0.5), 0.0, cos(a) * far)
				var w := world.to_world(p)
				var ground := world.height_at(w)
				if is_nan(ground) or ground < float(l.water) + 0.15 or absf(ground - there.origin.y) > 4.0:
					continue
				var top := world.surface_at(w, ground + 1.0)
				p.y = (float(top[0]) if not top.is_empty() else ground) + 0.15
				q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (Player.TALL * 0.5 + 0.1))
				if space.intersect_shape(q, 1).is_empty() and not world.trees.in_the_way(p, 0.6):
					return [p, goal]
	return []


# ------------------------------------------------------------------ the plan of a tile

## Where the lights of a tile stand: t.lighthouses = [{"n", "at": Transform3D, "rings": what they cover}]. Takes the map's buildings
## there away and levels the ground. Before everything that counts buildings.
static func plan(t: Dictionary) -> void:
	if t.has("lighthouses"):
		return
	var k := Vector2i(t.i, t.j)
	var own := on_tile(k)
	if own.is_empty():
		return
	var out := []
	for n: int in own:
		var l: Dictionary = all[n]
		var p := Vector2(l.at[0] - k.x * TILE, (k.y + 1) * TILE - l.at[1])
		var a := deg_to_rad(float(l.face))
		var front := Vector2(sin(a), -cos(a))
		var basis := Basis(Vector3(-cos(a), 0.0, -sin(a)), Vector3.UP, Vector3(front.x, 0.0, front.y))
		var foot := footprint(l)
		var rings := foot.map(func(f: Array) -> PackedVector2Array:
			var ring := PackedVector2Array()
			for c: Vector2 in [Vector2(f[0], f[2]), Vector2(f[1], f[2]), Vector2(f[1], f[3]), Vector2(f[0], f[3])]:
				var w := basis * Vector3(c.x, 0.0, c.y)
				ring.append(p + Vector2(w.x, w.z))
			return ring)
		var y := MapTileBuilder.height_at(t, p.x, p.y)
		var base: Dictionary = l.get("base", {})
		if l.has("roofed"):
			y += _raise(t, p, float(l.roofed))
			out.append({"n": n, "at": Transform3D(basis, Vector3(p.x, y, p.y)), "rings": []})
			continue
		if not base.is_empty() and not base.has("land"):
			y = float(l.water) + float(base.h)
			_sink(t, rings, y - 0.45)
		else:
			y = maxf(_level(t, rings, p), float(l.water) + 0.5) + float(base.get("h", 0.0))
			# (Two of them side by side stand on the same ground.)
			for other: Dictionary in out:
				var beside: Dictionary = all[other.n]
				if not beside.has("roofed") and (not beside.has("base") or beside.base.has("land")) and (other.at as Transform3D).origin.distance_to(Vector3(p.x, y, p.y)) < 45.0:
					y = other.at.origin.y - float(beside.get("base", {}).get("h", 0.0)) + float(base.get("h", 0.0))
			_flatten(t, rings, y - float(base.get("h", 0.0)))
		_clear(t, rings)
		out.append({"n": n, "at": Transform3D(basis, Vector3(p.x, y, p.y)), "rings": rings})
	t["lighthouses"] = out


## What a light covers, before it is built: [x0, x1, z0, z1], ...
static func footprint(l: Dictionary) -> Array:
	var r := float(l.tower.r[0]) + 0.3
	var out := [[-r, r, -r, r]]
	if l.has("base"):
		var b: float = float(l.base.r) + 0.2
		out.append([-b, b, -b * float(l.base.get("long", 1.0)), b * float(l.base.get("long", 1.0))])
	if l.has("house"):
		var b: Array = l.house.box
		out.append([b[0] - 0.4, b[1] + 0.4, b[2] - 0.4, b[3] + 0.4])
		if l.house.at is float and float(l.house.at) > 0.0:
			out.append([-1.0, 1.0, b[3], -r])
	return out


## (A light on a tall building: the map has this one far too low.)
static func _raise(t: Dictionary, p: Vector2, high: float) -> float:
	for b: Dictionary in t.vec.get("buildings", []):
		var ring := InteriorBuilder._ring(b)
		if ring.size() >= 3 and Geometry2D.is_point_in_polygon(p, ring):
			var g := MapTileBuilder.height_at(t, p.x, p.y)
			b["t"] = maxf(float(b.t), float(b.b) + high)
			return float(b.t) - g
	return 0.0


static func _level(t: Dictionary, rings: Array, p: Vector2) -> float:
	var hs := [MapTileBuilder.height_at(t, p.x, p.y)]
	for ring: PackedVector2Array in rings:
		for q in ring:
			hs.append(MapTileBuilder.height_at(t, clampf(q.x, 0.0, TILE), clampf(q.y, 0.0, TILE)))
	hs.sort()
	return hs[hs.size() / 2]


static func _flatten(t: Dictionary, rings: Array, y: float) -> void:
	var h: PackedFloat32Array = t.h
	var s: float = t.s
	var w := int(t.n) + 1
	var pad := s * 1.45
	for ring: PackedVector2Array in rings:
		var box := Rect2(ring[0], Vector2.ZERO)
		for q in ring:
			box = box.expand(q)
		box = box.grow(pad + BANK)
		for r in range(maxi(0, floori(box.position.y / s)), mini(w - 1, ceili(box.end.y / s)) + 1):
			for c in range(maxi(0, floori(box.position.x / s)), mini(w - 1, ceili(box.end.x / s)) + 1):
				var far := Mall.away(Vector2(c, r) * s, ring)
				if far < pad + BANK:
					h[r * w + c] = lerpf(y, h[r * w + c], smoothstep(pad, pad + BANK, far))
	t.h = h


## No map building, no plants where it stands.
## A pier may not come up through the floor.
static func _sink(t: Dictionary, rings: Array, y: float) -> void:
	var h: PackedFloat32Array = t.h
	var s: float = t.s
	var w := int(t.n) + 1
	for ring: PackedVector2Array in rings:
		var box := Rect2(ring[0], Vector2.ZERO)
		for q in ring:
			box = box.expand(q)
		box = box.grow(s * 1.45)
		for r in range(maxi(0, floori(box.position.y / s)), mini(w - 1, ceili(box.end.y / s)) + 1):
			for c in range(maxi(0, floori(box.position.x / s)), mini(w - 1, ceili(box.end.x / s)) + 1):
				if h[r * w + c] > y and Mall.away(Vector2(c, r) * s, ring) < s * 1.45:
					h[r * w + c] = y
	t.h = h


static func _clear(t: Dictionary, rings: Array) -> void:
	if t.vec.has("buildings"):
		t.vec.buildings = (t.vec.buildings as Array).filter(func(b: Dictionary) -> bool:
			var o := InteriorBuilder._ring(b)
			return o.size() < 3 or not rings.any(func(r: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(o, r).is_empty()))
	var n: int = t.m
	var cell := TILE / n
	var lc: PackedByteArray = t.lc
	for ring: PackedVector2Array in rings:
		var box := Rect2(ring[0], Vector2.ZERO)
		for q in ring:
			box = box.expand(q)
		box = box.grow(3.0)
		for r in range(clampi(int(box.position.y / cell), 0, n - 1), clampi(int(box.end.y / cell), 0, n - 1) + 1):
			for c in range(clampi(int(box.position.x / cell), 0, n - 1), clampi(int(box.end.x / cell), 0, n - 1) + 1):
				if lc[r * n + c] & 127 != GroundPaint.WATER:
					lc[r * n + c] |= GroundPaint.NO_VEG
	t.lc = lc


## Where no fence may run: the lights and a step around them.
static func grounds(t: Dictionary) -> Array:
	var out := Piers.outlines(Vector2i(t.i, t.j))
	for l: Dictionary in t.get("lighthouses", []):
		for r: PackedVector2Array in l.rings:
			var ring := r.duplicate()
			if Geometry2D.is_polygon_clockwise(ring):
				ring.reverse()
			out.append_array(Geometry2D.offset_polygon(ring, 1.2))
	return out


## Where no tree may stand: for Woods.ways().
static func ways(t: Dictionary) -> Array:
	var out := []
	for l: Dictionary in t.get("lighthouses", []):
		for r: PackedVector2Array in l.rings:
			var mid := (r[0] + r[2]) * 0.5
			out.append([mid, r[0].distance_to(mid) + 1.5])
	return out


# ------------------------------------------------------------------ building it

## near: with its doors, rooms and what one bumps into.
static func build(t: Dictionary, near_: bool, gates: Dictionary) -> Array:
	var out := []
	for l: Dictionary in t.get("lighthouses", []):
		var m := model(l.n)
		var e := {"n": l.n, "at": l.at, "far": m.far.mesh(), "near": near_, "doors": [], "ladders": []}
		out.append(e)
		if not near_:
			continue
		for q in m.doors.size():
			var d: Dictionary = m.doors[q]
			var at: Transform3D = l.at * (d.at as Transform3D)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = d.mesh
			mm.instance_count = 1
			mm.set_instance_transform(0, at)
			mm.set_instance_color(0, Color.WHITE)
			mm.custom_aabb = AABB(at.origin, Vector3.ZERO).grow(2.6)
			var latch := at * Vector3(d.size.x, 0.0, 0.0)
			var g := {"id": hash("lighthouse/%s/%d" % [all[l.n].n, q]), "kind": -1, "a": Vector2(at.origin.x, at.origin.z), "b": Vector2(latch.x, latch.z), "high": d.size.y, "side": 1,
				"at": at, "swing": d.swing, "roll": false, "word": "door", "index": 0, "mm": mm}
			e.doors.append(g)
			var there := Vector2i(((g.a as Vector2) / 32.0).floor())
			gates[there] = gates.get(there, []) + [g]
		for q in m.ladders.size():
			e.ladders.append(_placed(m.ladders[q], l.at))
		e["bb"] = Rect2(l.at.origin.x, l.at.origin.z, 0.0, 0.0).grow(Vector2(m.box.size.x, m.box.size.z).length() * 0.7 + 4.0)
	return out


## A ladder in the tile's space.
static func _placed(l: Dictionary, at: Transform3D) -> Dictionary:
	var o := l.duplicate()
	for part: String in ["p", "body"]:
		var p := at * Vector3(l[part].x, 0.0, l[part].y)
		o[part] = Vector2(p.x, p.z)
	var w := at.basis * Vector3(l["in"].x, 0.0, l["in"].y)
	o["in"] = Vector2(w.x, w.z)
	o["land"] = at * (l.land as Vector3)
	for part: String in ["low", "top", "rail", "ceiling", "first"]:
		o[part] = float(l[part]) + at.origin.y
	return o


## Adds them to the node of a tile. On the main thread.
static func show(node: Node3D, made: Array) -> void:
	for e: Dictionary in made:
		var hold := Node3D.new()
		hold.name = "Lighthouse"
		hold.transform = e.at
		hold.add_to_group("lighthouses")
		hold.set_meta("light", e.n)
		node.add_child(hold)
		var far := _part(hold, e.far, WorldAssets.camp_material(), true)
		if not e.near:
			continue
		var m := model(e.n)
		far.visibility_range_begin = NEAR
		var shade := _part(hold, e.far, WorldAssets.camp_material(), true)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = NEAR
		_part(hold, m.main, WorldAssets.camp_material(), false).visibility_range_end = NEAR
		if m.room != null:
			# (Measured from the middle of it, and one looks up from the foot of a high one.)
			_part(hold, m.room, WorldAssets.camp_room_material(), false).visibility_range_end = 30.0 + m.box.size.y * 0.6
		var body := StaticBody3D.new()
		body.name = "Walls"
		body.collision_layer = FenceKit.SOLID_LAYER
		body.collision_mask = 0
		PhysicsServer3D.body_add_shape(body.get_rid(), m.shape.get_rid())
		hold.add_child(body)
		for g: Dictionary in e.doors:
			g["node"] = node
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = g.mm
			mmi.material_override = WorldAssets.camp_material()
			mmi.visibility_range_end = NEAR
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mmi)
		e["hinges"] = []
		for lid: Variant in m.lids:
			if lid == null:
				e.hinges.append(null)
				continue
			var hinge := Node3D.new()
			var at: Transform3D = lid[0]
			hinge.position = at.origin
			hinge.rotation = Vector3(0.0, at.basis.get_euler().y, 0.0)
			hinge.set_meta("way", -1.0)
			hold.add_child(hinge)
			var leaf := _part(hinge, lid[1], WorldAssets.camp_material(), false)
			leaf.visibility_range_end = 60.0
			e.hinges.append(hinge)


static func _part(parent: Node3D, mesh: Mesh, look: Material, shadow: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ for the rest of the game

static func ladders_near(made: Array, k: Vector2i, here: Vector2, far: float, node: Node3D) -> Array:
	var out := []
	for e: Dictionary in made:
		for q in e.ladders.size():
			if here.distance_to(e.ladders[q].body) < far:
				out.append({"id": "%d_%d_light%d_%d" % [k.x, k.y, e.n, q], "l": e.ladders[q], "node": node, "lid": e.hinges[q] if e.has("hinges") else null})
	return out


## What can be searched in them, as FurnitureStreamer has buildings: added to `into`.
static func near(into: Dictionary, made: Array, k: Vector2i, node: Node3D, here: Vector2) -> void:
	for e: Dictionary in made:
		if not e.has("bb") or not (e.bb as Rect2).has_point(here):
			continue
		var key := "light/%d_%d/%d" % [k.x, k.y, e.n]
		if not e.has("containers"):
			e["containers"] = model(e.n).containers.map(func(c: Dictionary) -> Dictionary:
				var o := c.duplicate()
				o["at"] = e.at * (c.at as Transform3D)
				o["key"] = "%s/%d" % [key, int(c.id)]
				o["room"] = "lighthouse"
				return o)
		into[key] = {"k": k, "bb": e.bb, "node": node, "containers": e.containers}
