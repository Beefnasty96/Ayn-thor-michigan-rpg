class_name PerformanceTest
extends Node
## Automated check of the Performance page and of what its sliders do.
##   godot --headless --fixed-fps 60 -- --perf=1 [--at=LON,LAT]
##   godot --headless -- --perf=cost [--at=LON,LAT] [--set_render=10]     how long the distant land takes and how much memory
##   godot --headless -- --perf=readout                                   what each frame is spent on (PerformanceReadout)
##   godot --headless --fixed-fps 20 -- --perf=crowd --at=LON,LAT [--count=400] [--yaw=DEG] [--strain=1]      what a crowd costs, with --shot what is drawn,
##                                                                                              with --draw=1 --frames=12 (and a picture) also what drawing takes the processor
##   godot -- --perf=views --shot=out.png                                 the page (and with --set_readout=2 the readout)

var main: Node3D
var player: Player
var world: WorldStreamer
var settings: PerformanceSettings
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	settings = main.performance
	player.set_flying(true)
	if args.perf == "drive":
		await _drive(args)
	elif args.perf == "hitch":
		await _hitch(args)
	elif args.perf == "handover":
		await _handover(args)
	elif args.perf == "pace":
		_pace()
	elif args.perf == "rooms":
		await _rooms()
	elif args.perf == "crowd":
		await _crowd(args)
	elif args.has("path"):
		await _views(args.path)
	elif args.perf == "readout":
		await _readout()
	elif args.perf == "cost":
		await _cost()
	else:
		await _play()
	get_tree().quit(1 if _failed else 0)


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST performance %s: %s" % ["ok" if ok else "FAILED", what])


## The insides of buildings come into the world in pieces (WorldStreamer._collect_interiors()). All pieces of one together must be exactly
## what it was made of in one piece, each of them small, nothing that only helped may be left, and one stands in there.
func _rooms() -> void:
	await _settle()
	world.update_interiors_now()
	var began := Time.get_ticks_msec()
	while (world.interiors_pending() > 0 or world._interiors.is_empty()) and Time.get_ticks_msec() - began < 120000:
		await get_tree().process_frame
	var seen := 0
	var cut := 0
	var wrong := 0
	var largest := 0
	var left := 0
	var faces := 0
	for key: String in world._interiors:
		var it: Dictionary = world._interiors[key]
		if it.node == null or not is_instance_valid(it.node):
			continue
		var bodies: Array = (it.node as Node).get_children().filter(func(c: Node) -> bool: return c is StaticBody3D)
		left += bodies.filter(func(b: StaticBody3D) -> bool: return b.collision_layer == 0).size()
		if bodies.is_empty():
			continue
		seen += 1
		var body: StaticBody3D = bodies[0]
		var have := PackedVector3Array()
		for cs: CollisionShape3D in body.get_children():
			var f := (cs.shape as ConcavePolygonShape3D).get_faces()
			if body.get_child_count() > 1:
				largest = maxi(largest, f.size() / 3)
			have.append_array(f)
		cut += int(body.get_child_count() > 1)
		faces += have.size() / 3
		var r := InteriorBuilder.build(world.building_of(it.k, it.bi), world._loaded[it.k].data, world.door_of(it.k, it.bi))
		var want: PackedVector3Array = (r.shape as ConcavePolygonShape3D).get_faces() if not r.is_empty() else PackedVector3Array()
		if _keys(have) != _keys(want):
			wrong += 1
			print("ROOMS %s: %d faces in %d pieces, %d in one" % [key, have.size() / 3, body.get_child_count(), want.size() / 3])
	_say("the insides of %d buildings are there with %d faces, %d of them in pieces of at most %d faces" % [seen, faces, cut, largest], seen > 0 and cut > 0 and largest <= FenceKit.FINE)
	_say("their pieces together are what they were made of in one: %d differ" % wrong, wrong == 0)
	_say("nothing is left of what only made them known to the physics engine: %d" % left, left == 0)
	player.set_flying(false)
	player.velocity = Vector3.ZERO
	await _wait(1.5)
	var from := player.global_position + Vector3.UP * 0.5
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1, [player.get_rid()]))
	var on: Node = hit.get("collider")
	_say("the player stands on %s" % [on.get_parent().name if on != null else &"nothing"], player.is_on_floor() and on != null)


static func _keys(faces: PackedVector3Array) -> PackedInt64Array:
	var out := PackedInt64Array()
	out.resize(faces.size() / 3)
	for i in out.size():
		out[i] = hash([faces[i * 3], faces[i * 3 + 1], faces[i * 3 + 2]])
	out.sort()
	return out


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(b: JoyButton, hold := 0.05) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold if down else 0.1)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await _wait(0.05)


