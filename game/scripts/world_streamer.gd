class_name WorldStreamer
extends Node3D
## Streams 1 km tiles around a target and keeps a floating origin so positions stay
## small even though Michigan is ~900 km across.
##
## World coordinates are EPSG:3078 meters (x east, y north). A world point (x, y, z)
## sits at Vector3(x - origin.x, z, -(y - origin.y)) in the scene.

signal origin_shifted(offset: Vector3)

const TILE := 1000.0
const TREE_VIEW := 800.0     ## trees are hidden beyond this distance (meters)
const SIGN_VIEW := 600.0     ## stop signs and traffic lights
const PLATE_VIEW := 320.0    ## street names (both to the middle of a 250 m piece of a tile)

@export var near_radius := 1     ## tiles (Chebyshev) with full detail and collision
@export var far_radius := 3      ## tiles with coarse terrain and buildings
@export var max_jobs := 3        ## concurrent background builds
@export var recenter_distance := 1500.0

var catalog: MapCatalog
var origin := Vector2.ZERO        ## world meters at the scene origin (always a tile corner)
var target: Node3D
var assets: WorldAssets

var _loaded := {}                 ## Vector2i -> {"node": Node3D, "lod": int, "data": Dictionary}
var _pending := {}                ## Vector2i -> lod being built
var _done: Array = []
var _mutex := Mutex.new()
var _tasks := {}                  ## task id -> Vector2i

## Interiors of the buildings near the player (see InteriorBuilder).
const INTERIOR_RADIUS := 40.0     ## build insides of buildings this close (meters)
const INTERIOR_KEEP := 60.0       ## and drop them past this
const MAX_INTERIORS := 12
const DOOR_OPEN_DIST := 2.4
var _interiors := {}              ## "i_j_b" -> {"k", "bi", "node" (null while building)}
var _int_tasks := {}              ## task id -> key
var _int_done: Array = []
var _int_timer := 0.0
var furniture := FurnitureStreamer.new(self)


func setup(map_catalog: MapCatalog, tree_density: float) -> void:
	catalog = map_catalog
	assets = WorldAssets.new(tree_density)


func set_origin_near(world_xy: Vector2) -> void:
	origin = Vector2(floor(world_xy.x / TILE) * TILE, floor(world_xy.y / TILE) * TILE)


func to_scene(world_xy: Vector2, z: float) -> Vector3:
	return Vector3(world_xy.x - origin.x, z, -(world_xy.y - origin.y))


func to_world(p: Vector3) -> Vector2:
	return Vector2(origin.x + p.x, origin.y - p.z)


## A point of the scene, seen from tile k's node.
func to_tile(k: Vector2i, p: Vector3) -> Vector3:
	return Vector3(p.x + origin.x - k.x * TILE, p.y, p.z + (k.y + 1) * TILE - origin.y)


func tile_of(world_xy: Vector2) -> Vector2i:
	return Vector2i(floori(world_xy.x / TILE), floori(world_xy.y / TILE))


func is_available(k: Vector2i) -> bool:
	var st := catalog.status(k)
	return st == MapCatalog.TILE or st == MapCatalog.WATER


## Produce the decoded data for a tile (worker-thread safe).
static func _source(cat: MapCatalog, k: Vector2i) -> Dictionary:
	match cat.status(k):
		MapCatalog.TILE:
			return MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y)
		MapCatalog.WATER:
			return MapTileBuilder.water_tile(k.x, k.y, cat.water_level(k))
	return {}


## Terrain height at a world point, if its tile is loaded (else NAN).
func height_at(world_xy: Vector2) -> float:
	var k := tile_of(world_xy)
	if not _loaded.has(k):
		return NAN
	var d: Dictionary = _loaded[k].data
	return MapTileBuilder.height_at(d, world_xy.x - k.x * TILE, (k.y + 1) * TILE - world_xy.y)


## The decoded tile under a world point (read-only: worker threads may be using it).
func tile_data(world_xy: Vector2) -> Dictionary:
	return _loaded[tile_of(world_xy)].data


## True when the tile under a world point is loaded in full detail (ground, roads, collision).
func has_surface(world_xy: Vector2) -> bool:
	var k := tile_of(world_xy)
	return _loaded.has(k) and not _loaded[k].ride.is_empty()


