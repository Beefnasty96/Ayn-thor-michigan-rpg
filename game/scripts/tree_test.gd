class_name TreeTest
extends Node
## What the trees cost to draw, and pictures of them.
## Name the first place twice for its cost: during the first visit other things are still coming in.
##   godot -- --trees=cost --views=FILE      each line "name x y yaw pitch alt" (EPSG:3078 meters): triangles, draw calls
##                                           and time of the graphics chip, with and without trees
##   godot -- --trees=views --views=FILE --shot=DIR   a picture of each
##   godot --headless --fixed-fps 60 -- --trees=solid --at=LON,LAT [--count=40]   walks, drives and shoots at trunks and limbs
##   godot -- --trees=sizes --what=KEY[:MODEL],... --shot=FILE   trees in a row, a person before each and a scale beside them

var main: Node


func run(m: Node, args: Dictionary) -> void:
	main = m
	if args.trees == "solid":
		await _solid(int(args.get("count", 40)))
		get_tree().quit()
		return
	main.hud.visible = false
	main.crosshair.visible = false
	main.player.set_flying(true)
	main.player.set_process(false)
	main.player.set_physics_process(false)
	main.set_physics_process(false)
	main.gun.visible = false
	if args.trees == "sizes":
		await _sizes(args.what.split(","), args.path)
		get_tree().quit()
		return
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