func _settle() -> void:
	await _wait(0.6)
	var c := world.tile_of(world.to_world(player.global_position))
	var t := Time.get_ticks_msec()
	while world.catalog.status(c) in [MapCatalog.NEED_PACK, MapCatalog.NONE] or not world.catalog.far_packs.is_empty() or not world.catalog._queue.is_empty() or not world.catalog.download_progress().is_empty():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > 180000:
			_say("map packs", false)
			break
	while world.pending_count() > 0 or world.distant.busy():
		await get_tree().process_frame
	await _wait(0.6)


func _open_page() -> void:
	main.survivor.screen.open(CharacterScreen.PERFORMANCE)
	await _wait(0.2)


func _farthest() -> float:
	var here := world.to_world(player.global_position)
	var most := 0.0
	for k: Vector2i in world._loaded.keys() + world.distant._tiles.keys():
		most = maxf(most, WorldStreamer.away(k, here))
	return most


func _play() -> void:
	await _settle()
	var before := world._loaded.keys()
	_say("defaults: fog %.0f to %.0f m, sight %.0f m, %d tiles, none distant" % [main._env.fog_depth_begin, main._env.fog_depth_end, player.camera.far, before.size()],
		main._env.fog_depth_begin == 900.0 and main._env.fog_depth_end == 3200.0 and player.camera.far == 6000.0 and world.distant.count() == 0
		and world.near == 1000.0 and world.tree_view == 900.0 and world.small == 1.0)
	var screen: CharacterScreen = main.survivor.screen
	screen.open(CharacterScreen.GUNS)
	await _wait(0.1)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	if screen.page == CharacterScreen.CLOTHES:           # (is left out while one flies)
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_say("R1 leads to the page", screen.page == CharacterScreen.PERFORMANCE and screen.performance_page.visible)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("one notch right: %.2f miles" % settings.values.render, is_equal_approx(settings.values.render, 2.25))
	await _press(JOY_BUTTON_X)
	_say("X: back to default", settings.is_default("render"))
	await _press(JOY_BUTTON_DPAD_RIGHT, 4.0)
	_say("held right: %.2f miles" % settings.values.render, is_equal_approx(settings.values.render, 10.0))
	var t := Time.get_ticks_msec()
	await _settle()
	_say("10 miles: land up to %.1f miles, %d distant tiles after %.0f s, fog ends at %.0f m" % [_farthest() / 1609.344, world.distant.count(), (Time.get_ticks_msec() - t) * 0.001, main._env.fog_depth_end],
		world.distant.count() > 0 and player.camera.far > 16093.0)
	var twice := world.distant._tiles.keys().filter(func(k): return world.is_loaded(k) and world.distant._tiles[k].node != null and world.distant._tiles[k].node.visible)
	_say("no tile is drawn twice", twice.is_empty())
	# Over the map: the distant land goes along with the origin.
	screen.close()
	player.global_position += Vector3(2600.0, 300.0, 0)
	await _settle()
	var off := 0.0
	for k: Vector2i in world.distant._tiles:
		var node: Node3D = world.distant._tiles[k].node
		if node != null:
			off = maxf(off, node.position.distance_to(world.to_scene(Vector2(k.x * 1000.0, (k.y + 1) * 1000.0), 0.0)))
	_say("the distant land moves with the origin", off < 0.01)
	await _open_page()
	# A finger on the slider.
	var slider: PerformancePage.Track = screen.performance_page._lines.render[2]
	var y := slider.global_position.y + 20.0
	await _touch(Vector2(slider.global_position.x + slider.x_of(0.0), y), true)
	await _touch(Vector2.ZERO, false)
	_say("a finger at its left end: %.2f miles" % settings.values.render, is_equal_approx(settings.values.render, 0.25))
	await _settle()
	var here := world.to_world(player.global_position)
	_say("a quarter mile: %d tiles, no distant ones, ground here in full: %s, fog %.0f to %.0f m" % [world.loaded_count(), world.has_surface(here), main._env.fog_depth_begin, main._env.fog_depth_end],
		world.loaded_count() < before.size() and world.distant.count() == 0 and world.has_surface(here) and main._env.fog_depth_begin < main._env.fog_depth_end)
	await _touch(Vector2(slider.global_position.x + slider.x_of(slider.default) + 6.0, y), true)
	await _touch(Vector2.ZERO, false)
	_say("it catches at the default", settings.is_default("render"))
	await _settle()
	# Trees and small things, those that are there and new ones.
	settings.put("trees", 0.2)
	settings.put("small", 0.7)
	await _wait(0.2)
	var signs := world.find_children("StreetSigns*", "MeshInstance3D", true, false)
	var trees := get_tree().get_nodes_in_group("tree_pictures").filter(func(n): return n is MultiMeshInstance3D and n.visibility_range_begin == 0.0)
	_say("%d pieces with trees up to %.0f m, %d with signs up to %.0f m" % [trees.size(), trees[0].visibility_range_end if not trees.is_empty() else 0.0, signs.size(), signs[0].visibility_range_end if not signs.is_empty() else 0.0],
		trees.all(func(n): return absf(n.visibility_range_end - 0.2 * 1609.344) < 1.0) and signs.all(func(n): return absf(n.visibility_range_end - 0.7 * 1609.344) < 1.0))
	settings.put("small", PerformanceSettings.LIST.small.default)
	_say("signs back as they were", signs.all(func(n): return not is_instance_valid(n) or absf(n.visibility_range_end - 600.0) < 0.01))
	settings.put("resolution", 0.5)
	_say("resolution", is_equal_approx(get_viewport().scaling_3d_scale, 0.5))
	# To the disk and back, without touching what somebody chose.
	var was := FileAccess.get_file_as_string(PerformanceSettings.FILE) if FileAccess.file_exists(PerformanceSettings.FILE) else ""
	settings._keep = true
	settings.save()
	var other := PerformanceSettings.new()
	other.begin(true)
	_say("kept on the disk", PerformanceSettings.LIST.keys().all(func(id): return is_equal_approx(other.values[id], settings.values[id])))
	if was == "":
		DirAccess.remove_absolute(PerformanceSettings.FILE)
	else:
		FileAccess.open(PerformanceSettings.FILE, FileAccess.WRITE).store_string(was)


