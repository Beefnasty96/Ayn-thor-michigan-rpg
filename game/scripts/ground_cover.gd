class_name GroundCover
extends Node3D
## Grass, flowers, ferns, reeds, crops, stones and logs around the player. What grows follows
## the ground texture (GroundPaint) and, on farm land, the crop of the field (FarmData). Built in 20 m chunks on worker threads and dropped again
## once the player has moved on; always the same plants at the same place.

const G = preload("res://scripts/ground_layers.gd")
const CHUNK := 20.0
const RADIUS := 62.0            ## chunks whose middle is this close are kept
const MAX_JOBS := 2
const SHORT_VIEW := 36.0        ## meters at which low plants have faded out
const TALL_VIEW := 60.0
const CROP_VIEW := 48.0         ## the crops that FieldTops draws from there on

const GREENS := [Color(0.40, 0.52, 0.22), Color(0.33, 0.46, 0.18), Color(0.47, 0.56, 0.27)]
const DARK := [Color(0.26, 0.40, 0.16), Color(0.31, 0.45, 0.18), Color(0.22, 0.35, 0.14)]
const DRY := [Color(0.72, 0.64, 0.40), Color(0.62, 0.54, 0.32), Color(0.56, 0.55, 0.30)]
const REED := [Color(0.42, 0.52, 0.24), Color(0.55, 0.56, 0.30), Color(0.34, 0.46, 0.20)]
const BEACH := [Color(0.60, 0.64, 0.38), Color(0.70, 0.68, 0.46)]
const HEATHER := [Color(0.48, 0.36, 0.38), Color(0.42, 0.40, 0.26), Color(0.55, 0.38, 0.45)]
const PETALS := [Color(0.95, 0.95, 0.92), Color(0.96, 0.82, 0.22), Color(0.62, 0.45, 0.80), Color(0.95, 0.60, 0.25), Color(0.85, 0.50, 0.70)]
const STONE := [Color(0.55, 0.53, 0.50), Color(0.45, 0.42, 0.39), Color(0.62, 0.56, 0.49), Color(0.40, 0.41, 0.43)]
const BARK := [Color(0.36, 0.29, 0.22), Color(0.42, 0.36, 0.29)]
const GOLD := [Color(0.84, 0.72, 0.42), Color(0.78, 0.66, 0.36), Color(0.88, 0.78, 0.50)]
const PALE := [Color(0.72, 0.70, 0.42), Color(0.63, 0.65, 0.37), Color(0.78, 0.74, 0.50)]
const OWN := [Color(0.92, 0.92, 0.92), Color(1.0, 1.0, 1.0), Color(0.84, 0.86, 0.84)]          ## CropPlants have theirs

