class_name WorldStreamer
extends Node3D
## Streams 1 km tiles around a target and keeps a floating origin so positions stay
## small even though Michigan is ~900 km across.
##
## World coordinates are EPSG:3078 meters (x east, y north). A world point (x, y, z)
## sits at Vector3(x - origin.x, z, -(y - origin.y)) in the scene.

signal origin_shifted(offset: Vector3)

var laid: Laid                    ## what somebody put down: furniture among it can be searched like any other

const TILE := 1000.0
const TREE_VIEW := 900.0     ## trees are hidden beyond this distance (meters)
const SIGN_VIEW := 600.0     ## stop signs and traffic lights
const CURB_VIEW := 420.0     ## curbs and the grass behind them
const WALK_VIEW := 800.0     ## sidewalks
const PLATE_VIEW := 320.0    ## street names (both to the middle of a 250 m piece of a tile)

const OWN := 3200.0          ## farther away the land is DistantLand's
const SMALL_END := 1200.0    ## what is seen from farther away than this isn't a small thing

@export var near := 1000.0       ## meters: tiles that begin closer than this have full detail and collision
@export var see := 3200.0        ## meters: how far there is land; up to OWN with coarse terrain and buildings
@export var max_jobs := 3        ## concurrent background builds
@export var recenter_distance := 1500.0

var catalog: MapCatalog
var origin := Vector2.ZERO        ## world meters at the scene origin (always a tile corner)
var target: Node3D
var assets: WorldAssets

var _loaded := {}                 ## Vector2i -> {"node": Node3D, "lod": int, "data": Dictionary}
var _pending := {}                ## Vector2i -> lod being built
var _arriving: Array[Dictionary] = []   ## tiles whose parts come into the world
var _leaving: Array[Node3D] = []     ## old ones that are taken apart ...
var _forgotten := []                 ## ... and what was known about them
var _sweeps: Array[int] = []
var _done: Array = []
var _mutex := Mutex.new()
var _tasks := {}                  ## task id -> Vector2i

## Interiors of the buildings near the player (see InteriorBuilder).
static var _bold: FontVariation

const INTERIOR_RADIUS := 40.0     ## build insides of buildings this close (meters)
const INTERIOR_KEEP := 60.0       ## and drop them past this
const MAX_INTERIORS := 12
const CELLAR_VIEW := 9.0          ## basements are drawn this close to the building
var _interiors := {}              ## "i_j_b" -> {"k", "bi", "node" (null while building)}
var _int_tasks := {}              ## task id -> key
var _int_done: Array = []
var _int_ready: Array = []        ## finished, waiting for their frame to come into the world
var _int_timer := 0.0
var passages := Passages.new()
var furniture := FurnitureStreamer.new(self)
var openings := Openings.new(self)     ## doors and windows
var digs := Digs.new(self)             ## holes in the ground
var breach := Breach.new(self)         ## ... and in the walls of what is built in it
var under: Underground                 ## sewers and bunkers
var farms := FarmStreamer.new(self)    ## the insides of barns
var trees := NearTrees.new()           ## the trees around the camera
var distant := DistantLand.new()       ## the land beyond OWN
var tree_view := TREE_VIEW
var _seen_into: Array = []             ## the buildings whose walls have holes now, see _let_see_in()
var _walls_changed := true             ## there are new ones
var small := 1.0                       ## how far small things are seen: times what they are made for
var _slack := 1000.0                   ## tiles stay until they are this much too far away
var _speed := 0.0                      ## of the target, m/s
var _was := Vector2.INF
var _to_attach: Array = []             ## finished tiles that are not nodes yet, see _attach_next()
var _attaching := false
var _plan_in := 0.0                    ## seconds until _schedule() looks again; at once when a tile is finished


func setup(map_catalog: MapCatalog) -> void:
	catalog = map_catalog
	assets = WorldAssets.new()
	passages.world = self
	assets.set_window_states(openings.texture())
	under = Underground.new(self)
	trees.name = "NearTrees"
	trees.setup(self)
	add_child(trees)
	distant.name = "DistantLand"
	distant.setup(self)
	add_child(distant)
	assets.compile_ahead()


## How far a world point is from a tile, in meters; 0 inside.
static func away(k: Vector2i, w: Vector2) -> float:
	return _outside(k, w).length()


static func _outside(k: Vector2i, w: Vector2) -> Vector2:
	return Vector2(maxf(maxf(k.x * TILE - w.x, w.x - (k.x + 1) * TILE), 0.0), maxf(maxf(k.y * TILE - w.y, w.y - (k.y + 1) * TILE), 0.0))


## Up to here the tiles are this node's, beyond it DistantLand's.
func own_reach() -> float:
	return minf(see, OWN)


## What the player chose (PerformanceSettings), all in meters.
func set_reach(see_: float, near_: float, tree_view_: float, small_view: float) -> void:
	see = see_
	near = near_
	_slack = clampf(see * 0.35, 200.0, 1000.0)
	if tree_view_ != tree_view:
		tree_view = tree_view_
		for k: Vector2i in _loaded:
			_set_tree_view(_loaded[k].node)
	if small_view / SIGN_VIEW != small:
		small = small_view / SIGN_VIEW
		for k: Vector2i in _loaded:
			_set_small(_loaded[k].small)
	distant.hurry()


func _set_tree_view(tile: Node3D) -> void:
	for mmi: Node in tile.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.is_in_group("tree_pictures"):
			(mmi as MultiMeshInstance3D).visibility_range_end = maxf(tree_view, mmi.visibility_range_begin + 1.0)


## What a new tile shows only from nearby: [[what, seen from, seen up to], ...]
static func _small_things(tile: Node3D) -> Array:
	var out := []
	for g: GeometryInstance3D in tile.find_children("*", "GeometryInstance3D", true, false):
		var from := g.visibility_range_begin
		var to := g.visibility_range_end
		if not g.is_in_group("tree_pictures") and (from > 0.0 and from <= SMALL_END or to > 0.0 and to <= SMALL_END):
			out.append([g, from, to])
	return out


