class_name TreeTest
extends Node
## What the trees cost to draw, and pictures of them.
## Name the first place twice for its cost: during the first visit other things are still coming in.
##   godot -- --trees=cost --views=FILE      each line "name x y yaw pitch alt" (EPSG:3078 meters): triangles, draw calls
##                                           and time of the graphics chip, with and without trees
##   godot -- --trees=views --views=FILE --shot=DIR   a picture of each

var main: Node


func run(m: Node, args: Dictionary) -> void:
	main = m
	main.hud.visible = false
	main.crosshair.visible = false
	main.player.set_flying(true)
	main.player.set_process(false)
	main.player.set_physics_process(false)
	main.set_physics_process(false)
	main.gun.visible = false
	for line in FileAccess.get_file_as_string(args.views).split("\n", false):
		var a := line.split(" ", false)
		await _go(Vector2(float(a[1]), float(a[2])), float(a[3]), float(a[4]), float(a[5]))
		if args.trees == "cost":
			await _cost(a[0])
			await get_tree().process_frame
			await get_tree().process_frame
		if args.has("path"):
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.path, a[0]])
	get_tree().quit()


func _go(w: Vector2, yaw: float, pitch: float, alt: float) -> void:
	var streamer: WorldStreamer = main.streamer
	var player: Player = main.player
	if not streamer.has_surface(w):
		streamer.load_now(w, streamer.far_radius)
	player.global_position = streamer.to_scene(w, streamer.height_at(w) + alt)
	player.set_look(-deg_to_rad(yaw), deg_to_rad(pitch))
	await get_tree().process_frame
	while streamer.pending_count() > 0:
		await get_tree().process_frame
	main.cover.grow_now()
	streamer.trees.grow_now()
	# Until nothing new appears any more: grass and furniture come bit by bit.
	var same := 0
	var last := -1
	while same < 8:
		await get_tree().process_frame
		var now := RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		same = same + 1 if now == last else 0
		last = now


func _cost(name_: String) -> void:
	# On and off by turns: whatever else the computer does meanwhile falls on both.
	var on := []
	var off := []
	for _round in 3:
		on.append(await _measure())
		for n in _nodes():
			n.visible = false
		off.append(await _measure())
		for n in _nodes():
			n.visible = true
	on.sort_custom(func(a, b): return a[4] < b[4])
	off.sort_custom(func(a, b): return a[4] < b[4])
	var a: Array = on[1]
	var b: Array = off[1]
	print("COST %-8s trees: %7d triangles + %7d in shadows, %4d + %4d draw calls, %6.0f ms (all of it %d, %d, %.0f ms)" % [
		name_, a[0] - b[0], a[1] - b[1], a[2] - b[2], a[3] - b[3], a[4] - b[4], a[0], a[2], a[4]])


func _nodes() -> Array:
	return get_tree().get_nodes_in_group("trees")


func _measure() -> Array:
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	for _f in 3:
		await get_tree().process_frame
	var ms := []
	for _f in 3:
		await get_tree().process_frame
		ms.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	ms.sort()
	var out := []
	for info in [RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
		for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			out.append(RenderingServer.viewport_get_render_info(v, kind, info))
	return out + [ms[1]]