func _cost() -> void:
	await _settle()
	var here := world.to_world(player.global_position)
	var ram := OS.get_static_memory_usage()
	for coarse: bool in [false, true]:
		var n := 0
		var points := 0
		var most := 0
		var t := Time.get_ticks_usec()
		for j in range(-4, 5):
			for i in range(-4, 5):
				var mesh := DistantLand.build(world.catalog, world.tile_of(here) + Vector2i(i, j), coarse)
				if mesh != null:
					n += 1
					points += mesh.surface_get_array_len(0)
					most = maxi(most, mesh.surface_get_array_len(0))
		print("COST coarse=%s: %d tiles, %.1f ms each, %d points each, at most %d" % [coarse, n, (Time.get_ticks_usec() - t) * 0.001 / maxi(n, 1), points / maxi(n, 1), most])
	var total := 0
	for k: Vector2i in world.distant._tiles:
		if world.distant._tiles[k].node != null:
			total += world.distant._tiles[k].node.mesh.surface_get_array_len(0)
	print("COST %d distant tiles, %d points, about %.0f MB; %d own tiles; %.0f MB of memory in all" % [world.distant.count(), total, total * 26.0 / 1048576.0, world.loaded_count(), ram / 1048576.0])


func _views(path: String) -> void:
	await _settle()
	if main.readout.mode != PerformanceReadout.OFF:      # --set_readout=1 or 2: also over the world
		player.set_flying(false)
		await _wait(6.0)
		get_viewport().get_texture().get_image().save_png(path.get_basename() + "_readout.png")
		main.survivor.screen.performance_page.picked = settings.values.keys().find("readout")
	await _open_page()
	await _wait(1.0)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)