func _set_small(things: Array) -> void:
	for s: Array in things:
		if is_instance_valid(s[0]):
			(s[0] as GeometryInstance3D).visibility_range_begin = s[1] * (small if s[1] <= SMALL_END else 1.0)
			(s[0] as GeometryInstance3D).visibility_range_end = s[2] * (small if s[2] <= SMALL_END else 1.0)


## Full detail, coarse, or nothing (-1) for a tile. Whoever is fast needs solid ground farther ahead.
func _lod_for(k: Vector2i, w: Vector2) -> int:
	var out := _outside(k, w)
	var reach := minf(maxf(near, minf(_speed * 12.0, 1000.0)), own_reach())
	if out != Vector2.ZERO and out.length() >= own_reach() and maxf(out.x, out.y) >= reach:
		return -1
	if out == Vector2.ZERO or maxf(out.x, out.y) < reach:
		return MapTileBuilder.LOD_NEAR
	# Once it is there in full it stays a little longer, or it would come and go with every step.
	if _loaded.has(k) and _loaded[k].lod == MapTileBuilder.LOD_NEAR and maxf(out.x, out.y) < reach + 100.0:
		return MapTileBuilder.LOD_NEAR
	return MapTileBuilder.LOD_FAR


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
static func _source(cat: MapCatalog, k: Vector2i, lod := MapTileBuilder.LOD_NEAR) -> Dictionary:
	match cat.status(k):
		MapCatalog.TILE:
			# From afar the ground is drawn too coarsely for steep beds: they would cut into the shore.
			var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, lod == MapTileBuilder.LOD_NEAR)
			if lod == MapTileBuilder.LOD_NEAR and not t.is_empty():
				t["around"] = cat.around(k)
			return t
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


## The gates in fences near a point of the scene (see FenceKit.build).
func gates_near(p: Vector3, reach: float) -> Array:
	var out := []
	var c := tile_of(to_world(p))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not _loaded.has(k) or _loaded[k].gates.is_empty():
				continue
			var at := to_tile(k, p)
			var here := Vector2(at.x, at.z)
			var lo := Vector2i(((here - Vector2(reach, reach)) / 32.0).floor())
			var up := Vector2i(((here + Vector2(reach, reach)) / 32.0).floor())
			for y in range(lo.y, up.y + 1):
				for x in range(lo.x, up.x + 1):
					for g: Dictionary in _loaded[k].gates.get(Vector2i(x, y), []):
						if here.distance_to(g.a) < reach:
							out.append(g)
	return out


## The ladders to roofs and tree houses within reach of a scene point: [{"id", "l": as in RoofAccess, "node": what its places are relative to}, ...]
func ladders_near(p: Vector3, reach: float) -> Array:
	var out := []
	var c := tile_of(to_world(p))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not _loaded.has(k):
				continue
			var at := to_tile(k, p)
			var here := Vector2(at.x, at.z)
			out.append_array(TreeHouses.ladders_near(_loaded[k].tree_houses, here, reach, _loaded[k].node))
			out.append_array(farms.ladders_near(k, here, reach))
			out.append_array(Lighthouses.ladders_near(_loaded[k].lighthouses, k, here, reach, _loaded[k].node))
			if _loaded[k].ladders.is_empty():
				continue
			var lo := Vector2i(((here - Vector2(reach, reach)) / 32.0).floor())
			var up := Vector2i(((here + Vector2(reach, reach)) / 32.0).floor())
			for y in range(lo.y, up.y + 1):
				for x in range(lo.x, up.x + 1):
					for l: Dictionary in _loaded[k].ladders.get(Vector2i(x, y), []):
						if here.distance_to(l.body) < reach:
							out.append({"id": "%d_%d_%d" % [k.x, k.y, l.bi], "l": l, "node": _loaded[k].node})
	for key: String in _interiors:
		var it: Dictionary = _interiors[key]
		if it.get("ladder", {}).is_empty() or not is_instance_valid(it.node) or not _loaded.has(it.k):
			continue
		var at := to_tile(it.k, p)
		if Vector2(at.x, at.z).distance_to(it.ladder.body) < reach:
			out.append({"id": key, "l": it.ladder, "node": it.node, "lid": it.get("lid")})
	out.append_array(under.ladders_near(p, reach))
	return out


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
	if not _loaded[k].cave.is_empty():
		var rock := Caves.floor_under(_loaded[k].cave, p, minf(from_z, 1e5))
		if rock > -INF:
			return [rock, Vector3.UP, false]
	var dug := digs.surface(k, p.x, p.y, from_z)
	return dug if not dug.is_empty() else RideSurface.sample(_loaded[k].data, _loaded[k].ride, p.x, p.y, from_z)


## How much daylight there is at a point of the scene, 0 to 1: less in tunnels, and what the lamps give in basements.
func daylight_at(p: Vector3) -> float:
	if under.holds(p):
		return under.light_at(p)
	if not digs.is_open(p):
		return 1.0
	for key: String in _interiors:
		var it: Dictionary = _interiors[key]
		if it.has("cellar") and _loaded.has(it.k):
			var at := to_tile(it.k, p)
			if at.y < float(it.cellar.floor) - 0.6 and _rect_dist(_loaded[it.k].doors[it.bi].bb, Vector2(at.x, at.z)) <= 0.0:
				return Cellar.light_at(it.cellar.light, at)
	return digs.sky_over(p)


## Water at a world point: [level, current east, current south (m/s), kind], or [] on dry land. See RideSurface.water_at.
func water_at(world_xy: Vector2) -> PackedFloat32Array:
	var k := tile_of(world_xy)
	if not _loaded.has(k) or _loaded[k].ride.is_empty():
		return PackedFloat32Array()
	var p := _local(k, world_xy)
	return RideSurface.water_at(_loaded[k].ride, p.x, p.y)