## MODEL: 0 to 4 grew between others, 5 to 7 stood alone (young, grown, old).
func _sizes(what: PackedStringArray, path: String) -> void:
	var stage := Node3D.new()
	add_child(stage)
	stage.global_position = main.player.global_position + Vector3.UP * 400.0
	var x := 0.0
	var tall := 10.0
	for item in what:
		var key := item.get_slice(":", 0)
		var k: int = int(TreeModels.species[TreeModels.by_key[key]].first) + (int(item.get_slice(":", 1)) if ":" in item else 6)
		var half := maxf(TreeModels.half[k], 4.6)            # room for the name
		var mi := MeshInstance3D.new()
		mi.mesh = TreeModels._build(k, {"limbs": {}, "tips": {-1: true}})
		stage.add_child(mi)
		x += half
		mi.position.x = x
		var who := Character.create("man")
		stage.add_child(who)
		who.position = Vector3(x + 1.6, 0, 1.5)
		var girth := TreeModels.trunk_at(TreeModels.limb(k), 1.37)[1] * 200.0 as float
		_sign(stage, "%s\n%.0f ft, trunk %.0f in" % [(TreeModels.species[TreeModels.of[k]].name as String).get_slice(" (", 0), TreeModels.height[k] / 0.3048, girth / 2.54], Vector3(x, -2.6, 2))
		tall = maxf(tall, TreeModels.top[k])
		x += half + 1.0
	# A house of two stories.
	x += 6.0
	for part: Array in [[BoxMesh.new(), Vector3(10, 5.8, 8), 2.9, Color(0.86, 0.83, 0.76)], [PrismMesh.new(), Vector3(11, 2.6, 8.6), 7.1, Color(0.36, 0.30, 0.28)]]:
		var mi := MeshInstance3D.new()
		part[0].size = part[1]
		part[0].material = StandardMaterial3D.new()
		part[0].material.albedo_color = part[3]
		mi.mesh = part[0]
		mi.position = Vector3(x, part[2], 0)
		stage.add_child(mi)
	_sign(stage, "House, two stories\n28 ft", Vector3(x, -2.6, 2))
	x += 5.0
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = Color(0.2, 0.22, 0.25)
	for feet in range(0, int(tall / 0.3048) + 10, 20):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(x + 4.0, 0.12 if feet == 0 else 0.04, 0.02)
		box.material = line
		bar.mesh = box
		bar.position = Vector3(x * 0.5 - 1.0, feet * 0.3048, -14.0)
		stage.add_child(bar)
		_sign(stage, "%d ft" % feet, Vector3(-4.5, feet * 0.3048, -14.0))
	var wall := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(600, 400)
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.albedo_color = Color(0.80, 0.86, 0.90)
	plane.material = paper
	wall.mesh = plane
	wall.position.z = -15.0
	stage.add_child(wall)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 200.0
	stage.add_child(camera)
	var ratio := get_viewport().get_visible_rect().size.aspect()
	camera.size = maxf(tall + 8.0, (x + 10.0) / ratio)
	camera.position = Vector3(x * 0.5 - 2.5, camera.size * 0.5 - 7.0, 60.0)
	camera.current = true
	for _f in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _sign(to: Node3D, text: String, at: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0135
	l.modulate = Color(0.1, 0.12, 0.15)
	l.outline_size = 0
	l.no_depth_test = true
	l.position = at
	to.add_child(l)


# ------------------------------------------------------------------ solid wood

var _tally := {}

func _note(what: String, good: bool, more := "") -> void:
	var t: Array = _tally.get(what, [0, 0, []])
	t[0 if good else 1] += 1
	if not good and t[2].size() < 4:
		t[2].append(more)
	_tally[what] = t


func _wait(s: float) -> void:
	for _f in int(s * 60.0):
		await get_tree().physics_frame


## The solid trees on the scene: [[MeshInstance3D, model], ...], nearest first.
func _near(p: Vector3) -> Array:
	var out := []
	for key: Array in main.streamer.trees._shown:
		var mi: MeshInstance3D = main.streamer.trees._shown[key]
		if is_instance_valid(mi) and mi.has_node("Wood"):
			out.append([mi, key, mi.global_position.distance_to(p)])
	out.sort_custom(func(a, b): return a[2] < b[2])
	return out


func _solid(count: int) -> void:
	var streamer: WorldStreamer = main.streamer
	var player: Player = main.player
	var space := player.get_world_3d().direct_space_state
	player.set_flying(false)
	player.auto_move = Vector2.ZERO
	await _wait(1.0)
	streamer.trees.grow_now()
	await _wait(0.3)
	var bodies := 0
	var shapes := 0
	for t: Array in _near(player.global_position):
		bodies += 1
		shapes += t[0].get_node("Wood").get_child_count()
	# What it costs to put them all there at once.
	for key in streamer.trees._shown.keys():
		streamer.trees._shown[key].free()
	streamer.trees._shown.clear()
	var t0 := Time.get_ticks_usec()
	streamer.trees.look()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("  %d solid trees around the player, %d shapes, %.1f ms to put them all there" % [bodies, shapes, ms])
	await _wait(0.2)
	var done := {}
	for _n in count:
		var todo := _near(player.global_position).filter(func(t): return not done.has(t[1]))
		if todo.is_empty():
			# On to the next one.
			var next := streamer.trees._around(player.global_position, 160.0).filter(func(t): return not done.has([t[0], t[2]]))
			if next.is_empty():
				break
			next.sort_custom(func(a, b): return (a[3] as Vector3).distance_to(player.global_position) < (b[3] as Vector3).distance_to(player.global_position))
			player.global_position = (next[0][3] as Vector3) + Vector3(2.5, 0.5, 0)
			await _wait(0.1)
			streamer.trees.grow_now()
			await _wait(0.1)
			todo = _near(player.global_position).filter(func(t): return not done.has(t[1]))
			if todo.is_empty():
				done[[next[0][0], next[0][2]]] = true      # too young to be solid
				continue
		var mi: MeshInstance3D = todo[0][0]
		var key: Array = todo[0][1]
		done[key] = true
		var w: Dictionary = {}
		for k: Vector2i in streamer._loaded:
			if streamer._loaded[k].node == key[0]:
				w = streamer._loaded[k].woods
		var model: int = w.model[key[1]]
		var name_: String = "%s %d" % [TreeModels.species[TreeModels.of[model]].key, model]
		var xf := mi.global_transform
		var size: float = w.size[key[1]]
		var all := TreeModels.limbs(model)
		var chest := TreeModels.trunk_at(all[0], 1.2 / size)
		var mid: Vector3 = xf * (chest[0] as Vector3)
		var r: float = chest[1] * size
		if r < TreeModels.BENDS * size:
			continue
		# A ray at the bark.
		var side := Vector3.FORWARD.rotated(Vector3.UP, _n * 1.3)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid + side * (r + 0.5), mid, 1, [player.get_rid()]))
		_note("trunk where it is drawn", not hit.is_empty() and absf((hit.position as Vector3).distance_to(mid) - r) < 0.03 + r * 0.15, "%s %s" % [name_, hit.get("position", mid) - mid])
		# The same worked out as for trees far away: hide it from the list for a moment.
		var shown: MeshInstance3D = streamer.trees._shown[key]
		streamer.trees._shown.erase(key)
		var eye := get_viewport().get_camera_3d().global_position
		var far := NearTrees._stands(key[0].position + (w.at[key[1]] as Vector3), eye, size) * (chest[0] as Vector3)
		hit = streamer.trees.trunk_hit(far + side * 4.0, far - side * 4.0)
		_note("far trunk stops bullets", not hit.is_empty() and (hit.position as Vector3).distance_to(far) < 4.0, name_)
		hit = streamer.trees.trunk_hit(far + side * 4.0 + side.cross(Vector3.UP) * (r + 0.06), far - side * 4.0 + side.cross(Vector3.UP) * (r + 0.06))
		_note("a miss is a miss", hit.is_empty() or (hit.position as Vector3).distance_to(far) > 0.5, name_)
		streamer.trees._shown[key] = shown
		# Limbs, thick ones and twigs.
		if w.by_wall.has(key[1]):
			_note("trees by a wall (only the trunk)", true)
		else:
			for q in range(1, all.size()):
				var tube: Array = all[q]
				if tube.size() < 3 or (tube[0][0] as Vector3).y < 0.0:
					continue
				var a: Vector3 = xf * (tube[0][0] as Vector3).lerp(tube[1][0], 0.7)
				var ra: float = lerpf(tube[0][1], tube[1][1], 0.7)
				var across := ((tube[1][0] as Vector3) - (tube[0][0] as Vector3)).cross(Vector3.UP).normalized()
				across = (xf.basis * across).normalized()
				hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(a + across * (ra * size + 0.1), a, 1, [player.get_rid()]))
				if ra > TreeModels.BENDS * 1.1:
					_note("thick limbs solid", not hit.is_empty(), name_)
		# Walk at it.
		var ground := streamer.surface_at(streamer.to_world(mid + side * (r + 1.6)), mid.y + 1.5)
		if ground.is_empty():
			continue
		var from := mid + side * (r + 1.6)
		from.y = float(ground[0]) + 0.05
		if player.fits(from) and streamer.water_at(streamer.to_world(from)).is_empty():
			player.velocity = Vector3.ZERO
			player.global_position = from
			player.set_look(atan2(side.x, side.z), 0.0)
			player.auto_move = Vector2(0, -1)
			await _wait(1.2)
			player.auto_move = Vector2.ZERO
			var gap := Vector2(player.global_position.x - mid.x, player.global_position.z - mid.z).length()
			_note("walking stops at the trunk or slides past", gap > r + 0.2, "%s %.2f m from the middle, radius %.2f" % [name_, gap, r])
			_note("still standing upright", player.stoop < 0.02, name_)
		if _n % 4 == 0:
			# Put right into it: they get out by themselves.
			player.velocity = Vector3.ZERO
			player.global_position = Vector3(mid.x + 0.05, from.y, mid.z)
			await _wait(0.8)
			var way := Vector2(player.global_position.x - mid.x, player.global_position.z - mid.z).length()
			player.auto_move = Vector2(0, -1)
			await _wait(0.8)
			player.auto_move = Vector2.ZERO
			var then := Vector2(player.global_position.x - mid.x, player.global_position.z - mid.z).length()
			_note("gets out of a trunk", maxf(way, then) > r + 0.2, "%s %.2f then %.2f, radius %.2f" % [name_, way, then, r])
		await _wait(0.1)
	await _ram(player, streamer)
	for what: String in _tally:
		print("%s %s: %d of %d%s" % ["ok " if _tally[what][1] == 0 else "BAD", what, _tally[what][0], _tally[what][0] + _tally[what][1],
			"" if _tally[what][1] == 0 else "  " + ", ".join(_tally[what][2])])