## The readout: does it account for the frame, does it name who is to blame, does it go away again.
func _readout() -> void:
	await _settle()
	var r: PerformanceReadout = main.readout
	var nodes := main.get_child_count()
	_say("off at first, no probes", r.mode == PerformanceReadout.OFF and r._probes.is_empty() and main.hud.visible)
	settings.put("readout", 2.0)
	await _wait(3.5)
	_say("full: %d probes, %d seconds noted, the other text is gone" % [r._probes.size(), r.history.size()], r._probes.size() > 15 and r.history.size() >= 2 and not main.hud.visible)
	var s: Dictionary = r.history.back()
	_say("the parts fit into the frame: %.2f of %.2f ms" % [s.work, s.ms], s.work > 0.0 and s.work <= s.ms * 1.02)
	# Somebody who takes 20 ms in every frame, and once 120.
	var slow := Culprit.new()
	slow.name = "SlowThing"
	settings.put("readout", 0.0)
	await _wait(0.1)
	_say("off again: nothing left behind", main.get_child_count() == nodes and main.hud.visible and r._probes.is_empty())
	main.add_child(slow)
	settings.put("readout", 2.0)
	await _wait(2.5)
	s = r.history.back()
	_say("a part that takes 20 ms: %.1f ms, held back by %s" % [s.parts.get("Slow Thing", 0.0), r.limit], absf(s.parts.get("Slow Thing", 0.0) - 20.0) < 3.0 and r.limit.ends_with("Slow Thing"))
	slow.once = 120
	await _wait(1.5)
	_say("a stutter is written down: %s" % (r.stutters.back() if not r.stutters.is_empty() else "none"), not r.stutters.is_empty() and r.stutters.any(func(t): return t.contains("Slow Thing 1")))
	slow.free()
	await _wait(2.5)
	_say("whoever is gone costs nothing", r.history.back().parts.get("Slow Thing", 0.0) < 0.05)
	for c: Array in [[16.7, 9.0, 5.0, 8.33, "the graphics chip"], [16.7, 5.0, 9.0, 8.33, "the processor, most of all: x"], [8.4, 5.0, 3.0, 8.33, "nothing, it is as fast as the screen"],
			[40.0, 5.0, 5.0, 8.33, "waiting (neither chip nor processor is busy)"], [33.0, 0.0, 6.0, 8.33, "probably the graphics chip (it doesn't tell its time)"]]:
		_say("frame %.1f, chip %.1f, processor %.1f: %s" % [c[0], c[1], c[2], c[4]], PerformanceReadout.limit_of(c[0], c[1], c[2], c[3], "x") == c[4])
	await _open_page()
	await _press(JOY_BUTTON_Y)
	_say("Y copies the report", main.survivor.screen.performance_page._does.text.begins_with("Copied"))
	main.survivor.screen.close()
	print(r.report())


class Culprit extends Node:
	var once := 0
	func _process(_delta: float) -> void:
		OS.delay_msec(maxi(20, once))
		once = 0


## What makes single frames long: plays through what a player does first (a crowd, a hole in the shirt, a shot, the other weapons, the
## flashlight, into a building, the menus) and says in which frames the graphics chip had to build something new for a picture.
##   godot --resolution 256x144 -- --perf=hitch --at=LON,LAT [--inside=LON,LAT]       (with a picture, or nothing is built)
func _hitch(args: Dictionary) -> void:
	player.set_flying(false)
	player.health.safe = true
	await _settle()
	var watch := CompileWatch.new()
	add_child(watch)
	var step := func(what: String, seconds: float) -> void:
		watch.during = what
		await _wait(seconds)
	await step.call("standing there", 4.0)
	main.horde.add(60)
	await step.call("zombies come", 6.0)
	for part: String in ["chest", "belly", "arm_l"]:
		for id: String in ClothesCare.layers(player.body.outfit):
			player.care.hole(id, part)
	main.survivor.show_clothes(true)
	await step.call("holes in the clothes", 3.0)
	var z: ZombieShow = get_tree().get_nodes_in_group("zombies")[0]
	z.actor.show_wounds([Vector4(0.5, 0.5, 0.02, 1.0)] as Array[Vector4])
	await step.call("a zombie is hit", 2.0)
	player.gun.shoot()
	await step.call("a shot", 2.0)
	for _i in 5:
		player.next_weapon()
		await step.call("the next weapon", 1.5)
	Input.action_press("flashlight")
	await get_tree().process_frame
	Input.action_release("flashlight")
	await step.call("flashlight", 2.0)
	for page: int in [CharacterScreen.HEALTH, CharacterScreen.SKILLS, CharacterScreen.THINGS, CharacterScreen.GUNS, CharacterScreen.CLOTHES, CharacterScreen.PERFORMANCE]:
		main.survivor.screen.open(page)
		await step.call("START page %d" % page, 1.2)
	main.survivor.screen.close()
	await step.call("back in the game", 2.0)
	if args.has("inside"):
		var ll: PackedStringArray = args.inside.split(",")
		var w: Vector2 = main._lonlat_to_world(Vector2(float(ll[0]), float(ll[1])))
		player.global_position = world.to_scene(w, world.height_at(w) + 0.6)
		await step.call("into a building", 8.0)
	print("HITCH done: %d frames in which something was built, %d of them long" % [watch.built, watch.long])


## Prints the frames in which the graphics chip's programs (pipelines) were built, and how long handing over to it took then.
class CompileWatch extends Node:
	var during := ""
	var built := 0
	var long := 0
	var _was := PackedInt32Array()

	func _process(_delta: float) -> void:
		var now := PerformanceReadout.compiles()
		var view := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(view, true)
		var ms := RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		if not _was.is_empty() and now != _was:
			built += 1
			long += int(ms > 12.0)
			var d := PackedStringArray()
			for i in now.size():
				if now[i] != _was[i]:
					d.append("%s +%d" % [PerformanceReadout.COMPILED[i], now[i] - _was[i]])
			print("HITCH %-22s %5.1f ms handing over   %s" % [during, ms, ", ".join(d)])
		elif ms > 12.0:
			print("HITCH %-22s %5.1f ms handing over" % [during, ms])
		_was = now