## Build the tiles around a point now, on all processor cores, and wait for them (at the start and for screenshots).
func load_now(world_xy: Vector2, radius: int) -> void:
	var c := tile_of(world_xy)
	var wanted := []
	for dj in range(-radius, radius + 1):
		for di in range(-radius, radius + 1):
			var out := _outside(c + Vector2i(di, dj), world_xy)
			wanted.append([c + Vector2i(di, dj), MapTileBuilder.LOD_NEAR if maxf(out.x, out.y) < maxf(near, 1.0) else MapTileBuilder.LOD_FAR])
	var built := {}
	var cat := catalog
	var shared := assets.shared
	var id := WorkerThreadPool.add_group_task(func(n: int):
		var src := _source(cat, wanted[n][0], wanted[n][1])
		var res := MapTileBuilder.build(src, wanted[n][1], shared) if not src.is_empty() else {}
		_mutex.lock()
		built[n] = res
		_mutex.unlock(), wanted.size(), -1, true)
	while not WorkerThreadPool.is_group_task_completed(id):
		RenderingServer.force_sync()         # what they hand to the renderer
		OS.delay_msec(4)
	WorkerThreadPool.wait_for_group_task_completion(id)
	for n in wanted.size():
		if not built[n].is_empty():
			_attach(built[n])
	_bring_in(1 << 40)


func _process(_delta: float) -> void:
	if target == null:
		return
	_maybe_recenter()
	var w := to_world(target.global_position)
	var fast := w.distance_to(_was) / maxf(_delta, 0.001) if _was != Vector2.INF else 0.0
	_was = w
	if fast < 200.0:                     # otherwise somebody was put elsewhere
		_speed = lerpf(_speed, fast, minf(_delta * (2.0 if fast > _speed else 0.05), 1.0))
	_collect_finished()
	_attach_next()
	var t0 := Time.get_ticks_usec()
	_bring_in(BRING if has_surface(w) else HURRY)
	PerformanceReadout.step("parts of map tiles put in", t0)
	t0 = Time.get_ticks_usec()
	_clear_away()
	PerformanceReadout.step("old map tiles taken apart", t0)
	# (Which tiles are needed changes with every hundred meters, not with every frame.)
	_plan_in -= _delta
	if _plan_in <= 0.0 or fast >= 200.0:
		_plan_in = 0.25
		var t1 := Time.get_ticks_usec()
		_schedule()
		PerformanceReadout.step("which tiles are needed", t1)
	distant.update(_delta)
	_int_timer -= _delta
	if _int_timer <= 0.0:
		_int_timer = 0.3
		var t2 := Time.get_ticks_usec()
		_update_interiors()
		PerformanceReadout.step("which rooms are needed", t2)
		var t3 := Time.get_ticks_usec()
		_furnish()
		PerformanceReadout.step("which furniture is needed", t3)
		farms.update(target.global_position)
	var t4 := Time.get_ticks_usec()
	_collect_interiors()
	PerformanceReadout.step("rooms put in", t4)
	farms.collect()
	farms.turn(_delta)
	var t5 := Time.get_ticks_usec()
	furniture.collect(_interiors, under.rooms)
	PerformanceReadout.step("furniture put in", t5)
	digs.update()
	breach.update()
	var t6 := Time.get_ticks_usec()
	under.update(_delta)
	PerformanceReadout.step("underground", t6)
	openings.animate(_delta)
	if openings.is_dirty():
		var t7 := Time.get_ticks_usec()
		_open_windows()
		PerformanceReadout.step("windows opened", t7)


func _maybe_recenter() -> void:
	var p := target.global_position
	if absf(p.x) < recenter_distance and absf(p.z) < recenter_distance:
		return
	var shift := Vector3(roundf(p.x / TILE) * TILE, 0, roundf(p.z / TILE) * TILE)
	origin += Vector2(shift.x, -shift.z)
	for k in _loaded:
		_loaded[k].node.position -= shift
	for a: Dictionary in _arriving:
		a.node.position -= shift
	for n in _leaving:
		n.position -= shift
	# Move the player with the world, so they stay at the same real-world spot.
	target.global_position -= shift
	origin_shifted.emit(shift)


func _schedule() -> void:
	var w0 := to_world(target.global_position)
	var c := tile_of(w0)
	var n := ceili(own_reach() / TILE)
	# Wanted tiles, nearest first.
	var wanted := []
	var need_regions: Array = []
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var k := c + Vector2i(di, dj)
			var lod := _lod_for(k, w0)
			if lod < 0:
				continue
			var st := catalog.status(k)
			if st == MapCatalog.NEED_PACK:
				var r := MapCatalog.region_of(k)
				if not r in need_regions:
					need_regions.append(r)
				continue
			if st == MapCatalog.NONE:
				continue
			var ring := maxi(absi(di), absi(dj))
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
			var src := _source(cat, k, lod)
			var res := {"i": k.x, "j": k.y, "lod": lod, "empty": true}
			if not src.is_empty():
				res = MapTileBuilder.build(src, lod, shared)
				res["door_cells"] = _door_cells(res.get("doors", []))
			_mutex.lock()
			_done.append(res)
			_mutex.unlock())
		_tasks[id] = k
	# Unload tiles that drifted out of range.
	for k: Vector2i in _loaded.keys():
		if away(k, w0) > own_reach() + _slack:
			_leave(k)
			distant.give_way(k, false)


func _collect_finished() -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	if not batch.is_empty():
		_plan_in = 0.0                   # a place for the next one
	for res in batch:
		if res.get("empty", false):
			_pending.erase(Vector2i(res.i, res.j))
			continue
		_to_attach.append(res)


## Its parts come into the world one after the other, see _bring_in().
const ATTACH := 4000                 ## microseconds of a frame for making a finished tile's nodes

## The next finished tile, if none is being made into nodes: one at a time, or their frames add up after all.
func _attach_next() -> void:
	if _attaching or _to_attach.is_empty():
		return
	_attaching = true
	var res: Dictionary = _to_attach.pop_front()
	# (At once while there is no ground under the player: then it can't be soon enough.)
	await _attach(res, target != null and has_surface(to_world(target.global_position)))
	_attaching = false