## The surface wheels roll on at a world point: [height, normal, on_road], or [] when its
## tile isn't loaded in full detail. See RideSurface.sample for from_z.
func surface_at(world_xy: Vector2, from_z: float) -> Array:
	var k := tile_of(world_xy)
	if not _loaded.has(k) or _loaded[k].ride.is_empty():
		return []
	var p := _local(k, world_xy)
	return RideSurface.sample(_loaded[k].data, _loaded[k].ride, p.x, p.y, from_z)


## Water at a world point: [level, current east, current south (m/s)], or [] on dry land.
func water_at(world_xy: Vector2) -> PackedFloat32Array:
	var k := tile_of(world_xy)
	if not _loaded.has(k) or _loaded[k].ride.is_empty():
		return PackedFloat32Array()
	var p := _local(k, world_xy)
	return RideSurface.water_at(_loaded[k].ride, p.x, p.y)


## Synchronously build the tiles around a point (used at spawn and for screenshots).
func load_now(world_xy: Vector2, radius: int) -> void:
	var c := tile_of(world_xy)
	for dj in range(-radius, radius + 1):
		for di in range(-radius, radius + 1):
			var k := c + Vector2i(di, dj)
			var src := _source(catalog, k)
			if src.is_empty():
				continue
			var lod := MapTileBuilder.LOD_NEAR if maxi(absi(di), absi(dj)) <= near_radius else MapTileBuilder.LOD_FAR
			_attach(MapTileBuilder.build(src, lod, assets.shared))


func _process(_delta: float) -> void:
	if target == null:
		return
	_maybe_recenter()
	_collect_finished()
	_schedule()
	_int_timer -= _delta
	if _int_timer <= 0.0:
		_int_timer = 0.3
		_update_interiors()
		furniture.update(_interiors, target.global_position)
	_collect_interiors()
	furniture.collect(_interiors)
	_animate_doors(_delta)


func _maybe_recenter() -> void:
	var p := target.global_position
	if absf(p.x) < recenter_distance and absf(p.z) < recenter_distance:
		return
	var shift := Vector3(roundf(p.x / TILE) * TILE, 0, roundf(p.z / TILE) * TILE)
	origin += Vector2(shift.x, -shift.z)
	for k in _loaded:
		_loaded[k].node.position -= shift
	# Move the player with the world, so they stay at the same real-world spot.
	target.global_position -= shift
	origin_shifted.emit(shift)


func _schedule() -> void:
	var c := tile_of(to_world(target.global_position))
	# Wanted tiles, nearest first.
	var wanted := []
	var need_regions: Array = []
	for dj in range(-far_radius, far_radius + 1):
		for di in range(-far_radius, far_radius + 1):
			var k := c + Vector2i(di, dj)
			var st := catalog.status(k)
			if st == MapCatalog.NEED_PACK:
				var r := MapCatalog.region_of(k)
				if not r in need_regions:
					need_regions.append(r)
				continue
			if st == MapCatalog.NONE:
				continue
			var ring := maxi(absi(di), absi(dj))
			var lod := MapTileBuilder.LOD_NEAR if ring <= near_radius else MapTileBuilder.LOD_FAR
			wanted.append([ring, k, lod])
	wanted.sort_custom(func(a, b): return a[0] < b[0])
	# Map packs for the area around the player, the player's own region first.
	var here := MapCatalog.region_of(c)
	need_regions.sort_custom(func(a, b): return (a - here).length_squared() < (b - here).length_squared())
	for r in need_regions:
		catalog.request_pack(r)
	for w in wanted:
		if _pending.size() >= max_jobs:
			break
		var k: Vector2i = w[1]
		var lod: int = w[2]
		if _pending.has(k):
			continue
		if _loaded.has(k) and _loaded[k].lod == lod:
			continue
		_pending[k] = lod
		var cat := catalog
		var shared := assets.shared
		var id := WorkerThreadPool.add_task(func():
			var src := _source(cat, k)
			var res := {"i": k.x, "j": k.y, "lod": lod, "empty": true}
			if not src.is_empty():
				res = MapTileBuilder.build(src, lod, shared)
			_mutex.lock()
			_done.append(res)
			_mutex.unlock())
		_tasks[id] = k
	# Unload tiles that drifted out of range (one ring of hysteresis).
	for k: Vector2i in _loaded.keys():
		var d := k - c
		if maxi(absi(d.x), absi(d.y)) > far_radius + 1:
			_loaded[k].node.queue_free()
			_loaded.erase(k)