## FramePace, with frames made up: godot --headless -- --perf=pace
func _pace() -> void:
	var p := FramePace.new()
	var was := Engine.max_fps
	var play := func(ms: float, seconds: float) -> void:
		var t := 0.0
		while t < seconds:
			var frame := maxf(ms * 0.001, 1.0 / Engine.max_fps)
			p.note(ms, frame)
			t += frame
	p._go(FramePace.STEADY)
	play.call(20.0, 30.0)
	_say("a frame of 20 ms stays at an even 30", Engine.max_fps == 30 and FramePace.strain == 0.0)
	play.call(9.0, 7.0)
	_say("9 ms go up to 60", Engine.max_fps == 60)
	play.call(19.0, 1.5)
	_say("19 ms go back to 30", Engine.max_fps == 30)
	play.call(9.0, 7.0)
	_say("after a try that failed it waits longer", Engine.max_fps == 30)
	play.call(9.0, 6.0)
	_say("and then tries again", Engine.max_fps == 60)
	play.call(32.0, 4.0)
	_say("32 ms: never below 30, and what is far away gets less", Engine.max_fps == 30 and FramePace.strain == 1.0)
	play.call(15.0, 10.0)
	_say("that ends when there is room again", FramePace.strain == 0.0)
	p.free()
	Engine.max_fps = was


## A crowd around the player, as in Chris's pictures from the Thor (20 frames per second in Lansing): what it costs.
## --fixed-fps 20 makes three physics steps in every frame, as there. With --shot also what is drawn, group by group.
## Along a line through a town, with the clock on the wall (tiles are built in the background, so --fixed-fps would lie): what makes single
## frames long? --kmh=, --seconds=, --way= degrees from north.
func _drive(args: Dictionary) -> void:
	player.health.safe = true
	settings.put("zombies", float(args.get("count", "200")))
	Engine.max_fps = 30
	await _settle()
	settings.put("readout", 2.0)
	await _wait(3.0)
	var r: PerformanceReadout = main.readout
	r.stutters.clear()
	r.history.clear()
	var from := world.to_world(player.global_position)
	var way := Vector2.from_angle(PI / 2.0 - deg_to_rad(float(args.get("way", "0"))))
	var fast := float(args.get("kmh", "60")) / 3.6
	var most := float(args.get("seconds", "50"))
	var began := Time.get_ticks_msec()
	var seen := {}
	var frames := []
	while Time.get_ticks_msec() - began < most * 1000.0:
		var w := from + way * fast * (Time.get_ticks_msec() - began) * 0.001
		var g := world.surface_at(w, INF)
		if not g.is_empty():
			player.global_position = world.to_scene(w, float(g[0]) + 0.6)
		var usec := Time.get_ticks_usec()
		await get_tree().process_frame
		frames.append((Time.get_ticks_usec() - usec) * 0.001)
		if args.has("why"):                  # what went before a long step of the physics engine
			_before.append("%s  %s" % [r.last_steps, r.last_parts])
			if int(r.last_parts.get(PerformanceReadout.PHYSICS, 0)) > 3500:
				print("WHY frame %d: physics %.1f ms\n  %s" % [frames.size(), r.last_parts[PerformanceReadout.PHYSICS] * 0.001, "\n  ".join(_before.slice(-4))])
		for what: String in r.last_steps:
			if not seen.has(what):
				seen[what] = [0, 0.0, 0.0]
			var ms: float = r.last_steps[what] * 0.001
			seen[what] = [seen[what][0] + 1, seen[what][1] + ms, maxf(seen[what][2], ms)]
	frames.sort()
	print("DRIVE %d frames, the slowest %.0f ms, one in a hundred over %.0f, over 40 ms: %d, over 60 ms: %d" % [frames.size(), frames[-1], frames[int(frames.size() * 0.99)],
		frames.filter(func(f): return f > 40.0).size(), frames.filter(func(f): return f > 60.0).size()])
	var most_of := {}
	for s: Dictionary in r.history:
		for p: String in s.most:
			most_of[p] = maxf(most_of.get(p, 0.0), s.most[p])
	var names := most_of.keys()
	names.sort_custom(func(a, b): return most_of[a] > most_of[b])
	for p: String in names.slice(0, 10):
		print("DRIVE   at most %.0f ms  %s" % [most_of[p], p])
	names = seen.keys()
	names.sort_custom(func(a, b): return seen[a][2] > seen[b][2])
	for p: String in names:
		print("DRIVE   step: %s: %d times over 1 ms, %.1f ms on average, %.0f at most" % [p, seen[p][0], seen[p][1] / seen[p][0], seen[p][2]])
	for s in r.stutters:
		print("DRIVE    ", s)
	_costs(frames.size())


