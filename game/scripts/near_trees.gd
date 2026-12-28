class_name NearTrees
extends Node
## Puts models in the place of the trees around the camera; all others are pictures (Woods, tree_far.gdshader).
## The trunk and the limbs of a model are solid, its leaves are not. Of the pictures only the trunks count (trunk_hit()).
## Meshes are made on worker threads. The global shader value `tree_near` says up to where the models are
## complete, so a tree never disappears between its picture and its model.

const REACH := 36.0             ## meters
const AHEAD := 14.0             ## meshes are made ready this much earlier
const MAX_JOBS := 2
const EVERY := 0.12             ## seconds between two looks around

var streamer: WorldStreamer
var _shown := {}                ## [tile, number of the tree] -> MeshInstance3D
var _tasks := {}                ## model -> task
var _near := 0.0
var _wait := 0.0


func setup(world: WorldStreamer) -> void:
	streamer = world


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		look()


## All models around the camera at once (for screenshots).
func grow_now() -> void:
	look()
	while not _tasks.is_empty():
		OS.delay_msec(1)
		look()


func look() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or streamer == null:
		return
	for k: int in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[k]):
			WorkerThreadPool.wait_for_task_completion(_tasks[k])
			_tasks.erase(k)
	var eye := camera.global_position
	var here := streamer.to_world(eye)
	var keep := {}
	var missing := {}               # model -> how far its nearest tree is
	var complete := REACH
	var reach := REACH + AHEAD
	var c0 := streamer.tile_of(here - Vector2(reach, reach))
	var c1 := streamer.tile_of(here + Vector2(reach, reach))
	for j in range(c0.y, c1.y + 1):
		for i in range(c0.x, c1.x + 1):
			var tile := Vector2i(i, j)
			if not streamer._loaded.has(tile) or streamer._loaded[tile].woods.is_empty():
				continue
			var w: Dictionary = streamer._loaded[tile].woods
			var node: Node3D = streamer._loaded[tile].node
			var p := streamer.to_tile(tile, eye)
			for y in range(floori((p.z - reach) / Woods.CELL), floori((p.z + reach) / Woods.CELL) + 1):
				for x in range(floori((p.x - reach) / Woods.CELL), floori((p.x + reach) / Woods.CELL) + 1):
					for n: int in w.cells.get(Vector2i(x, y), PackedInt32Array()):
						var at: Vector3 = w.at[n]
						var d := at.distance_to(p)
						if d > reach:
							continue
						var key := [node, n]
						if _shown.has(key):
							if d < REACH + 3.0:
								keep[key] = true
							continue
						var k: int = w.model[n]
						var mesh := TreeModels.ready_mesh(k)
						if mesh == null:
							missing[k] = minf(missing.get(k, INF), d)
							complete = minf(complete, d - 0.5)
						elif d < REACH + 1.5:
							_shown[key] = _show(node, mesh, at, p, w.size[n], w.own[n], TreeModels.ready_shapes(k), not w.by_wall.has(n))
							keep[key] = true
	for key in _shown.keys():
		if not keep.has(key):
			if is_instance_valid(_shown[key]):
				_shown[key].queue_free()
			_shown.erase(key)
	while _tasks.size() < MAX_JOBS and not missing.is_empty():
		var next := -1
		for k: int in missing:
			if not _tasks.has(k) and (next < 0 or missing[k] < missing[next]):
				next = k
		if next < 0:
			break
		_tasks[next] = WorkerThreadPool.add_task(TreeModels.mesh.bind(next))
		missing.erase(next)
	if absf(complete - _near) > 0.05:
		_near = maxf(complete, 0.0)
		RenderingServer.global_shader_parameter_set("tree_near", _near)