## Full speed into trunks.
func _ram(player: Player, streamer: WorldStreamer) -> void:
	var atv: ATV = main.atv
	if atv == null:
		print("  no ATV here")
		return
	var tried := 0
	for t: Array in _near(player.global_position):
		if tried >= 5 or not is_instance_valid(t[0]):
			break
		var trunk: Vector3 = t[0].global_position
		var r := 0.0
		for k: Vector2i in streamer._loaded:
			if streamer._loaded[k].node == t[1][0]:
				r = TreeModels.trunk_at(TreeModels.limb(streamer._loaded[k].woods.model[t[1][1]]), 0.6)[1]
		if r < 0.08:
			continue
		for q in 8:
			var side := Vector3.FORWARD.rotated(Vector3.UP, q * TAU / 8.0)
			var from := trunk + side * 5.0
			var g := streamer.surface_at(streamer.to_world(from), INF)
			if g.is_empty() or absf(float(g[0]) - trunk.y) > 0.8:
				continue
			from.y = float(g[0]) + 0.7
			var clear := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.3, 0.6, 5.4)
			clear.shape = box
			clear.transform = Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)), trunk + side * 3.6 + Vector3.UP * 0.9)
			clear.exclude = [player.get_rid(), atv.get_rid()]
			if not player.get_world_3d().direct_space_state.intersect_shape(clear, 1).is_empty():
				continue
			tried += 1
			player.global_position = from + Vector3.UP * 3.0
			atv.place(streamer.to_world(from), atan2(side.x, side.z))
			atv.freeze = false
			await _wait(0.2)
			atv.linear_velocity = -side * 20.0
			var closest := INF
			var past := false
			var fastest := 0.0
			for _f in 90:
				await get_tree().physics_frame
				var d := atv.global_position - trunk
				closest = minf(closest, Vector2(d.x, d.z).length())
				past = past or (d.dot(side) < -r - 0.8 and absf(d.dot(side.cross(Vector3.UP))) < 0.3)
				fastest = maxf(fastest, atv.linear_velocity.length() if _f > 20 else 0.0)
			_note("ATV at 45 mph doesn't go through a trunk", not past, "radius %.2f, closest %.2f" % [r, closest])
			_note("and isn't flung away", fastest < 25.0, "%.0f m/s" % fastest)
			break