## What single lines cost in each frame, if tools/time_lines.py put its clocks into the scripts (it says how).
var _before: Array[String] = []


func _costs(frames: int) -> void:
	var names := PerformanceReadout.costs.keys()
	names.sort_custom(func(a, b): return PerformanceReadout.costs[a] > PerformanceReadout.costs[b])
	for k: String in names.slice(0, 70):
		print("COST %7.1f us  %s" % [PerformanceReadout.costs[k] / float(maxi(frames, 1)), k])
	names = PerformanceReadout.most.keys()
	names.sort_custom(func(a, b): return PerformanceReadout.most[a] > PerformanceReadout.most[b])
	for k: String in names.slice(0, 40):
		if PerformanceReadout.most[k] >= 1000:
			print("MOST %7.1f ms at once  %s" % [PerformanceReadout.most[k] * 0.001, k])


func _crowd(args: Dictionary) -> void:
	player.set_flying(false)
	player.health.safe = true
	settings.put("zombies", float(args.get("count", "400")))
	main.residents.away = true           # these come at once, the residents when their clothes are sewn
	var drawn: bool = args.has("path")
	RenderingServer.render_loop_enabled = not (drawn or args.has("draw"))      # (nobody sees these frames)
	await _settle()
	main.horde.add(int(settings.values.zombies))
	while main.horde.asked > 0:
		await get_tree().process_frame
	player.set_look(-deg_to_rad(float(args.get("yaw", "0"))), 0.0)
	get_tree().call_group("ears", "hear", player.global_position, 0.6)      # they come
	for _f in 60:
		await get_tree().process_frame
	settings.put("readout", 2.0)
	if args.has("draw"):                # with what it costs to hand over to the chip
		RenderingServer.render_loop_enabled = true
	await _wait(0.1)
	var r: PerformanceReadout = main.readout
	FramePace.strain = float(args.get("strain", "0"))       # 1: as when 30 frames a second get tight
	await _wait(0.5)
	var from := Engine.get_process_frames()
	r._clear()
	r.history.clear()
	PerformanceReadout.costs.clear()
	while Engine.get_process_frames() - from < int(args.get("frames", "200")):
		await get_tree().process_frame
	_costs(Engine.get_process_frames() - from)
	if r.history.is_empty():
		r._close_second()
	var parts := {}
	var work := 0.0
	for s: Dictionary in r.history:
		work += s.work / r.history.size()
		for p: String in s.parts:
			parts[p] = float(parts.get(p, 0.0)) + s.parts[p] / r.history.size()
	var names := parts.keys()
	names.sort_custom(func(a, b): return parts[a] > parts[b])
	var states := [0, 0, 0, 0, 0]
	for m: ZombieMind in main.crowd.minds:
		states[m.state] += 1
	print("CROWD %d zombies (idle, wander, seek, hunt, thump: %s), %.2f ms of work a frame" % [main.crowd.minds.size(), states, work])
	for p: String in names.slice(0, int(args.get("parts", "14"))):
		var each: Array = r.history.map(func(s: Dictionary) -> float: return snappedf(float(s.parts.get(p, 0.0)), 0.01))
		each.sort()
		print("CROWD   %.2f ms  %s%s" % [parts[p], p, "  (least %.2f, middle %.2f of %d)" % [each[0], each[each.size() / 2], each.size()] if each.size() > 2 else ""])
	if drawn:
		await _drawn(args.path)