## Per ground layer: [kind, plants per square meter, smallest, biggest, colours]
const GROWS := {
	G.MEADOW: [["grass", 1.7, 0.7, 1.3, GREENS], ["flower", 0.07, 0.8, 1.2, PETALS], ["tall", 0.05, 0.6, 0.9, REED]],
	G.COARSE_GRASS: [["grass", 0.9, 1.0, 1.6, DARK], ["tall", 0.8, 0.5, 0.9, REED]],
	G.LAWN: [["flower", 0.02, 0.35, 0.5, PETALS]],
	G.LAWN_WILD: [["grass", 1.0, 0.35, 0.65, GREENS], ["flower", 0.10, 0.4, 0.6, PETALS]],
	G.FLOWERS: [["grass", 1.1, 0.7, 1.2, GREENS], ["flower", 1.0, 0.8, 1.4, PETALS]],
	G.DRY_GRASS: [["grass", 1.7, 0.7, 1.3, DRY]],
	G.LEAVES: [["fern", 0.05, 0.6, 1.0, DARK], ["grass", 0.08, 0.6, 1.0, DARK], ["log", 0.006, 0.6, 1.2, BARK]],
	G.YELLOW_LEAVES: [["fern", 0.04, 0.6, 1.0, GREENS], ["grass", 0.10, 0.6, 1.0, DRY], ["log", 0.006, 0.6, 1.2, BARK]],
	G.NEEDLES: [["fern", 0.06, 0.5, 0.9, DARK], ["log", 0.009, 0.6, 1.2, BARK]],
	G.FERNS: [["fern", 1.0, 0.7, 1.3, DARK], ["log", 0.006, 0.6, 1.2, BARK]],
	G.SCRUB: [["grass", 0.9, 0.9, 1.5, DRY], ["tall", 0.35, 0.5, 0.8, REED], ["grass", 0.5, 0.8, 1.3, GREENS]],
	G.HEATH: [["grass", 1.6, 0.6, 1.0, HEATHER], ["grass", 0.3, 0.7, 1.1, DRY]],
	G.MOSS: [["fern", 0.18, 0.5, 0.9, DARK], ["stone", 0.05, 0.8, 2.2, STONE], ["log", 0.014, 0.6, 1.3, BARK]],
	G.MARSH: [["tall", 1.7, 0.8, 1.5, REED], ["grass", 0.4, 1.0, 1.6, DARK]],
	G.SAND: [["tall", 0.010, 0.5, 0.8, BEACH], ["stone", 0.015, 0.4, 0.9, STONE]],
	G.DUNE: [["tall", 0.30, 0.5, 0.9, BEACH]],
	G.SHINGLE: [["stone", 0.8, 0.5, 1.6, STONE]],
	G.RIVERBED: [["stone", 0.5, 0.5, 1.8, STONE], ["tall", 0.05, 0.6, 1.0, REED]],
	G.ROCK: [["stone", 0.20, 0.8, 3.0, STONE], ["grass", 0.06, 0.7, 1.1, DRY]],
	G.GRAVEL: [["stone", 0.05, 0.3, 0.7, STONE]],
	G.DIRT: [["grass", 0.08, 0.6, 1.0, DRY], ["stone", 0.03, 0.4, 1.0, STONE]],
	G.MUD: [["tall", 0.35, 0.6, 1.1, REED], ["stone", 0.06, 0.5, 1.2, STONE]],
	G.WHEAT: [["wheat", 2.2, 0.85, 1.1, GOLD]],
	G.OATS: [["wheat", 2.2, 0.80, 1.05, PALE]],
	G.ALFALFA: [["alfalfa", 1.9, 0.75, 1.15, OWN]],
	G.PASTURE: [["grass", 0.5, 0.35, 0.6, GREENS], ["grass", 0.12, 0.9, 1.3, DARK], ["flower", 0.03, 0.4, 0.6, PETALS]],
	G.BERRIES: [["grass", 0.5, 0.3, 0.55, GREENS]],
	G.ORCHARD: [["grass", 0.7, 0.3, 0.6, GREENS], ["flower", 0.03, 0.4, 0.6, PETALS]],
	G.TILLED: [["grass", 0.05, 0.5, 0.9, GREENS]],
	G.HAY: [["grass", 1.0, 0.5, 0.8, GREENS]],
	G.STUBBLE: [["grass", 0.15, 0.4, 0.7, DRY]],
}
const MOST := 2.4               ## no layer grows more plants per square meter
## Crops stand on the rows of their ground texture: kind, between rows, between plants, smallest, biggest, and
## whether they stand along the row instead of any way round.
const ROWS := {
	FarmData.CORN: ["corn", 0.8, 0.50, 0.85, 1.1, false],
	FarmData.SUNFLOWERS: ["sunflower", 0.8, 0.70, 0.85, 1.1, true],
	FarmData.SORGHUM: ["sorghum", 0.8, 0.40, 0.85, 1.1, false],
	FarmData.SOY: ["soy", 0.5, 0.75, 0.85, 1.1, false],
	FarmData.BEANS: ["bean", 0.8, 0.50, 0.70, 0.90, false],
	FarmData.BEETS: ["beet", 4.0 / 7.0, 0.42, 0.85, 1.15, false],
	FarmData.CABBAGE: ["cabbage", 4.0 / 7.0, 0.60, 0.85, 1.15, false],
	FarmData.POTATOES: ["potato", 1.0, 0.45, 0.85, 1.1, false],
	FarmData.VINES: ["vine", 2.0, 0.75, 0.8, 1.2, false],
	FarmData.PUMPKINS: ["vine", 2.0, 0.75, 0.9, 1.3, false],
	FarmData.BLUEBERRIES: ["blueberry", 4.0, 1.25, 0.85, 1.15, false],
	FarmData.GRAPES: ["grape", 4.0, 2.4, 0.98, 1.02, true],
	FarmData.CHRISTMAS: ["fir", 2.0, 1.9, 0.8, 1.2, false],
}
const PUMPKINS_PER_VINE := 0.45
const TALL := ["tall", "wheat", "log"]
const FAR_TOPS := ["corn", "sunflower", "sorghum", "blueberry", "grape", "fir"]