func _collect_finished() -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for res in batch:
		var k := Vector2i(res.i, res.j)
		_pending.erase(k)
		_attach(res)


func _attach(res: Dictionary) -> void:
	var k := Vector2i(res.i, res.j)
	if res.get("empty", false):
		return
	if _loaded.has(k):
		_loaded[k].node.queue_free()
	var node := Node3D.new()
	node.name = "Tile_%d_%d" % [k.x, k.y]
	node.position = to_scene(Vector2(k.x * TILE, (k.y + 1) * TILE), 0.0)
	var ground_mat: ShaderMaterial = assets.terrain_material_for(res.ground)
	_add_mesh(node, res.terrain, ground_mat, "Terrain")
	var wm := _add_mesh(node, res.get("water"),
		assets.water_material if res.lod == MapTileBuilder.LOD_NEAR else assets.water_far_material, "Water")
	if wm:
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Roads lie flat on the ground: a shadow under them would make them look like they float.
	for flat: MeshInstance3D in [_add_mesh(node, res.get("roads"), assets.road_material, "Roads"), _add_mesh(node, res.get("verges"), ground_mat, "Verges")]:
		if flat != null:
			flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_mesh(node, res.get("bridges"), assets.road_material, "Bridges")
	var b := _add_mesh(node, res.get("buildings"),
		assets.building_material if res.lod == MapTileBuilder.LOD_NEAR else assets.building_far_material, "Buildings")
	if b and res.lod == MapTileBuilder.LOD_FAR:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mm: MultiMesh in res.get("trees", []):
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = TREE_VIEW
		node.add_child(mmi)
	if res.get("door_mm"):
		var dmi := MultiMeshInstance3D.new()
		dmi.name = "Doors"
		dmi.multimesh = res.door_mm
		dmi.visibility_range_end = 600.0
		node.add_child(dmi)
	for sign: Dictionary in res.get("signs", []):
		_add_sign(node, sign)
	var street: Dictionary = res.get("street", {})
	for m: ArrayMesh in street.get("signs", []):
		_add_mesh(node, m, assets.sign_material, "StreetSigns").visibility_range_end = SIGN_VIEW
	for m: ArrayMesh in street.get("plates", []):
		var names := _add_mesh(node, m, assets.sign_material, "StreetNames")
		names.visibility_range_end = PLATE_VIEW
		names.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if res.has("ground_shape"):
		var body := StaticBody3D.new()
		body.name = "Collision"
		var ground := CollisionShape3D.new()
		ground.shape = res.ground_shape
		var s: float = res.data.s
		# HeightMapShape3D is centred on its node with 1 unit spacing.
		ground.position = Vector3(TILE / 2, 0, TILE / 2)
		ground.scale = Vector3(s, s, s)
		body.add_child(ground)
		if res.get("building_shape"):
			var bs := CollisionShape3D.new()
			bs.shape = res.building_shape
			body.add_child(bs)
		if res.get("bridge_shape"):
			var br := CollisionShape3D.new()
			br.shape = res.bridge_shape
			body.add_child(br)
		if street.has("shape"):
			var poles := CollisionShape3D.new()
			poles.shape = street.shape
			body.add_child(poles)
		node.add_child(body)
	add_child(node)
	_loaded[k] = {"node": node, "lod": res.lod, "data": res.data, "doors": res.get("doors", []),
		"door_mm": res.get("door_mm"), "ride": res.get("ride", {})}