## `spread`: a town's tile took 15 to 25 ms at once, so it takes a breath until the next frame after every few milliseconds.
func _attach(res: Dictionary, spread := false) -> void:
	var k := Vector2i(res.i, res.j)
	if res.get("empty", false):
		return
	var until := Time.get_ticks_usec() + ATTACH
	var node := Node3D.new()
	node.name = "Tile_%d_%d" % [k.x, k.y]
	node.position = to_scene(Vector2(k.x * TILE, (k.y + 1) * TILE), 0.0)
	var ground_mat: ShaderMaterial = assets.terrain_material_for(res.ground, res.data.rows, res.lod == MapTileBuilder.LOD_NEAR)
	var land := _add_mesh(node, res.terrain, ground_mat, "Terrain")
	if not res.data.get("steep", true):          # (no slope there is steeper than the sun: it would be drawn for nothing)
		land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wm := _add_mesh(node, res.get("water"),
		assets.water_material if res.lod == MapTileBuilder.LOD_NEAR else assets.water_far_material, "Water")
	if wm:
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Roads lie flat on the ground: a shadow under them would make them look like they float.
	for m: ArrayMesh in res.get("roads", []):
		var roads := _add_mesh(node, m, assets.road_material, "Roads")
		roads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: Array in [["curbs", assets.road_material, CURB_VIEW], ["walks", assets.road_material, WALK_VIEW], ["aprons", assets.yard_material, 0.0],
			["verges", ground_mat, CURB_VIEW]]:
		for m: ArrayMesh in res.get("edges", {}).get(part[0], []):
			var flat := _add_mesh(node, m, part[1], part[0])
			if flat != null:
				flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				flat.visibility_range_end = part[2]
	for m: ArrayMesh in res.get("lots", []):
		var paint := _add_mesh(node, m, assets.road_material, "LotPaint")
		paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paint.visibility_range_end = ParkingLots.VIEW + 180.0        # (to the middle of a 250 m piece of a tile)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	_add_mesh(node, res.get("bridges"), assets.road_material, "Bridges")
	BoardwalkKit.show(node, res.get("walks", {}))
	var outer: Array[MeshInstance3D] = []
	for m: ArrayMesh in res.get("buildings", []):
		var b := _add_mesh(node, m, assets.building_far_material, "Buildings")       # see _let_see_in()
		if res.lod == MapTileBuilder.LOD_FAR:
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outer.append(b)
	for mm: MultiMesh in res.get("woods", {}).get("far", []):
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trees"
		mmi.multimesh = mm
		mmi.visibility_range_end = tree_view
		mmi.add_to_group("trees")
		mmi.add_to_group("tree_pictures")
		node.add_child(mmi)
	if res.get("bales") != null:
		var bales := MultiMeshInstance3D.new()
		bales.name = "Bales"
		bales.multimesh = res.bales
		bales.visibility_range_end = 800.0
		node.add_child(bales)
	var tops := _add_mesh(node, res.get("field_tops"), assets.field_material, "FieldTops")
	if tops != null:
		tops.visibility_range_end = FieldTops.VIEW
		tops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	for mm: MultiMesh in res.get("door_mm", []):
		var dmi := MultiMeshInstance3D.new()
		dmi.name = "Doors"
		dmi.multimesh = mm
		dmi.visibility_range_end = InteriorBuilder.DOOR_VIEW + float(mm.get_meta("reach")) + 2.0     # (it counts from the middle of them all)
		node.add_child(dmi, true)
	for sign: Dictionary in res.get("signs", []):
		_add_sign(node, sign)
	var fences: Dictionary = res.get("fences", {})
	for part: Array in fences.get("panels", []):
		var fmi := MultiMeshInstance3D.new()
		fmi.name = "Fences"
		fmi.multimesh = part[1]
		fmi.visibility_range_end = FenceKit.VIEW[part[0]] + 140.0
		if part[0] == FenceKit.WIRE:
			fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(fmi)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	TrimKit.show(node, res.get("trim", {}))
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	FrontYards.show(node, res.get("front", {}), assets.yard_material, assets.road_material)
	for part: MultiMesh in res.get("ladders", {}).get("parts", []):
		RoofKit.show_part(node, part)
	for h: Dictionary in res.get("tree_houses", []):
		TreeHouses.show(node, h)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	Campgrounds.show(node, res.get("camps", {}), assets.road_material, assets.sign_material)
	AirfieldExterior.show(node, res.get("airfield", {}), assets.road_material, assets.sign_material)
	Lighthouses.show(node, res.get("lighthouses", []))
	Piers.show(node, res.get("piers", {}))
	Wilds.show(node, res.get("wilds", {}))
	CaveKit.show(node, res.get("cave", {}))
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	var street: Dictionary = res.get("street", {})
	for m: ArrayMesh in street.get("signs", []):
		_add_mesh(node, m, assets.sign_material, "StreetSigns").visibility_range_end = SIGN_VIEW
	for m: ArrayMesh in street.get("plates", []):
		var names := _add_mesh(node, m, assets.sign_material, "StreetNames")
		names.visibility_range_end = PLATE_VIEW
		names.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m: ArrayMesh in res.get("numbers", []):
		var plates := _add_mesh(node, m, assets.sign_material, "HouseNumbers")
		plates.visibility_range_end = AddressPlates.VIEW
		plates.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	for chain: String in MapTileBuilder.FITTINGS:
		var parts: Dictionary = res.get(chain, {})
		var seen: Array = MapTileBuilder.FITTINGS[chain]
		for part: Array in [["near", seen[0]], ["fine", seen[1]], ["tall", 2500.0]]:
			var m := _add_mesh(node, parts.get(part[0]), WorldAssets.mcfatface_material(), "%s_%s" % [chain, part[0]])
			if m != null:
				m.visibility_range_end = part[1]
				if part[0] == "fine":
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for part: Array in parts.get("parts", []):               # small things that lie far apart: each seen from its own distance
			var m := _add_mesh(node, part[0], WorldAssets.mcfatface_material(), chain + "_part")
			if m != null:
				m.visibility_range_end = part[1]
				if part.size() < 3 or not part[2]:
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for l: Dictionary in parts.get("labels", []):
			node.add_child(_letters(l))
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	var gas := _add_mesh(node, res.get("gas", {}).get("mesh"), GasStations.material(), "GasStations")
	if gas != null:
		gas.visibility_range_end = 900.0
	Farmyards.show(node, res.get("farms", {}))
	var names := _add_mesh(node, res.get("mall", {}).get("logos"), WorldAssets.mall_sign_material(), "MallNames")
	if names != null:
		names.visibility_range_end = 1800.0
		names.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if res.has("capitol"):
		_add_capitol(node, k, res.capitol)
	StadiumExterior.show_parts(node, res.get("stadium", {}), false)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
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
		if res.get("walks", {}).get("shape") != null:
			var boards := CollisionShape3D.new()
			boards.shape = res.walks.shape
			body.add_child(boards)
		for chain: String in MapTileBuilder.FITTINGS.keys() + ["capitol", "gas", "stadium"]:
			var parts: Dictionary = res.get(chain, {})
			if parts.has("shape"):
				var walls := CollisionShape3D.new()
				walls.shape = parts.shape
				body.add_child(walls)
		if res.get("ground_rest") != null:
			var round_ := CollisionShape3D.new()
			round_.shape = res.ground_rest
			body.add_child(round_)
		for part: String in ["solid", "boards", "open"]:
			if fences.get(part) != null:
				var fence := StaticBody3D.new()
				fence.name = "Fences_" + part
				fence.collision_layer = FenceKit.OPEN_LAYER if part == "open" else FenceKit.SOLID_LAYER
				fence.collision_mask = 0
				fence.add_to_group("fences")
				if part == "boards":
					fence.add_to_group("boards")
				var faces := CollisionShape3D.new()
				faces.shape = fences[part]
				fence.add_child(faces)
				node.add_child(fence)
		if street.has("shape"):
			var poles := CollisionShape3D.new()
			poles.shape = street.shape
			body.add_child(poles)
		node.add_child(body)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	for g: Dictionary in fences.get("gates", []):
		g["node"] = node
	var things := _small_things(node)
	if small != 1.0:
		_set_small(things)
	if tree_view != TREE_VIEW:
		_set_tree_view(node)
	if spread and Time.get_ticks_usec() > until:
		PerformanceReadout.step("a map tile made", until - ATTACH)
		await get_tree().process_frame
		until = Time.get_ticks_usec() + ATTACH
	# Nothing of it is seen or stood on before all of it is there. Until then the coarse one stays.
	var parts := []                      # [parent, child], ...
	for c in node.get_children():
		node.remove_child(c)
		parts.append([node, c])
		if c is StaticBody3D:
			for g in c.get_children():
				c.remove_child(g)
				var cut: Array = g.shape.get_meta("cut", []) if g is CollisionShape3D and g.shape != null else []
				for piece: Shape3D in cut:
					var one := CollisionShape3D.new()
					one.shape = piece
					parts.append([c, one])
				if cut.is_empty():
					parts.append([c, g])
				else:
					g.free()
	if not is_inside_tree():             # (the game ended meanwhile)
		node.free()
		return
	PerformanceReadout.step("a map tile made", until - ATTACH)
	node.visible = false
	add_child(node)
	_arriving.append({"k": k, "node": node, "parts": parts, "at": 0, "tile": {"node": node, "walls": outer, "small": things, "lod": res.lod, "data": res.data, "doors": res.get("doors", []), "door_cells": res.door_cells if res.has("door_cells") else _door_cells(res.get("doors", [])),
		"ride": res.get("ride", {}), "gates": fences.get("gate_cells", {}), "occ": res.get("occ", {}),
		"trunks": res.get("trunks", {}), "woods": res.get("woods", {}), "ladders": res.get("ladders", {}).get("cells", {}), "sewers": res.get("sewers", {}), "bunkers": res.get("bunkers", []),
		"boats": res.get("boats", []), "trailers": res.get("trailers", []), "parking": res.get("parking", []), "cars": res.get("cars", []), "pumps": res.get("gas", {}).get("pumps", []), "tree_houses": res.get("tree_houses", []), "camps": res.get("camps", {}), "airfield": res.get("airfield", {}).get("set", {}), "people": res.get("people", {}), "lighthouses": res.get("lighthouses", []), "cave": res.get("cave", {}).get("spec", {})}})


