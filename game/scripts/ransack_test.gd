class_name RansackTest
extends EntryTest
## Automated check of what others left of the world: how much is still on the shelves, the state of doors and windows, and a gun
## store that was locked up in time.
##   godot --headless --fixed-fps 60 -- --ransack=1 --sealed=1 --at=-85.6172,44.7633       pry open the steel shutter of a gun store
##   godot --headless --fixed-fps 60 -- --ransack=doors --at=...      doors and windows of the buildings around, as they are found
##   godot --headless -- --homes=scan --kind=weed --robbed=1          (HomeTest: everything can still be reached)
##   godot -- --ransack=views --sealed=1 --at=... --shot=out.png      pictures of the store, shut and open


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	openings = world.openings
	entry = main.entry
	player.set_flying(false)
	await _wait(1.0)
	while world.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.has("path"):
		main.hud.visible = false
		# Only the pictures are drawn (needs --fixed-fps, or the waits end too soon).
		RenderingServer.render_loop_enabled = false
	args_deep = float(args.get("deep", "0"))
	if args.has("kind"):
		await _tour(args.kind, args.path, int(args.get("count", "2")), int(args.get("skip", "0")))
	elif args.ransack == "doors":
		await _survey(int(args.get("count", "40")))
	else:
		await _store(args.get("path", "") if args.ransack == "views" else "")
	print("AUTOTEST ransack: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _survey(count: int) -> void:
	var seen := {}
	for e: Array in _around("").slice(0, count):
		if not await _visit(e[1], e[2]):
			continue
		var key := Openings.key_of(e[1], e[2])
		var it: Dictionary = world._interiors[key]
		var was: Dictionary = openings._known[key]
		var name_: String = ["sealed", "spared", "picked", "looted"][was.fate]
		var row: Dictionary = seen.get_or_add(name_, {"buildings": 0, "burst": 0, "unlocked": 0, "locked": 0, "broken windows": 0})
		row.buildings += 1
		row["broken windows"] += was.windows.size()
		for n in InteriorBuilder.all_doors(world.door_of(e[1], e[2])).size():
			row["burst" if openings.is_burst(key, n) else ("locked" if openings.is_locked(key, n) else "unlocked")] += 1
			_say("a door that was kicked in lets people through", not openings.is_burst(key, n) or it.door_shapes[n].disabled)
	for name_: String in seen:
		print("  %s: %s" % [name_, seen[name_]])
	_say("some buildings were looted", seen.has("looted") and int(seen.looted.burst) > 0)


var args_deep := 0.0


## The nearest buildings of a kind from outside, and what one sees who comes in.
func _tour(kind: String, path: String, count: int, skip: int) -> void:
	var n := 0
	for e: Array in _around(kind).slice(skip, skip + 30):
		if not await _visit(e[1], e[2]):
			continue
		var key := Openings.key_of(e[1], e[2])
		var d := world.door_of(e[1], e[2])
		var inward := Vector3(d.in.x, 0, d.in.y)
		var middle := entry._door_middle({"door": d, "k": e[1]})
		var file := path.replace(".png", "_%s%d" % [kind, n])
		print("  %s is %s" % [key, ["sealed", "spared", "picked", "looted"][openings._known[key].fate]])
		await _look(middle - inward * 9.0 + Vector3(inward.z, 0, -inward.x) * 3.0 + Vector3.UP * 0.6, middle, file + "_out.png")
		for q in 200:
			await get_tree().process_frame
			OS.delay_msec(3)
		await _look(middle + inward * 1.0 + Vector3.UP * 0.6, middle + inward * 9.0 - Vector3.UP * 0.3, file + "_in.png")
		await _look(middle + inward * 7.0 + Vector3.UP * 0.6, middle + inward * 9.0 + Vector3(inward.z, 0, -inward.x) * 5.0 - Vector3.UP * 0.5, file + "_in2.png")
		if args_deep > 0.0:
			await _look(middle + inward * args_deep + Vector3.UP * 0.6, middle + inward * (args_deep + 8.0) + Vector3(inward.z, 0, -inward.x) * 3.0 - Vector3.UP * 0.5, file + "_deep.png")
		for id: int in openings._known[key].windows:
			for wall: Dictionary in openings._walls(key):
				for bay in int(wall.w.n):
					var w := Openings.window_at(wall, Facade.MARGIN + (bay + 0.5) * float(wall.w.bw), 1.5)
					if not w.is_empty() and w.id == id:
						await _look(openings.place(w, 0.8, 1.9, -3.2), openings.place(w, 0.0, 1.4), file + "_window%d.png" % id)
		n += 1
		if n == count:
			return


func _store(shots: String) -> void:
	var at := []
	for e: Array in _around(""):
		if openings.is_store_sealed(Openings.key_of(e[1], e[2])):
			at = e
			break
	_say("found a store that was locked up", not at.is_empty())
	if at.is_empty() or not await _visit(at[1], at[2]):
		return
	var key := Openings.key_of(at[1], at[2])
	var d := world.door_of(at[1], at[2])
	var inward := Vector3(d.in.x, 0, d.in.y)
	var middle := entry._door_middle({"door": d, "k": at[1]})
	var out := middle - inward * 1.3
	var feet: Vector3 = openings._ray(out, out + Vector3.DOWN * 3.0, [player.get_rid()]).position
	var goods := {}
	for c: Dictionary in world._interiors[key].containers:
		for g: Dictionary in c.get("goods", []):
			goods[Ransack.wanted(g.k)] = int(goods.get(Ransack.wanted(g.k), 0)) + int(g.n)
	print("  goods in it, by how much others would have left: %s" % goods)
	var rooms: Array = world._interiors[key].homes.filter(func(h): return h.has("mcf"))
	_say("nobody took anything: every one of %d rooms is as it was" % rooms.size(), not rooms.is_empty() and rooms.all(func(h): return Ransack.of(h) == null))
	_say("%d rows and boxes of ammunition" % int(goods.get(Ransack.WANTED.ammo, 0)), int(goods.get(Ransack.WANTED.ammo, 0)) > 60)
	_say("everybody walks past: no way in by a window", openings.entry_window(key, 0).is_empty())
	if shots != "":
		await _look(middle - inward * 9.0 + Vector3.UP * 0.6, middle, shots.replace(".png", "_shut.png"))
		await _look(middle - inward * 3.4 + Vector3(inward.z, 0, -inward.x) * 1.6 + Vector3.UP * 0.4, middle, shots.replace(".png", "_near.png"))
	openings.burst(key, 0)
	_say("zombies can't break it down", not openings.is_open(key, 0) and not openings.is_burst(key, 0))
	var glass := 0
	for wall: Dictionary in openings._walls(key):
		for bay in int(wall.w.n):
			var axis := Facade.MARGIN + (bay + 0.5) * float(wall.w.bw)
			var w := Openings.window_at(wall, axis, 1.6)
			if not w.is_empty():
				glass += 1 if openings.pane_at(openings.place(w, 0.1, 1.6)).is_empty() else 100
	_say("%d windows behind steel stop bullets" % glass, glass < 100)
	await _stand(feet, middle)
	_say("it says \"%s\"" % main.prompt.text, main.prompt.text.ends_with("Steel shutter"))
	# Without a pry bar there is nothing to do.
	var had: Array = main.carry.list
	main.carry.list = had.filter(func(it): return it.id != "pry_bar")
	await _press(JOY_BUTTON_X)
	_say("without a pry bar: \"%s\"" % entry._message.text, not entry.is_open() and entry._message.text.contains("pry bar"))
	main.carry.list = had
	await _press(JOY_BUTTON_X)
	_say("with one: %s" % [entry.choices], entry.is_open() and entry.choices == ["pry"])
	await _press(JOY_BUTTON_A)
	await _wait(1.0)
	_say("the hands are full", not player.can_process() and player.pry_bar.out)
	await _press(JOY_BUTTON_B)
	await _wait(0.3)
	_say("B lets go", player.can_process() and openings.is_sealed(key, 0) and entry.busy.is_empty())
	var before := get_tree().get_nodes_in_group("zombies").size()
	var began := Time.get_ticks_msec()
	var time := 0.0
	var alarm := 0.0
	var rests := 0
	while openings.is_sealed(key, 0) and time < 240.0:
		if entry.busy.is_empty():
			if player.stamina.left < 40.0:
				rests += 1
			while player.stamina.left < 40.0 and time < 240.0:
				await _wait(0.5)
				time += 0.5
			await _choose("pry")
			time += 0.4
		await _wait(0.25)
		time += 0.25
		if alarm == 0.0 and not get_tree().get_nodes_in_group("alarms").is_empty():
			alarm = time
			if shots != "":
				var back := player.global_position
				await _look(middle - inward * 6.0 + Vector3(inward.z, 0, -inward.x) * 2.5 + Vector3.UP * 0.4, middle + Vector3.UP * 0.4, shots.replace(".png", "_alarm.png"))
				await _stand(back, middle)
	await _wait(1.5)
	var came := get_tree().get_nodes_in_group("zombies").size() - before
	print("  open after %.0f s with %d rests, the alarm went off after %.0f s, %d zombies came (%d ms)" % [time, rests, alarm, came, Time.get_ticks_msec() - began])
	_say("it takes a while and it gives way", not openings.is_sealed(key, 0) and time > 30.0)
	_say("the alarm calls zombies", alarm > 5.0 and came > 4)
	_say("the door is open", openings.is_open(key, 0) and (world._interiors[key].door_shapes[0] as CollisionShape3D).disabled)
	_say("the shutter is up", float((world._interiors[key].shutters[0] as Node3D).get_meta("roll")) > 0.99)
	if shots != "":
		await _look(middle - inward * 6.0 + Vector3.UP * 0.4, middle, shots.replace(".png", "_open.png"))
		await _look(middle + inward * 1.2 + Vector3.UP * 0.5, middle + inward * 8.0 + Vector3.UP * 0.1, shots.replace(".png", "_inside.png"))
		return
	player.auto_move = Vector2(0, -1)
	await _stand(feet, middle)
	await _wait(1.5)
	player.auto_move = Vector2.ZERO
	_say("one can walk in (%.1f m)" % (player.global_position - middle).dot(inward), (player.global_position - middle).dot(inward) > 0.5)
	# Kept, and found again.
	var kept: Dictionary = openings.pried.duplicate()
	openings.pried = {}
	_say("it was shut before", openings.is_sealed(key, 0))
	openings.pried = kept


func _look(eye: Vector3, at: Vector3, path: String) -> void:
	player.set_flying(true)
	player.global_position = eye - Player.EYE + Vector3.UP * 0.0
	var d := at - eye
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.6)
	RenderingServer.render_loop_enabled = true
	for _f in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)
	RenderingServer.render_loop_enabled = false