var streamer: WorldStreamer
var _meshes := {}
var _chunks := {}               ## Vector2i -> Node3D (null while it is built)
var _stale := {}                ## chunks to grow again: somebody dug there
var _tasks := {}
var _done: Array = []
var _mutex := Mutex.new()


func setup(world: WorldStreamer) -> void:
	streamer = world
	streamer.origin_shifted.connect(func(offset: Vector3):
		for c in _chunks:
			if _chunks[c] != null:
				_chunks[c].position -= offset)
	streamer.digs.changed.connect(_dug)
	var low := _material(SHORT_VIEW)
	var high := _material(TALL_VIEW)
	var crop := _material(CROP_VIEW)
	_meshes = {"grass": _blades(7, 0.34, 0.022, 0.20), "tall": _blades(8, 1.25, 0.022, 0.22), "wheat": _wheat(),
		"fern": _fern(), "flower": _flower(), "stone": _stone(), "log": _log()}
	_meshes.merge(CropPlants.all())
	for k: String in _meshes:
		_meshes[k].surface_set_material(0, high if k in TALL else crop if k in FAR_TOPS else low)


func _process(_delta: float) -> void:
	if streamer == null or streamer.target == null:
		return
	_collect()
	_plan()


## Start on the nearest chunk that is missing. False when there is none.
func _plan() -> bool:
	var here := streamer.to_world(streamer.target.global_position)
	var ground := streamer.height_at(here)
	if is_nan(ground) or streamer.target.global_position.y > ground + 60.0:
		_drop_far(here, 0.0)
		return false
	_drop_far(here, RADIUS + CHUNK)
	if _tasks.size() >= MAX_JOBS:
		return true
	var c0 := Vector2i(floori(here.x / CHUNK), floori(here.y / CHUNK))
	var reach := ceili(RADIUS / CHUNK)
	for c: Vector2i in _stale:
		if _chunks.get(c) != null and not c in _tasks.values():
			_start(c)
			return true
	var best := INF
	var next := c0
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := c0 + Vector2i(dx, dy)
			var d := _middle(c).distance_to(here)
			if d < RADIUS and d < best and not _chunks.has(c) and streamer.has_surface(_middle(c)):
				best = d
				next = c
	if best < INF:
		_start(next)
	return best < INF


## Grow everything around the player at once (for screenshots).
func grow_now() -> void:
	while _plan() or not _tasks.is_empty():
		OS.delay_msec(1)
		_collect()