## What handing the picture over to the chip takes the processor, and how much less without each kind of thing (taken out of the
## world altogether, as if it weren't there).   godot --resolution 256x144 --fixed-fps 30 -- --perf=handover --at=LON,LAT [--count=200]
func _handover(args: Dictionary) -> void:
	player.set_flying(false)
	player.health.safe = true
	settings.put("zombies", float(args.get("count", "200")))
	main.residents.away = true
	RenderingServer.render_loop_enabled = false
	await _settle()
	main.horde.add(int(settings.values.zombies))
	while main.horde.asked > 0:
		await get_tree().process_frame
	player.set_look(-deg_to_rad(float(args.get("yaw", "0"))), 0.0)
	RenderingServer.render_loop_enabled = true
	await _wait(1.5)
	get_tree().paused = true
	var groups := {}
	var ranged := 0
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		ranged += int(g.visibility_range_end > 0.0)
		var top: Node = g
		while top.get_parent() != main:
			top = top.get_parent()
		var n := "Zombies" if top is ZombieShow else g.get_class() if top == world else str(top.name).rstrip("0123456789")
		if top == world and g is MultiMeshInstance3D and (g.is_in_group("trees") or g.name.begins_with("Doors") or g.name.begins_with("Fences")):
			n = str(g.name).rstrip("0123456789")
		groups.get_or_add(n, []).append(g)
	var v := get_viewport().get_viewport_rid()
	var measure := func() -> Array:
		for _f in 4:
			await get_tree().process_frame
		var least := INF
		for _f in 24:
			await get_tree().process_frame
			least = minf(least, RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu())
		return [least, RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
			RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			+ RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
	RenderingServer.viewport_set_measure_render_time(v, true)
	var all: Array = await measure.call()
	print("HANDOVER all: %.2f ms, %d things in the picture of %d in the world (%d with a distance), %d calls" % [all[0], all[1], groups.values().reduce(func(sum, l): return sum + l.size(), 0), ranged, all[2]])
	var names := groups.keys()
	names.sort_custom(func(a, b): return groups[a].size() > groups[b].size())
	for n: String in names:
		if groups[n].size() < 30:
			continue
		for g: GeometryInstance3D in groups[n]:
			g.visible = false
		var less: Array = await measure.call()
		for g: GeometryInstance3D in groups[n]:
			g.visible = true
		print("HANDOVER %-24s %5d things: %.2f ms less, %4d fewer in the picture, %4d fewer calls" % [n, groups[n].size(), all[0] - less[0], all[1] - less[1], all[2] - less[2]])
	var again: Array = await measure.call()
	print("HANDOVER all again: %.2f ms" % again[0])
	# Which calls are whose: by name, in the picture and in the sun's shadow.
	var kinds := {}
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var top: Node = g
		while top.get_parent() != main:
			top = top.get_parent()
		var k := "Zombies" if top is ZombieShow else (str(top.name).rstrip("0123456789") + "/" if top != world else "") + str(g.name).lstrip("@").rstrip("0123456789").trim_suffix("@")
		kinds.get_or_add(k, []).append(g)
	var count := func() -> Array:
		for _f in 3:
			await get_tree().process_frame
		return [RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	var whole: Array = await count.call()
	print("CALLS all: %d in the picture, %d in the shadow; triangles %d and %d" % whole)
	var lines := []
	for k: String in kinds:
		for g: GeometryInstance3D in kinds[k]:
			g.visible = false
		var c: Array = await count.call()
		for g: GeometryInstance3D in kinds[k]:
			g.visible = true
		if whole[0] - c[0] + whole[1] - c[1] > 0:
			lines.append([whole[0] - c[0] + whole[1] - c[1], "CALLS %4d picture %4d shadow, triangles %7d %7d  %s (%d)" % [whole[0] - c[0], whole[1] - c[1], whole[2] - c[2], whole[3] - c[3], k, kinds[k].size()]])
	lines.sort_custom(func(a, b): return a[0] > b[0])
	for l: Array in lines:
		print(l[1])
	var setup := INF
	for _f in 20:
		await get_tree().process_frame
		setup = minf(setup, RenderingServer.get_frame_setup_time_cpu())
	print("HANDOVER of that before any picture (skins, particles, what changed): %.2f ms" % setup)
	var cam := get_viewport().get_camera_3d()
	var suns := main.find_children("*", "DirectionalLight3D", true, false)
	for s: DirectionalLight3D in suns:
		print("HANDOVER sun %s shadow %s, reaches %.0f m, mode %d, visible %s" % [s.name, s.shadow_enabled, s.directional_shadow_max_distance, s.directional_shadow_mode, s.is_visible_in_tree()])
	var lit: Array = suns.filter(func(s: DirectionalLight3D) -> bool: return s.shadow_enabled)
	for s: DirectionalLight3D in lit:
		s.shadow_enabled = false
	var t: Array = await measure.call()
	print("HANDOVER without the sun's shadow: %.2f ms less, %d fewer calls" % [again[0] - t[0], again[2] - t[2]])
	for s: DirectionalLight3D in lit:
		s.shadow_enabled = true
		s.directional_shadow_max_distance = FramePace.SHADE_TIGHT
	main.pace.sun = null
	t = await measure.call()
	print("HANDOVER with the sun's shadow reaching %.0f m: %.2f ms less, %d fewer calls" % [FramePace.SHADE_TIGHT, again[0] - t[0], again[2] - t[2]])
	for s: DirectionalLight3D in lit:
		s.directional_shadow_max_distance = FramePace.SHADE
	var lamps := main.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return not l is DirectionalLight3D and l.is_visible_in_tree())
	print("HANDOVER %d lamps, %d with shadow" % [lamps.size(), lamps.filter(func(l: Light3D) -> bool: return l.shadow_enabled).size()])
	var layers := main.find_children("*", "CanvasLayer", true, false).filter(func(l: CanvasLayer) -> bool: return l.visible)
	for l: CanvasLayer in layers:
		l.visible = false
	t = await measure.call()
	print("HANDOVER without screen text (%d layers): %.2f ms less" % [layers.size(), again[0] - t[0]])
	for l: CanvasLayer in layers:
		l.visible = true
	var mask := cam.cull_mask
	cam.cull_mask = 0
	t = await measure.call()
	print("HANDOVER with nothing of the world in the picture: %.2f ms left, %d calls" % [t[0], t[2]])
	cam.cull_mask = mask
	var env := cam.get_world_3d().environment if cam.environment == null else cam.environment
	if env != null:
		print("HANDOVER air: glow %s, fog %s, volumetric %s, ssao %s, tonemap %d, sky %s, adjust %s" % [env.glow_enabled, env.fog_enabled, env.volumetric_fog_enabled, env.ssao_enabled, env.tonemap_mode, env.background_mode, env.adjustment_enabled])
	print("HANDOVER viewport: msaa %d, scale %.2f, mode %d, hdr2d %s; sub viewports %d" % [get_viewport().msaa_3d, get_viewport().scaling_3d_scale, get_viewport().scaling_3d_mode, get_viewport().use_hdr_2d, main.find_children("*", "SubViewport", true, false).size()])
	get_tree().paused = false


func _count_drawn() -> Array:
	RenderingServer.render_loop_enabled = true
	for _f in 2:
		await get_tree().process_frame
	var v := get_viewport().get_viewport_rid()
	var out := []
	for what: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		out.append(RenderingServer.viewport_get_render_info(v, what, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		out.append(RenderingServer.viewport_get_render_info(v, what, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return out


## What is drawn, and how much less without one group of things.
func _drawn(path: String) -> void:
	settings.put("readout", 0.0)
	get_tree().paused = true
	get_window().mesh_lod_threshold *= get_window().size.x / 1920.0      # a small picture is quicker, and shows the same meshes this way
	var all: Array = await _count_drawn()
	get_viewport().get_texture().get_image().save_png(path)
	print("DRAWN all: %d triangles in %d calls, for shadows %d in %d" % all)
	var groups := {}
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var n := str(g.name).rstrip("0123456789")
		var top: Node = g
		while top.get_parent() != main:
			top = top.get_parent()
		if top is ZombieShow:
			n = "Zombies"
		elif top != world:
			n = str(top.name).rstrip("0123456789")
		elif g.is_in_group("tree_pictures"):
			n = "tree pictures"
		elif g.is_in_group("trees"):
			n = "tree models"
		elif g is MeshInstance3D and g.material_override in [world.assets.building_material, world.assets.building_far_material]:
			n = "Buildings far" if world._loaded.values().any(func(l): return l.node == g.get_parent() and l.lod == MapTileBuilder.LOD_FAR) else "Buildings"
		elif g is MeshInstance3D and g.material_override == world.assets.road_material:
			n = "Roads and the like"
		elif n.begins_with("@"):
			n = str(g.get_parent().name).rstrip("0123456789") + "/" + g.get_class()
		groups.get_or_add(n, []).append(g)
	for n: String in groups:
		var most := 0
		for g: GeometryInstance3D in groups[n]:
			var mesh: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
			if mesh is ArrayMesh:
				for s in mesh.get_surface_count():
					most += maxi(mesh.surface_get_array_index_len(s), mesh.surface_get_array_len(s)) / 3 * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)
		if most < 15000:
			continue
		for g: GeometryInstance3D in groups[n]:
			g.layers = 0
		var less: Array = await _count_drawn()
		for g: GeometryInstance3D in groups[n]:
			g.layers = 1
		if all[0] - less[0] + all[2] - less[2] > 15000 or all[1] - less[1] + all[3] - less[3] > 15:
			print("DRAWN %-28s %4d things: %8d triangles in %4d calls, for shadows %8d in %4d" % [n, groups[n].size(), all[0] - less[0], all[1] - less[1], all[2] - less[2], all[3] - less[3]])
	get_tree().paused = false