## Business name over a door, readable from the street.
func _add_sign(parent: Node3D, sign: Dictionary) -> void:
	var text := String(sign.text).strip_edges()
	if text == "":
		return
	if text.length() > 28:
		text = text.substr(0, 27) + "…"
	var d: Dictionary = sign.door
	var inward: Vector2 = d.in
	var c: Vector2 = d.c
	var out := Vector3(-inward.x, 0, -inward.y)
	var label := Label3D.new()
	label.text = text
	label.font_size = 56
	label.pixel_size = 0.0045
	label.outline_size = 12
	label.modulate = Color(1.0, 0.97, 0.88)
	label.outline_modulate = Color(0.05, 0.05, 0.06)
	label.double_sided = false
	label.visibility_range_end = 120.0
	label.basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
	label.position = Vector3(c.x, float(d.floor) + InteriorBuilder.DOOR_H + 0.42, c.y) + out * 0.06
	parent.add_child(label)


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, label: String) -> MeshInstance3D:
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func is_loaded(k: Vector2i) -> bool:
	return _loaded.has(k)


func loaded_count() -> int:
	return _loaded.size()


func pending_count() -> int:
	return _pending.size()


# ------------------------------------------------------------------ interiors

static func _rect_dist(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0)
	var dy := maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)
	return sqrt(dx * dx + dy * dy)


func _local(k: Vector2i, w: Vector2) -> Vector2:
	return Vector2(w.x - k.x * TILE, (k.y + 1) * TILE - w.y)


## Start building the insides of the nearest buildings, drop the ones left behind.
func _update_interiors() -> void:
	var w := to_world(target.global_position)
	var c := tile_of(w)
	var near := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not _loaded.has(k) or _loaded[k].lod != MapTileBuilder.LOD_NEAR:
				continue
			var p := _local(k, w)
			var doors: Array = _loaded[k].doors
			for bi in doors.size():
				var d: Dictionary = doors[bi]
				if d.is_empty():
					continue
				var dist := _rect_dist(d.bb, p)
				if dist < INTERIOR_KEEP:
					near.append([dist, k, bi])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var keep := {}
	for e in near:
		if keep.size() >= MAX_INTERIORS:
			break
		var key := "%d_%d_%d" % [e[1].x, e[1].y, e[2]]
		if _interiors.has(key) or e[0] < INTERIOR_RADIUS:
			keep[key] = e
	for key in _interiors.keys():
		var it: Dictionary = _interiors[key]
		var gone: bool = not keep.has(key) or not _loaded.has(it.k) or _loaded[it.k].lod != MapTileBuilder.LOD_NEAR
		if it.node != null and not is_instance_valid(it.node):
			gone = true  # its tile was rebuilt
		if gone and it.node != null:
			if is_instance_valid(it.node):
				it.node.queue_free()
			_close_door(it.k, it.bi)
			_interiors.erase(key)
	_open_windows()
	for key in keep:
		if _interiors.has(key):
			continue
		var k: Vector2i = keep[key][1]
		var bi: int = keep[key][2]
		var data: Dictionary = _loaded[k].data
		var b: Dictionary = data.vec.buildings[bi]
		var door: Dictionary = _loaded[k].doors[bi]
		_interiors[key] = {"k": k, "bi": bi, "node": null}
		var id := WorkerThreadPool.add_task(func():
			var r := InteriorBuilder.build(b, data, door)
			_mutex.lock()
			_int_done.append([key, r])
			_mutex.unlock())
		_int_tasks[id] = key


func update_interiors_now() -> void:
	_int_timer = 0.3
	_update_interiors()
	furniture.update(_interiors, target.global_position)


func interiors_pending() -> int:
	return _int_tasks.size() + _int_done.size() + furniture.pending()


## What can be searched within reach of a point in the scene, see FurnitureStreamer.
func containers_near(at: Vector3, within: float) -> Array:
	return furniture.containers_near(_interiors, at, within)


func _collect_interiors() -> void:
	for id in _int_tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_int_tasks.erase(id)
	_mutex.lock()
	var batch := _int_done
	_int_done = []
	_mutex.unlock()
	for e in batch:
		var key: String = e[0]
		var r: Dictionary = e[1]
		if not _interiors.has(key):
			continue
		var it: Dictionary = _interiors[key]
		if not _loaded.has(it.k):
			_interiors.erase(key)
			continue
		var node := Node3D.new()
		node.name = "Interior_%d" % it.bi
		if not r.is_empty():
			var mi := MeshInstance3D.new()
			mi.mesh = r.mesh
			mi.material_override = assets.interior_material
			node.add_child(mi)
			if r.glass != null:
				var gi := MeshInstance3D.new()
				gi.mesh = r.glass
				gi.material_override = assets.glass_material
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(gi)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = r.shape
			body.add_child(cs)
			node.add_child(body)
		_loaded[it.k].node.add_child(node)
		it.node = node
		it.floors = r.get("floors", 0)
		it.stair = r.get("stair", {})
		it.homes = r.get("homes", [])
	if not batch.is_empty():
		_open_windows()