static func _middle(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CHUNK


func _drop_far(here: Vector2, limit: float) -> void:
	for c: Vector2i in _chunks.keys():
		if _chunks[c] != null and _middle(c).distance_to(here) > limit:
			_chunks[c].queue_free()
			_chunks.erase(c)


## Somebody dug there: what grew there is gone.
func _dug(at: Vector3, _volume: float, _added: bool) -> void:
	var w := streamer.to_world(at)
	for q in 4:
		var c := Vector2i(floori((w.x + (q & 1) * 2.4 - 1.2) / CHUNK), floori((w.y + (q >> 1) * 2.4 - 1.2) / CHUNK))
		if _chunks.has(c):
			_stale[c] = true


func _start(c: Vector2i) -> void:
	var t := streamer.tile_data(_middle(c))
	var meshes := _meshes
	var k := streamer.tile_of(_middle(c))
	var dug := streamer.digs.dug_near(k, (c.x + 0.5) * CHUNK - k.x * 1000.0, (k.y + 1) * 1000.0 - (c.y + 0.5) * CHUNK, CHUNK * 0.5)
	if not _chunks.has(c):
		_chunks[c] = null
	_stale.erase(c)
	_tasks[WorkerThreadPool.add_task(func():
		var bare := Digs.bare_columns(dug)
		bare.merge(_hatches(t))
		var grown := grow(t, c, meshes, bare)
		_mutex.lock()
		_done.append([c, grown])
		_mutex.unlock())] = c


## Nothing grows on the hatches of the bunkers either: the columns they lie in, like Digs.bare_columns().
static func _hatches(t: Dictionary) -> Dictionary:
	var out := {}
	for b: Dictionary in t.get("bunkers", []):
		if b.has("cellar"):
			continue
		var c := Vector2i(int(t.i) * Digs.CELLS * Digs.N + roundi(b.p.x / Digs.H), -(int(t.j) + 1) * Digs.CELLS * Digs.N + roundi(b.p.y / Digs.H))
		var r := ceili(0.9 / Digs.H)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				out[c + Vector2i(x, y)] = true
	return out


func _collect() -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for res in batch:
		var c: Vector2i = res[0]
		var node := Node3D.new()
		node.position = streamer.to_scene(Vector2(c.x * CHUNK, (c.y + 1) * CHUNK), 0.0)
		for kind: String in res[1]:
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = res[1][kind]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = (TALL_VIEW if kind in TALL else CROP_VIEW if kind in FAR_TOPS else SHORT_VIEW) + CHUNK * 0.75
			node.add_child(mmi)
		add_child(node)
		if _chunks.get(c) != null:
			_chunks[c].queue_free()          # as it was before somebody dug there
		_chunks[c] = node


func _exit_tree() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()


## The plants of one chunk: kind -> MultiMesh, in meters from its north-west corner. `bare`: where
## somebody dug, see Digs.bare_columns().
static func grow(t: Dictionary, c: Vector2i, meshes: Dictionary, bare := {}) -> Dictionary:
	var out := {}
	var layers: PackedByteArray = t.layers
	var lc: PackedByteArray = t.lc
	var m: int = t.m
	var cell := 1000.0 / m
	var u0: float = c.x * CHUNK - t.i * 1000.0
	var v0: float = (t.j + 1) * 1000.0 - (c.y + 1) * CHUNK
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	var buffers := {}
	for q in int(CHUNK * CHUNK * MOST):
		var u := u0 + rng.randf() * CHUNK
		var v := v0 + rng.randf() * CHUNK
		var at := mini(int(v / cell), m - 1) * m + mini(int(u / cell), m - 1)
		var pick := rng.randf() * MOST
		if lc[at] & GroundPaint.NO_VEG or not bare.is_empty() and _is_bare(bare, t, u, v):
			continue
		for g: Array in GROWS.get(layers[at] & 63, []):
			pick -= g[1]
			if pick < 0.0:
				_add(buffers, g[0], t, u, v, u0, v0, rng.randf_range(g[2], g[3]), rng.randf() * TAU, g[4][rng.randi() % g[4].size()], rng)
				break
	# Crops: along the rows, which run north to south as the survey has it, or east to west where the field is turned.
	var here := {}
	var on: PackedByteArray = t.get("crops", PackedByteArray())
	for r in range(int(v0 / cell), mini(int((v0 + CHUNK) / cell) + 1, m)) if not on.is_empty() else []:
		for k in range(int(u0 / cell), mini(int((u0 + CHUNK) / cell) + 1, m)):
			if ROWS.has(on[r * m + k] & 127):
				here[on[r * m + k]] = true
	for code: int in here:
		var crop: Array = ROWS[code & 127]
		var turned := code >= FarmData.TURNED
		var rows: Vector4 = t.rows
		var mid := FarmData.across(rows, Vector2(u0, v0) + Vector2.ONE * CHUNK * 0.5)
		var half := CHUNK * 0.5 * (absf(rows.x) + absf(rows.y))
		if turned:
			mid = Vector2(mid.y, mid.x)
		var lean := atan2(rows.y, rows.x) + (PI * 0.5 if turned else 0.0)
		var first := roundf((mid.y - half) / crop[2])
		for row in range(ceili((mid.x - half) / crop[1] - 0.5), ceili((mid.x + half) / crop[1] - 0.5)):
			for q in ceili(half * 2.0 / crop[2]) + 1:
				var a: float = (row + 0.5) * crop[1] + (0.0 if crop[5] else rng.randf_range(-0.05, 0.05))
				var b: float = (first + q + (0.0 if crop[5] else rng.randf())) * crop[2]
				var p := FarmData.place(rows, Vector2(b, a) if turned else Vector2(a, b))
				if p.x < u0 or p.y < v0 or p.x >= u0 + CHUNK or p.y >= v0 + CHUNK:
					continue
				var at := clampi(int(p.y / cell), 0, m - 1) * m + clampi(int(p.x / cell), 0, m - 1)
				if on[at] != code or lc[at] & GroundPaint.NO_VEG or not bare.is_empty() and _is_bare(bare, t, p.x, p.y):
					continue
				var yaw := (lean if crop[0] != "sunflower" else rng.randf_range(-0.35, 0.35)) if crop[5] else rng.randf() * TAU
				_add(buffers, crop[0], t, p.x, p.y, u0, v0, rng.randf_range(crop[3], crop[4]), yaw, OWN[rng.randi() % OWN.size()], rng)
				if code & 127 == FarmData.PUMPKINS and rng.randf() < PUMPKINS_PER_VINE:
					p = (p + Vector2.from_angle(rng.randf() * TAU) * 0.45).clamp(Vector2(u0, v0), Vector2(u0 + CHUNK, v0 + CHUNK))
					_add(buffers, "pumpkin", t, p.x, p.y, u0, v0, rng.randf_range(0.6, 1.4), rng.randf() * TAU, OWN[rng.randi() % OWN.size()], rng)
	for kind: String in buffers:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes.get(kind)
		mm.instance_count = buffers[kind].size() / 16
		mm.buffer = buffers[kind]
		out[kind] = mm
	return out


static func _is_bare(bare: Dictionary, t: Dictionary, u: float, v: float) -> bool:
	return bare.has(Vector2i(int(t.i) * Digs.CELLS * Digs.N + roundi(u / Digs.H), -(int(t.j) + 1) * Digs.CELLS * Digs.N + roundi(v / Digs.H)))


static func _add(buffers: Dictionary, kind: String, t: Dictionary, u: float, v: float, u0: float, v0: float,
		size: float, yaw: float, color: Color, rng: RandomNumberGenerator) -> void:
	if not buffers.has(kind):
		buffers[kind] = PackedFloat32Array()
	var c := cos(yaw) * size
	var s := sin(yaw) * size
	var tall := size * rng.randf_range(0.85, 1.15)
	var shade := rng.randf_range(0.88, 1.12)
	buffers[kind].append_array([c, 0.0, s, u - u0, 0.0, tall, 0.0, MapTileBuilder.height_at(t, u, v) - 0.02, -s, 0.0, c, v - v0,
		color.r * shade, color.g * shade, color.b * shade, 1.0])


# ------------------------------------------------------------ the plants

func _material(view: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground_cover.gdshader")
	mat.set_shader_parameter("fade_end", view)
	mat.set_shader_parameter("detail_noise", streamer.assets.terrain_material.get_shader_parameter("detail_noise"))
	return mat


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, light: Array, sway: Array) -> void:
	st.set_normal((c - a).cross(b - a).normalized())
	for q in 3:
		st.set_color(Color(light[q], light[q], light[q], sway[q]))
		st.add_vertex([a, b, c][q])


## Blades of grass that lean outwards, bent halfway up.
static func _blades(count: int, height: float, width: float, lean: float) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for q in count:
		var a := TAU * (q + rng.randf_range(-0.3, 0.3)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-way.z, 0, way.x) * width
		var h := height * rng.randf_range(0.65, 1.1)
		var root := way * rng.randf_range(0.0, 0.09)
		var mid := root + way * h * lean * 0.5 + Vector3.UP * h * 0.6
		var tip := root + way * h * lean * 1.8 + Vector3.UP * h
		_tri(st, root - side, root + side, mid + side * 0.7, [0.55, 0.55, 0.95], [0.0, 0.0, h * 0.4])
		_tri(st, root - side, mid + side * 0.7, mid - side * 0.7, [0.55, 0.95, 0.95], [0.0, h * 0.4, h * 0.4])
		_tri(st, mid - side * 0.7, mid + side * 0.7, tip, [0.95, 0.95, 1.15], [h * 0.4, h * 0.4, h])
	return st.commit()


static func _wheat() -> ArrayMesh:
	var st := _begin()
	for q in 7:
		var a := TAU * q / 7.0
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-way.z, 0, way.x)
		var root := way * 0.12
		var top := root + way * 0.10 + Vector3.UP * (0.72 + 0.05 * (q % 3))
		_tri(st, root - side * 0.012, root + side * 0.012, top, [0.6, 0.6, 0.9], [0.0, 0.0, 0.7])
		var ear := top + way * 0.06 + Vector3.UP * 0.17
		_tri(st, top - side * 0.013, top + side * 0.013, ear, [1.0, 1.0, 1.15], [0.7, 0.7, 0.8])
	return st.commit()


