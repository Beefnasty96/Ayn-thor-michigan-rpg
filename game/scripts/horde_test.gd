class_name HordeTest
extends Node
## Automated check of the horde button.
##   godot --headless -- --horde=1 [--at=LON,LAT]                 prints AUTOTEST horde lines
##   godot -- --horde=views --shot=out.png [--count=400]          pictures: the street, from above, a room

var main: Node3D
var player: Player
var horde: ZombieHorde
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	horde = main.horde
	player.set_flying(false)
	await _wait(2.0)
	while main.streamer.pending_count() > 0 or main.streamer.interiors_pending() > 0:
		await _wait(0.2)
	if args.has("path"):
		await _views(args.path, int(args.get("count", "400")))
	else:
		await _check()
	print("AUTOTEST horde: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST horde %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton, hold: float) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold if down else 0.15)


func _all() -> Array:
	return get_tree().get_nodes_in_group("zombies")


func _come() -> void:
	while horde.asked > 0:
		await get_tree().process_frame


func _check() -> void:
	await _press(JOY_BUTTON_DPAD_DOWN, 0.05)
	_say("a tap puts down %d zombie" % _all().size(), _all().size() == 1 and horde.count() == 0)
	var t := Time.get_ticks_msec()
	await _press(JOY_BUTTON_DPAD_DOWN, 0.8)
	await _come()
	_say("held: %d more in %.1f s, %d of them in %d buildings" % [horde.count(), (Time.get_ticks_msec() - t) / 1000.0, horde.count_inside(), horde._in.size()],
		horde.count() == ZombieHorde.MORE and _all().size() == horde.count() + 1)
	_places("after the first press")
	await _press(JOY_BUTTON_DPAD_DOWN, 0.8)
	await _come()
	_say("held again: %d, %d inside" % [horde.count(), horde.count_inside()], horde.count() == 2 * ZombieHorde.MORE)
	await _wait(2.0)
	_places("after the second")
	print("HORDE says: ", horde.report().replace("\n", " | "))
	# Into the nearest building, so that its furniture comes and others get theirs.
	var here: Vector2 = main.streamer.to_world(player.global_position)
	var all: Array = main.streamer.interiors_near(here)
	var near: Dictionary = all[0] if not all.is_empty() else main.streamer.find_kind(here, "store")
	var d: Dictionary = main.streamer.door_of(near.k, near.bi)
	var c: Vector2 = Vector2(d.c) + Vector2(d.in) * 1.5
	player.global_position = main.streamer.to_scene(Vector2(near.k.x * 1000.0 + c.x, (near.k.y + 1) * 1000.0 - c.y), float(d.floor) + 0.1)
	await _wait(3.0)
	while main.streamer.interiors_pending() > 0:
		await _wait(0.2)
	await _wait(2.0)
	_places("with the furniture around the %s" % d.kind)
	var with := 0
	for h: Dictionary in horde._houses():
		with += horde._in.get(h.key, 0)
	_say("%d are in the buildings around the player now" % with, with > 30)
	var one: ZombieShow = _all()[-1]
	one.free()
	_say("one less is noticed: %d" % horde.count(), horde.count() == _all().size() - 1)
	var atv_at: Vector3 = main.atv.global_position if main.atv != null else Vector3.INF
	await _press(JOY_BUTTON_DPAD_UP, 0.8)
	await _wait(0.2)
	_say("D-pad up held: %d left, the ATV stays" % _all().size(), _all().is_empty() and horde.count() == 0 and horde._taken.is_empty() and horde.report() == ""
		and (main.atv == null or main.atv.global_position.distance_to(atv_at) < 0.5))
	await _press(JOY_BUTTON_DPAD_DOWN, 0.05)
	_say("and a tap still puts one down", _all().size() == 1)


## Is everybody standing on something, with room, and not in the same place as another?
func _places(when: String) -> void:
	var bad := []
	var spots := []
	var upstairs := 0
	for z: ZombieShow in horde._all:
		var at := z.global_position
		var key: String = horde._all[z].key
		if not main.streamer.has_surface(main.streamer.to_world(at)):
			continue                     # its tile isn't there with --radius=0
		for o: Vector3 in spots:
			if o.distance_to(at) < 0.7:
				bad.append("two at %s" % at)
		spots.append(at)
		var w: Vector2 = main.streamer.to_world(at)
		if horde.in_building(w) != (key != ""):
			bad.append("%s at %s" % ["not inside" if key != "" else "in a wall", at])
		elif key != "" and main.streamer._interiors.has(key):
			var a := key.split("_")
			var d: Dictionary = main.streamer.door_of(Vector2i(int(a[0]), int(a[1])), int(a[2]))
			var up := (at.y - float(d.floor)) / float(d.facade.storey)
			upstairs += 1 if up > 0.5 else 0
			if absf(up - roundf(up)) > 0.03 or not horde._stands_free(z):
				bad.append("in the furniture of %s, %.2f floors up, %.1f m from the player" % [d.kind, up, at.distance_to(player.global_position)])
		elif key == "" and absf(at.y - float(main.streamer.surface_at(w, INF)[0])) > 0.3:     # (some stand on bridges)
			bad.append("%.1f m over the ground or the bridge" % (at.y - float(main.streamer.surface_at(w, INF)[0])))
	_say("%s: %d zombies stand well, %d of them upstairs; wrong: %s" % [when, horde.count() - bad.size(), upstairs, bad.slice(0, 5)], bad.is_empty())


func _views(path: String, count: int) -> void:
	horde._rng.seed = 5
	horde.add(count)
	await _come()
	await _wait(1.0)
	await _shoot(path.replace(".png", "_street.png"))
	main.gun.put(false)
	# Into the building with the most of them.
	var best := ""
	for key: String in horde._in:
		if best == "" or horde._in[key] > horde._in[best]:
			best = key
	if best != "":
		var a := best.split("_")
		var k := Vector2i(int(a[0]), int(a[1]))
		var d: Dictionary = main.streamer.door_of(k, int(a[2]))
		var c: Vector2 = Vector2(d.c) + Vector2(d.in) * 1.0
		player.global_position = main.streamer.to_scene(Vector2(k.x * 1000.0 + c.x, (k.y + 1) * 1000.0 - c.y), float(d.floor) + 0.1)
		player.set_look(atan2(-d.in.x, -d.in.y), -0.12)
		await _wait(3.0)
		while main.streamer.interiors_pending() > 0:
			await _wait(0.2)
		await _wait(1.5)
		await _shoot(path.replace(".png", "_inside.png"))
	player.set_flying(true)
	player.global_position.y += 22.0
	player.set_look(player.rotation.y + PI, -0.75)
	await _wait(1.0)
	await _shoot(path.replace(".png", "_above.png"))


func _shoot(path: String) -> void:
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path, "   ", horde.report().replace("\n", " | "))