const BRING := 3000                  ## microseconds of a frame for the parts of new tiles, ...
const HURRY := 40000                 ## ... when there is no ground under the player yet, ...
const CLEAR := 1500                  ## ... and for taking old ones apart

## The parts of finished tiles, a few in each frame: all at once took 150 ms with a town. budget: microseconds.
func _bring_in(budget: int) -> void:
	var until := Time.get_ticks_usec() + budget
	while not _arriving.is_empty():
		var a: Dictionary = _arriving[0]
		var parts: Array = a.parts
		while a.at < parts.size():
			(parts[a.at][0] as Node).add_child(parts[a.at][1])
			a.at += 1
			if Time.get_ticks_usec() > until:
				return
		_arriving.pop_front()
		_arrived(a)
		if Time.get_ticks_usec() > until:
			return


func _arrived(a: Dictionary) -> void:
	var k: Vector2i = a.k
	_pending.erase(k)
	_leave(k)
	(a.node as Node3D).visible = true
	distant.give_way(k, true)
	_walls_changed = true
	_loaded[k] = a.tile
	digs.attach(k)
	under.attach(k)


## A tile goes. Its data are thousands of small lists: letting go of them takes 50 ms, so somebody in the background does.
func _leave(k: Vector2i) -> void:
	if not _loaded.has(k):
		return
	var node: Node3D = _loaded[k].node
	node.visible = false
	_leaving.append(node)
	_forgotten.append(_loaded[k])
	_loaded.erase(k)


func _clear_away() -> void:
	var until := Time.get_ticks_usec() + CLEAR
	while not _leaving.is_empty() and Time.get_ticks_usec() < until:
		var node := _leaving[0]
		if not is_instance_valid(node):
			_leaving.pop_front()
		elif node.get_child_count() > 0:
			node.get_child(0).free()
		else:
			_leaving.pop_front()
			node.free()
	for id: int in _sweeps.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_sweeps.erase(id)
	if not _forgotten.is_empty():
		var bag := [_forgotten]              # (nothing here may hold on to them, or they would go here after all)
		_forgotten = []
		_sweeps.append(WorkerThreadPool.add_task(func(): bag.clear()))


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
	label.font_size = 40
	label.pixel_size = 0.00635          # 48 pixels per foot, like all textures (tools/texel.py)
	label.outline_size = 9
	label.modulate = Color(1.0, 0.97, 0.88)
	label.outline_modulate = Color(0.05, 0.05, 0.06)
	label.double_sided = false
	label.visibility_range_end = 120.0
	label.basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
	label.position = Vector3(c.x, float(d.floor) + InteriorBuilder.DOOR_H + 0.42, c.y) + out * 0.06
	parent.add_child(label)