## A leaf: two bent quads narrowing to a tip.
static func _leaf(st: SurfaceTool, root: Vector3, way: Vector3, length: float, rise: float, droop: float, width: float, light: float) -> void:
	var side := Vector3(-way.z, 0, way.x) * width
	var mid := root + way * length * 0.5 + Vector3.UP * rise
	var tip := root + way * length + Vector3.UP * (rise - droop)
	_tri(st, root, mid + side, mid - side, [light * 0.7, light, light], [root.y * 0.4, mid.y * 0.5, mid.y * 0.5])
	_tri(st, mid - side, mid + side, tip, [light, light, light * 1.15], [mid.y * 0.5, mid.y * 0.5, mid.y * 0.6])


static func _fern() -> ArrayMesh:
	var st := _begin()
	for q in 7:
		var a := TAU * q / 7.0 + (q % 2) * 0.2
		_leaf(st, Vector3.ZERO, Vector3(cos(a), 0, sin(a)), 0.55 + 0.1 * (q % 3), 0.34 + 0.08 * (q % 2), 0.16, 0.10, 0.95)
	return st.commit()


static func _flower() -> ArrayMesh:
	var st := _begin()
	for q in 3:
		var a := TAU * q / 3.0
		var way := Vector3(cos(a), 0, sin(a))
		var top := way * 0.09 + Vector3.UP * (0.30 + 0.07 * q)
		_tri(st, way * 0.02 + Vector3(0.006, 0, 0), way * 0.02 - Vector3(0.006, 0, 0), top, [0.3, 0.3, 0.4], [0.0, 0.0, 0.3])
		for p in 5:
			var b := TAU * p / 5.0
			var c := TAU * (p + 0.8) / 5.0
			_tri(st, top, top + Vector3(cos(b) * 0.035, 0.012, sin(b) * 0.035), top + Vector3(cos(c) * 0.035, 0.012, sin(c) * 0.035), [0.7, 1.0, 1.0], [0.3, 0.3, 0.3])
	return st.commit()