## Tell the building shader which buildings have an inside, so their windows are see-through.
func _open_windows() -> void:
	var ids := PackedVector2Array()
	for key in _interiors:
		var it: Dictionary = _interiors[key]
		if it.node != null and is_instance_valid(it.node) and int(it.get("floors", 0)) > 0 and ids.size() < 16:
			ids.append(Vector2(Facade.building_id(it.k.x, it.k.y, it.bi), it.floors))
	assets.set_open_buildings(ids)


## Doors of buildings with an interior swing open when the player walks up to them.
func _animate_doors(delta: float) -> void:
	if _interiors.is_empty():
		return
	var w := to_world(target.global_position)
	var y := target.global_position.y
	for key in _interiors:
		var it: Dictionary = _interiors[key]
		if it.node == null or not _loaded.has(it.k):
			continue
		var e: Dictionary = _loaded[it.k]
		var mm: MultiMesh = e.door_mm
		if mm == null:
			continue
		var p := _local(it.k, w)
		for d: Dictionary in InteriorBuilder.all_doors(e.doors[it.bi]):
			if not d.has("mm"):
				continue
			var want := 1.0 if p.distance_to(d.c) < DOOR_OPEN_DIST and absf(y - float(d.floor) - 0.9) < 2.0 else 0.0
			var cur: float = d.open
			if is_equal_approx(cur, want):
				continue
			d.open = move_toward(cur, want, delta * 2.5)
			mm.set_instance_transform(d.mm, InteriorBuilder.door_xform(d, d.open))


## Built interiors near the player, nearest first: [{"k", "bi", "door", "floors", "stair", "dist"}].
func interiors_near(w: Vector2) -> Array:
	var out := []
	for key in _interiors:
		var it: Dictionary = _interiors[key]
		if it.node == null or not _loaded.has(it.k):
			continue
		var d: Dictionary = _loaded[it.k].doors[it.bi]
		out.append({"k": it.k, "bi": it.bi, "door": d, "floors": it.get("floors", 0),
			"stair": it.get("stair", {}), "dist": _local(it.k, w).distance_to(d.c),
			"cls": _loaded[it.k].data.vec.buildings[it.bi].c, "kind": d.get("kind", ""),
			"name": d.get("name", ""), "units": d.get("units", [])})
	out.sort_custom(func(a, b): return a.dist < b.dist)
	return out


func door_of(k: Vector2i, bi: int) -> Dictionary:
	return _loaded[k].doors[bi]


## Nearest building of a kind among all loaded tiles (interior not built yet): {k, bi, dist} or {}.
func find_kind(w: Vector2, kind: String) -> Dictionary:
	var best := {}
	for k: Vector2i in _loaded:
		var doors: Array = _loaded[k].get("doors", [])
		for bi in doors.size():
			var d: Dictionary = doors[bi]
			if d.is_empty() or String(d.get("kind", "")) != kind:
				continue
			var dist := _local(k, w).distance_to(d.c)
			if best.is_empty() or dist < float(best.dist):
				best = {"k": k, "bi": bi, "dist": dist}
	return best


func _close_door(k: Vector2i, bi: int) -> void:
	if not _loaded.has(k):
		return
	var mm: MultiMesh = _loaded[k].door_mm
	if mm == null:
		return
	for d: Dictionary in InteriorBuilder.all_doors(_loaded[k].doors[bi]):
		if d.has("mm") and d.open != 0.0:
			d.open = 0.0
			mm.set_instance_transform(d.mm, InteriorBuilder.door_xform(d, 0.0))


func _exit_tree() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	for id in _int_tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	furniture.finish()
