class_name PerformanceTest
extends Node
## Automated check of the Performance page and of what its sliders do.
##   godot --headless --fixed-fps 60 -- --perf=1 [--at=LON,LAT]
##   godot --headless -- --perf=cost [--at=LON,LAT] [--set_render=10]     how long the distant land takes and how much memory
##   godot --headless -- --perf=readout                                   what each frame is spent on (PerformanceReadout)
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
	if args.has("path"):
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
	screen.open(CharacterScreen.THINGS)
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