static func _stone() -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var low := []
	var high := []
	for q in 6:
		var a := TAU * q / 6.0
		low.append(Vector3(cos(a) * rng.randf_range(0.11, 0.16), -0.03, sin(a) * rng.randf_range(0.09, 0.13)))
		high.append(Vector3(cos(a) * rng.randf_range(0.06, 0.10), rng.randf_range(0.06, 0.10), sin(a) * rng.randf_range(0.05, 0.08)))
	for q in 6:
		var n := (q + 1) % 6
		_tri(st, low[q], low[n], high[q], [0.6, 0.6, 0.9], [0, 0, 0])
		_tri(st, low[n], high[n], high[q], [0.6, 0.9, 0.9], [0, 0, 0])
		_tri(st, high[q], high[n], Vector3(0, 0.095, 0), [1.0, 1.0, 1.1], [0, 0, 0])
	return st.commit()


static func _log() -> ArrayMesh:
	var st := _begin()
	for q in 7:
		var a := TAU * q / 7.0
		var b := TAU * (q + 1) / 7.0
		var p := Vector3(-2.2, 0.13 + sin(a) * 0.20, cos(a) * 0.20)
		var r := Vector3(-2.2, 0.13 + sin(b) * 0.20, cos(b) * 0.20)
		var p2 := Vector3(2.2, 0.10 + sin(a) * 0.14, cos(a) * 0.14)
		var r2 := Vector3(2.2, 0.10 + sin(b) * 0.14, cos(b) * 0.14)
		var la := 0.75 + 0.3 * sin(a)
		var lb := 0.75 + 0.3 * sin(b)
		_tri(st, p, p2, r, [la, la, lb], [0, 0, 0])
		_tri(st, r, p2, r2, [lb, la, lb], [0, 0, 0])
		_tri(st, Vector3(-2.2, 0.13, 0), p, r, [1.6, 1.4, 1.4], [0, 0, 0])
		_tri(st, Vector3(2.2, 0.10, 0), r2, p2, [1.6, 1.4, 1.4], [0, 0, 0])
	return st.commit()