## Letters on a hospital or another big place, see HospitalExterior.labels.
static func _letters(l: Dictionary) -> Label3D:
	const SIZE := 64
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.7
	var label := Label3D.new()
	label.text = l.text
	label.font = _bold
	label.font_size = SIZE
	label.outline_size = 0
	label.pixel_size = float(l.h) / (SIZE * 0.72)
	if float(l.w) > 0.0:
		label.pixel_size = minf(label.pixel_size, float(l.w) / _bold.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x)
	label.modulate = l.col
	label.double_sided = false
	label.shaded = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.visibility_range_end = l.far
	label.transform = l.at
	return label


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


## How fast the player goes, in m/s, evened out.
func target_speed() -> float:
	return _speed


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
const DOOR_CELL := 64.0              ## meters

## Which buildings reach into each square of a tile: Vector2i -> [index, ...]. (Looking through all the houses of a town took 5 ms.)
static func _door_cells(doors: Array) -> Dictionary:
	var out := {}
	for bi in doors.size():
		if doors[bi].is_empty():
			continue
		var bb: Rect2 = doors[bi].bb
		var lo := Vector2i((bb.position / DOOR_CELL).floor())
		var up := Vector2i((bb.end / DOOR_CELL).floor())
		for y in range(lo.y, up.y + 1):
			for x in range(lo.x, up.x + 1):
				var c := Vector2i(x, y)
				out.get_or_add(c, []).append(bi)
	return out


## Those within reach of a place in the tile, each once, in their order.
static func _near_doors(cells: Dictionary, p: Vector2, reach: float) -> Array:
	var got := {}
	var lo := Vector2i(((p - Vector2(reach, reach)) / DOOR_CELL).floor())
	var up := Vector2i(((p + Vector2(reach, reach)) / DOOR_CELL).floor())
	for y in range(lo.y, up.y + 1):
		for x in range(lo.x, up.x + 1):
			for bi: int in cells.get(Vector2i(x, y), []):
				got[bi] = true
	var out := got.keys()
	out.sort()
	return out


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
			for bi: int in _near_doors(_loaded[k].door_cells, p, INTERIOR_KEEP):
				var d: Dictionary = doors[bi]
				var dist := _rect_dist(d.bb, p)
				if dist < INTERIOR_KEEP and d.has("links"):
					dist = Hospital.away(building_of(k, bi), p)          # (the boxes of its wings lie over each other)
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
		var made := typeof(it.node) == TYPE_OBJECT          # (what was freed is the same as null)
		if made and not is_instance_valid(it.node):
			gone = true  # its tile was rebuilt
		if gone and made:
			if is_instance_valid(it.node):
				it.node.queue_free()
			openings.undress(it.k, it.bi)
			digs.close_cellar(key)
			_interiors.erase(key)
	_open_windows()
	_show_cellars()
	passages.update(_interiors)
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
			if not r.is_empty():
				FenceKit.cut_fine(r.shape)
			_mutex.lock()
			_int_done.append([key, r])
			_mutex.unlock())
		_int_tasks[id] = key


func update_interiors_now() -> void:
	_int_timer = 0.3
	_update_interiors()
	_furnish()
	if target != null:
		farms.update(target.global_position)


func _furnish() -> void:
	furniture.update(_interiors, target.global_position)
	furniture.update(under.rooms, target.global_position)


func interiors_pending() -> int:
	return _int_tasks.size() + _int_done.size() + _int_ready.size() + furniture.pending() + digs.pending() + breach.pending() + under.pending() + farms.pending()


## What can be searched within reach of a point in the scene, see FurnitureStreamer.
func containers_near(at: Vector3, within: float) -> Array:
	return furniture.containers_near(_interiors, at, within) + furniture.containers_near(under.rooms, at, within) + furniture.containers_near(_outdoors_near(at), at, within) + furniture.containers_near(farms.near(), at, within) + (laid.containers_near(at, within) if laid != null else [])


## The small things within reach that can be picked up, and where a line meets furniture as it is drawn. See FurnitureStreamer.
func things_near(at: Vector3, within: float) -> Array:
	return furniture.things_near(_interiors, at, within) + furniture.things_near(under.rooms, at, within) + furniture.things_near(_outdoors_near(at), at, within) + furniture.things_near(farms.near(), at, within) + (laid.things_near(at, within) if laid != null else [])