func _show(node: Node3D, mesh: ArrayMesh, at: Vector3, eye: Vector3, size: float, own: float, wood: Array, limbs_too: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# The side in the picture faces the camera: nothing jumps when the model takes its place.
	mi.transform = _stands(at, eye, size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # its picture casts it
	mi.set_instance_shader_parameter("own", own)
	mi.add_to_group("trees")
	var body := TreeModels.solid_body(wood, limbs_too)
	if body != null:
		mi.add_child(body)
	node.add_child(mi)
	return mi


static func _stands(at: Vector3, eye: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(eye.x - at.x, eye.z - at.z)).scaled(Vector3.ONE * size), at)


## Does something flying from a to b (in the scene, at most some 50 m) hit the trunk of a tree that is only a picture?
## Returns {} or, like a ray, {"position", "normal", "collider"}.
func trunk_hit(a: Vector3, b: Vector3) -> Dictionary:
	var best := {}
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return best
	var way := Vector2(b.x - a.x, b.z - a.z)
	var long := way.length()
	if long < 0.001:
		return best
	for found: Array in _around((a + b) * 0.5, long * 0.5 + 3.0):
		if _shown.has([found[0], found[2]]):
			continue
		var at: Vector3 = found[3]
		var size: float = found[1].size[found[2]]
		var stands := _stands(at, camera.global_position, size)
		var trunk := TreeModels.limb(found[1].model[found[2]])
		# Where it passes the trunk, seen from above; then once more with the trunk's middle at that height.
		var c := Vector2(at.x, at.z)
		var r := 0.0
		var f := 0.0
		var y := 0.0
		for _twice in 2:
			f = (c - Vector2(a.x, a.z)).dot(way) / (long * long)
			y = lerpf(a.y, b.y, clampf(f, 0.0, 1.0))
			var here := TreeModels.trunk_at(trunk, (y - at.y) / size)
			var mid := stands * (here[0] as Vector3)
			c = Vector2(mid.x, mid.z)
			r = float(here[1]) * size
		if y < at.y - 0.3 or y > at.y + (trunk[-1][0] as Vector3).y * size:
			continue
		var off := (Vector2(a.x, a.z) + way * f).distance_to(c)
		if off >= r:
			continue
		f -= sqrt(r * r - off * off) / long
		if f < 0.0 or f > 1.0 or (not best.is_empty() and a.distance_to(best.position) < f * a.distance_to(b)):
			continue
		var p := a.lerp(b, f)
		best = {"position": p, "normal": Vector3(p.x - c.x, 0, p.z - c.y).normalized(), "collider": self}
	return best


## Does a trunk stand within `room` meters of this place? Also where the models aren't there yet.
func in_the_way(at: Vector3, room: float) -> bool:
	for found: Array in _around(at, room + 3.0):
		var foot: Vector3 = found[3]
		var size: float = found[1].size[found[2]]
		var trunk := TreeModels.limb(found[1].model[found[2]])
		if absf(at.y - foot.y) < 3.0 and Vector2(at.x - foot.x, at.z - foot.z).length() < room + float(trunk[0][1]) * size:
			return true
	return false


## The trees (not bushes) whose foot is within r: [[node of the tile, its woods, number of the tree, where it stands in the scene], ...]
func _around(p: Vector3, r: float) -> Array:
	var out := []
	var here := streamer.to_world(p)
	var c0 := streamer.tile_of(here - Vector2(r, r))
	var c1 := streamer.tile_of(here + Vector2(r, r))
	for j in range(c0.y, c1.y + 1):
		for i in range(c0.x, c1.x + 1):
			var tile := Vector2i(i, j)
			if not streamer._loaded.has(tile) or streamer._loaded[tile].woods.is_empty():
				continue
			var w: Dictionary = streamer._loaded[tile].woods
			var node: Node3D = streamer._loaded[tile].node
			var q := streamer.to_tile(tile, p)
			for y in range(floori((q.z - r) / Woods.CELL), floori((q.z + r) / Woods.CELL) + 1):
				for x in range(floori((q.x - r) / Woods.CELL), floori((q.x + r) / Woods.CELL) + 1):
					for n: int in w.cells.get(Vector2i(x, y), PackedInt32Array()):
						var at: Vector3 = w.at[n]
						if Vector2(at.x - q.x, at.z - q.z).length_squared() < r * r and TreeModels.is_tree(w.model[n]):
							out.append([node, w, n, node.position + at])
	return out


func _exit_tree() -> void:
	for k: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[k])
	_tasks.clear()
