class_name NearTrees
extends Node
## Puts models in the place of the trees around the camera; all others are pictures (Woods, tree_far.gdshader).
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
							_shown[key] = _show(node, mesh, at, p, w.size[n], w.own[n])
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


func _show(node: Node3D, mesh: ArrayMesh, at: Vector3, eye: Vector3, size: float, own: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# The side in the picture faces the camera: nothing jumps when the model takes its place.
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(eye.x - at.x, eye.z - at.z)).scaled(Vector3.ONE * size), at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # its picture casts it
	mi.set_instance_shader_parameter("own", own)
	mi.add_to_group("trees")
	node.add_child(mi)
	return mi


func _exit_tree() -> void:
	for k: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[k])
	_tasks.clear()