func furniture_at(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	for all: Dictionary in [_interiors, under.rooms, _outdoors_near(from), farms.near()]:
		var hit := furniture.surface(all, from, to)
		if not hit.is_empty() and (best.is_empty() or from.distance_squared_to(hit.position) < from.distance_squared_to(best.position)):
			best = hit
	var moved := laid.surface(from, to) if laid != null else {}
	if not moved.is_empty() and (best.is_empty() or from.distance_squared_to(moved.position) < from.distance_squared_to(best.position)):
		return moved
	return best


## The pieces of furniture a point is in, also those somebody moved: [[Transform3D of the left back corner, size], ...]
func pieces_at(p: Vector3) -> Array:
	var out := []
	for all: Dictionary in [_interiors, under.rooms, farms.near()]:
		out.append_array(furniture.pieces_at(all, p))
	if laid != null:
		for e: Array in laid.pieces_near(p, 0.0):
			if AABB(Vector3.ZERO, e[0].it.made.s).has_point((e[1] as Transform3D).affine_inverse() * p):
				out.append([e[1], e[0].it.made.s])
	return out


## The tree houses and campsites of the tiles around a place, as FurnitureStreamer has buildings.
func _outdoors_near(p: Vector3) -> Dictionary:
	var out := {}
	var c := tile_of(to_world(p))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if _loaded.has(k):
				for h: Dictionary in _loaded[k].tree_houses:
					out[h.id] = {"k": k, "bb": Rect2(h.p, Vector2.ZERO).grow(h.reach), "node": _loaded[k].node, "containers": h.containers}
				if not _loaded[k].camps.is_empty():
					var here := to_tile(k, p)
					Campgrounds.near(out, _loaded[k].camps, k, _loaded[k].node, Vector2(here.x, here.z))
				if not _loaded[k].airfield.is_empty():
					var here := to_tile(k, p)
					Campgrounds.near(out, _loaded[k].airfield, k, _loaded[k].node, Vector2(here.x, here.z))
				if not _loaded[k].lighthouses.is_empty():
					var here := to_tile(k, p)
					Lighthouses.near(out, _loaded[k].lighthouses, k, _loaded[k].node, Vector2(here.x, here.z))
				under.caves.near(out, k, p)
	return out


const CAPITOL_VIEW := 480.0          ## from here on it is drawn without its moldings, capitals and window frames

## The State Capitol from outside: "far" from the next tiles on, or everything. Its windows open up once its inside is built.
func _add_capitol(node: Node3D, k: Vector2i, parts: Dictionary) -> void:
	for part: Array in [["far", 0, 0.0], ["near", 0, CAPITOL_VIEW], ["fine", 0, 170.0], ["glass", 2, CAPITOL_VIEW]]:
		var m := _add_mesh(node, parts.get(part[0]), WorldAssets.capitol_materials()[part[1]], "Capitol_" + part[0])
		if m == null:
			continue
		m.visibility_range_end = part[2]
		if part[0] == "far" and parts.has("near"):
			m.visibility_range_begin = CAPITOL_VIEW
		if part[0] != "near":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part[0] == "glass":
			m.set_instance_shader_parameter("seen", 0.0)
			for key: String in _interiors:
				if _interiors[key].k == k and _interiors[key].has("capitol"):
					m.set_instance_shader_parameter("seen", 1.0)


## Its inside: a mesh per wing and floor. They come and go with `node`.
func _add_capitol_inside(node: Node3D, it: Dictionary, r: Dictionary) -> void:
	it["capitol"] = true
	for part: Array in r.capitol:
		var m := _add_mesh(node, part[0], WorldAssets.capitol_materials()[1], "Rooms")
		if m != null:
			m.visibility_range_end = part[1]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass: GeometryInstance3D = _loaded[it.k].node.get_node_or_null("Capitol_glass")
	if glass != null:
		var see := func(x: float): glass.set_instance_shader_parameter("seen", x)
		glass.create_tween().tween_method(see, 0.0, 1.0, 1.5)
		node.tree_exiting.connect(func(): if is_instance_valid(glass): see.call(0.0))


func _collect_interiors() -> void:
	for id in _int_tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_int_tasks.erase(id)
	_mutex.lock()
	var batch := _int_done
	_int_done = []
	_mutex.unlock()
	_int_ready.append_array(batch)
	# One building after the other, and of each first what it is made of for the physics, in pieces: the physics engine sorts the
	# faces of a shape when it comes into the world, a millisecond for a thousand of them, and a large building has ten thousand.
	# Nothing of the inside is seen or walked on before all of that is there.
	var until := Time.get_ticks_usec() + ROOMS
	var worked := false
	var finished := false
	while not _int_ready.is_empty():
		var e: Array = _int_ready[0]
		var key: String = e[0]
		if e.size() < 3 and not _begin_interior(e):
			_int_ready.pop_front()
			continue
		var c: Dictionary = e[2]
		if not is_instance_valid(c.node) or not _loaded.has(_interiors[key].k):          # its tile went meanwhile
			if is_instance_valid(c.node):
				c.node.queue_free()
			digs.close_cellar(key)
			_interiors.erase(key)
			_int_ready.pop_front()
			continue
		while c.at < c.pieces.size() and (not worked or Time.get_ticks_usec() < until):
			(c.pieces[c.at][0] as Node).add_child(c.pieces[c.at][1])
			c.at += 1
			worked = true
		if c.at < c.pieces.size() or (worked and Time.get_ticks_usec() >= until):
			break
		_int_ready.pop_front()
		_finish_interior(key, e[1], c)
		finished = true
		worked = true
	if finished:
		_open_windows()
		passages.update(_interiors)


const ROOMS := 2000                  ## microseconds of a frame for the insides of buildings that come into the world

## The inside of a building begins to come into the world: an empty node with what is solid of it, which gets its pieces in the
## frames after this (see _collect_interiors()). False if nobody wants it any more.
func _begin_interior(e: Array) -> bool:
	var key: String = e[0]
	var r: Dictionary = e[1]
	if not _interiors.has(key):
		return false
	var it: Dictionary = _interiors[key]
	if not _loaded.has(it.k):
		digs.close_cellar(key)
		_interiors.erase(key)
		return false
	var node := Node3D.new()
	node.name = "Interior_%d" % it.bi
	var coming := {"node": node, "pieces": [], "at": 0}
	if not r.is_empty():
		coming["body"] = _solid(r.shape, coming.pieces)
		node.add_child(coming.body)
	if r.has("cellar") and r.cellar.shape != null:
		# Its basement stays in one piece. But the physics engine remembers a shape it has sorted once: a body that touches nothing
		# has it for a frame of its own, and the real one gets it for nothing.
		var once := StaticBody3D.new()
		once.collision_layer = 0
		once.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = r.cellar.shape
		coming.pieces.append([once, cs])
		coming["once"] = once
		node.add_child(once)
	_loaded[it.k].node.add_child(node)
	e.append(coming)
	return true


## A body for a shape, and into `pieces` what it is made of, to be put in one after the other: [body, CollisionShape3D], ...
static func _solid(shape: Shape3D, pieces: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cut: Array = shape.get_meta("cut", [shape]) if shape != null else []
	for piece: Shape3D in cut:
		var cs := CollisionShape3D.new()
		cs.shape = piece
		pieces.append([body, cs])
	return body


## And now that all of it is solid, what is seen of it and what one can do there.
func _finish_interior(key: String, r: Dictionary, coming: Dictionary) -> void:
	var it: Dictionary = _interiors[key]
	var node: Node3D = coming.node
	if not r.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = r.mesh
		mi.material_override = assets.interior_material
		node.add_child(mi)
		if r.has("capitol"):
			_add_capitol_inside(node, it, r)
		if r.glass != null:
			var gi := MeshInstance3D.new()
			gi.mesh = r.glass
			gi.material_override = assets.glass_material
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(gi)
			# The view inside comes up slowly, also when it was finished late.
			gi.set_instance_shader_parameter("seen", 0.0)
			gi.create_tween().tween_method(func(x: float): gi.set_instance_shader_parameter("seen", x), 0.0, 1.0, 1.5)
	it.node = node
	it.floors = r.get("floors", 0)
	it.stair = r.get("stair", {})
	it.homes = r.get("homes", [])
	it.ladder = r.get("ladder", {})
	if not it.ladder.is_empty():
		for part: MultiMesh in RoofKit.build([it.ladder]).parts:
			RoofKit.show_part(node, part)
		if it.ladder.hatch:
			it["lid"] = RoofKit.add_hatch(node, it.ladder)
	if r.has("over"):
		furniture.open_mart(it, r.over)
	for part: String in ["logos", "panes"]:       # (a mall's)
		if r.get(part) != null:
			_add_mesh(node, r[part], WorldAssets.mall_sign_material() if part == "logos" else WorldAssets.mall_pane_material(), part.capitalize()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if r.has("stadium"):
		StadiumExterior.show_parts(node, r.stadium, true)
	if r.has("cellar"):
		_open_cellar(key, it, r.cellar)
	if coming.has("once"):
		coming.once.queue_free()
	it.windows = r.get("windows", [])
	if r.has("fate"):
		it.fate = r.fate
	openings.dress(key, it)


## Put in the basement of a building whose inside was just built, and take the ground out of it.
func _open_cellar(key: String, it: Dictionary, c: Dictionary) -> void:
	it["cellar"] = c
	var materials := assets.cellar_materials(c.light)
	it["dark"] = materials[1]            # for the furniture
	if c.has("all"):
		it["lights"] = materials
	var below := Node3D.new()
	below.name = "Cellar"
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh
	mi.material_override = materials[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	below.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = c.shape                   # (in one piece, for Breach. The physics engine knows it already: see _begin_interior())
	body.add_child(cs)
	below.add_child(body)
	it.node.add_child(below)
	it["below"] = below
	breach.again("Cellar_" + key, it.k, below, mi)
	if c.has("drain"):
		if not c.drain.has("id"):
			c.drain["id"] = "c_" + key
		c.drain["dark"] = materials[1]
		under.add_loose(below, it.k, c.drain)
	if c.has("cut"):
		for n in c.cut.size():               # only under a part of the building
			digs.open_cellar("%s/%d" % [key, n], it.k, c.cut[n], c.z)
		return
	digs.open_cellar(key, it.k, InteriorBuilder._ring(_loaded[it.k].data.vec.buildings[it.bi]), c.z)


## Basements are drawn while the player is in the building or close to its doors.
func _show_cellars() -> void:
	for key: String in _interiors:
		var it: Dictionary = _interiors[key]
		if not it.has("below") or not is_instance_valid(it.below) or not _loaded.has(it.k):
			continue
		var p := to_tile(it.k, target.global_position)
		it.below.visible = _rect_dist(_loaded[it.k].doors[it.bi].bb, Vector2(p.x, p.z)) < CELLAR_VIEW
		var full: Node3D = it.get("furniture") if is_instance_valid(it.get("furniture")) else null
		if it.has("lights") and p.y < float(it.cellar.floor) + 2.0:
			# A mall's basement has more lamps than the shaders know: give them those nearby.
			it.cellar.light = MallBuilder.light_near(it.cellar.all, Vector2(p.x, p.z))
			for m: ShaderMaterial in it.lights:
				for key_: String in it.cellar.light:
					m.set_shader_parameter(key_, it.cellar.light[key_])
		if full != null and full.has_node("Below"):
			(full.get_node("Below") as Node3D).visible = it.below.visible


## Tell the building shader which buildings have an inside, so their windows are see-through.
func _open_windows() -> void:
	var keys := _interiors.keys().filter(func(key): return openings._built(_interiors[key]))
	keys = openings.shown(keys)
	var ids := PackedVector2Array()
	for key: String in keys:
		var a := key.split("_")
		ids.append(Vector2(Facade.building_id(int(a[0]), int(a[1]), int(a[2])), _interiors.get(key, {}).get("floors", 0)))
	openings.paint(keys)
	assets.set_open_buildings(ids)
	_let_see_in(keys)


## Only the walls around buildings one can look into get the shader with real holes. A shader that can leave holes makes the
## chip draw all that is hidden behind the walls as well, so everywhere else they get the one that can't.
func _let_see_in(keys: Array) -> void:
	if keys == _seen_into and not _walls_changed:
		return
	_seen_into = keys.duplicate()
	_walls_changed = false
	var open := {}                       # tile -> the outlines of its open buildings
	for key: String in keys:
		var it: Dictionary = _interiors.get(key, {})
		if not it.is_empty() and _loaded.has(it.k) and int(it.bi) < _loaded[it.k].doors.size() and not _loaded[it.k].doors[it.bi].is_empty():
			open.get_or_add(it.k, []).append((_loaded[it.k].doors[it.bi].bb as Rect2).grow(3.0))
	for k: Vector2i in _loaded:
		if _loaded[k].lod != MapTileBuilder.LOD_NEAR:
			continue
		for w: MeshInstance3D in _loaded[k].walls:
			var box := w.mesh.get_aabb()
			var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			var see := open.has(k) and (open[k] as Array).any(func(bb): return flat.intersects(bb))
			w.material_override = assets.building_material if see else assets.building_far_material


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


func building_of(k: Vector2i, bi: int) -> Dictionary:
	return _loaded[k].data.vec.buildings[bi]


## Which building of a tile is this wing of a hospital or piece of a tall building (Skywalks), or -1.
func wing_of(k: Vector2i, id: String) -> int:
	var data: Dictionary = _loaded[k].data
	return data.get("hosp", {}).get(id, data.get("sky_ids", {}).get(id, -1))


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


func _exit_tree() -> void:
	for a: Dictionary in _arriving:
		for p: Array in a.parts.slice(a.at):
			p[1].free()                      # (they have no parent yet)
	for id in _sweeps:
		WorkerThreadPool.wait_for_task_completion(id)
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	for id in _int_tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	furniture.finish()
	farms.finish()
	digs.finish()
	if under != null:
		under.finish()
