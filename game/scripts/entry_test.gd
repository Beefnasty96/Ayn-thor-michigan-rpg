class_name EntryTest
extends Node
## Automated check of doors and windows, with the buttons of the Thor.
##   godot --headless --fixed-fps 60 -- --entry=house                       a door and a window of one house, step by step
##   godot --headless --fixed-fps 60 -- --entry=scan --count=40 [--skip=0] [--kind=store]
##                                       climb into and out of the buildings around, and count the locked doors
##   godot --headless --fixed-fps 60 -- --entry=garage [--count=8] [--kind=garage]
##                                       the doors for cars: locked and open, from both sides, and the ATV drives in; with
##                                       --shot=out.png (and no --headless) pictures of them
##   godot -- --entry=views --shot=out.png [--kind=house]                   pictures
##   godot --fixed-fps 30 -- --entry=action --shot=out.png                   ... of glass flying and of climbing

var main: Node3D
var player: Player
var world: WorldStreamer
var openings: Openings
var entry: EntryMenu
var _failed := 0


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
	if main.atv != null and args.entry != "garage":
		main.atv.queue_free()
		main.atv = null
	match String(args.entry):
		"scan":
			await _scan(int(args.get("count", 40)), int(args.get("skip", 0)), args.get("kind", ""))
		"garage":
			await _garages(int(args.get("count", 8)), args.get("kind", ""), String(args.get("path", "")))
		"action":
			await _action(args.path, args.get("kind", "house"))
		"doors":
			await _doors(args.path, args.get("kind", ""), int(args.get("count", 3)), String(args.get("views", "near,other,front,in,open")).split(","))
		"views":
			await _views(args.path, args.get("kind", "house"))
		_:
			await _steps(args.entry)
	print("AUTOTEST entry: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	if not ok:
		_failed += 1
	print("AUTOTEST entry %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


## Buildings on the loaded tiles, nearest first: [[distance, tile, building], ...]
func _around(kind: String) -> Array:
	var w := world.to_world(player.global_position)
	var near := []
	for k: Vector2i in world._loaded:
		if world._loaded[k].lod != MapTileBuilder.LOD_NEAR:
			continue
		var doors: Array = world._loaded[k].doors
		for bi in doors.size():
			if not doors[bi].is_empty() and (kind == "" or String(doors[bi].kind) == kind):
				near.append([world._local(k, w).distance_to(doors[bi].c), k, bi])
	near.sort_custom(func(a, b): return a[0] < b[0])
	return near


## Go to a building and wait until it has its inside and furniture. False if it gets none.
func _visit(k: Vector2i, bi: int) -> bool:
	var d := world.door_of(k, bi)
	var at := Vector2(k.x * WorldStreamer.TILE + d.c.x - d.in.x * 2.0, (k.y + 1) * WorldStreamer.TILE - d.c.y + d.in.y * 2.0)
	player.set_flying(true)
	player.global_position = world.to_scene(at, float(d.floor) + 1.0)
	player.velocity = Vector3.ZERO
	world.update_interiors_now()
	var key := Openings.key_of(k, bi)
	for _q in 3000:
		await get_tree().process_frame
		OS.delay_msec(3)
		var it: Dictionary = world._interiors.get(key, {})
		if it.has("windows") and world.interiors_pending() == 0 and (it.get("homes", []).is_empty() or it.has("furniture") or it.has("containers")):
			for _f in 4:
				await get_tree().physics_frame
			return int(it.floors) > 0
	return false


## Put the player's feet somewhere, looking at a place.
func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet + Vector3.UP * 0.03
	player.velocity = Vector3.ZERO
	var d := at - (feet + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.25)


func _choose(id: String) -> bool:
	await _press(JOY_BUTTON_X)
	if not entry.is_open():
		return false
	for _q in 4:
		if entry.choices[entry.picked] == id:
			await _press(JOY_BUTTON_A)
			return true
		await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_B)
	return false


## Which side of a window's wall the player is on, meters: more than 0 is inside.
func _depth(w: Dictionary) -> float:
	return (player.global_position - openings.place(w, 0.0, 0.0)).dot(Vector3(w.in.x, 0, w.in.y))


# ------------------------------------------------------------------ one house

func _steps(kind: String) -> void:
	var done := false
	for e: Array in _around(kind).slice(0, 25):
		if not await _visit(e[1], e[2]):
			continue
		var key := Openings.key_of(e[1], e[2])
		var d := world.door_of(e[1], e[2])
		var w := openings.entry_window(key, 0)
		if w.is_empty() or not openings.opens(w) or float(d.floor) - float(d.ground) > 0.5:
			continue
		done = true
		print("  at %s, a %s" % [key, d.kind])
		await _door_steps(key, d)
		await _window_steps(key, w)
		break
	if not done:
		_say("found a %s to try" % kind, false)


func _door_steps(key: String, d: Dictionary) -> void:
	var inward := Vector3(d.in.x, 0, d.in.y)
	var middle := entry._door_middle({"door": d, "k": world._interiors[key].k})
	var out := middle - inward * 1.2
	var under := openings._ray(out, out + Vector3.DOWN * 3.0, [player.get_rid()])
	var feet: Vector3 = under.position
	var side := func() -> float: return (player.global_position - middle).dot(inward)
	openings._door(key, 0).locked = true
	await _stand(feet, middle)
	player.auto_move = Vector2(0, -1)
	await _wait(1.5)
	player.auto_move = Vector2.ZERO
	_say("the door stays shut when you walk into it (%.2f m)" % side.call(), side.call() < -0.2 and d.open == 0.0)
	await _stand(feet, middle)
	_say("it says \"%s\"" % main.prompt.text, main.prompt.text.ends_with("Door"))
	await _press(JOY_BUTTON_X)
	_say("X opens a menu: %s" % [entry.choices], entry.is_open() and entry.choices == ["open_door"] and not player.can_process())
	_say("the menu is no bigger than what is in it: %s" % entry._menu.size, entry._menu.size.is_equal_approx(entry._menu.get_combined_minimum_size()))
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	_say("B closes it", not entry.is_open() and player.can_process() and d.open == 0.0)
	await _choose("open_door")
	await _wait(0.6)
	_say("a locked door stays shut: \"%s\"" % entry._message.text, d.open == 0.0 and openings.is_locked(key, 0) and openings.is_tried(key, 0))
	_say("the player didn't jump", player.is_on_floor())
	await _wait(0.2)
	_say("then it says \"%s\"" % main.prompt.text, main.prompt.text.ends_with("Locked door"))
	# From inside it can be unlocked.
	var inside := middle + inward * 1.0
	inside.y = middle.y - 1.05
	await _stand(inside, middle)
	await _press(JOY_BUTTON_X)
	_say("from inside: %s, %s" % [entry.choices, entry._note.text], entry.choices == ["open_door", "unlock"])
	_say("the menu fits its two lines and the note: %s" % entry._menu.size, entry._menu.size.is_equal_approx(entry._menu.get_combined_minimum_size()))
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	await _choose("open_door")
	await _wait(0.6)
	_say("it opens from inside", d.open == 1.0 and not openings.is_locked(key, 0))
	player.auto_move = Vector2(0, -1)
	await _wait(0.8)
	player.auto_move = Vector2.ZERO
	_say("and the way is free (%.2f m)" % side.call(), side.call() < -0.5)
	await _wait(1.5)
	_say("it stays open", d.open == 1.0)
	await _stand(feet, middle)
	var shut := await _choose("close_door")
	await _wait(0.6)
	_say("it closes again", shut and d.open == 0.0 and not world._interiors[key].door_shapes[0].disabled)


func _window_steps(key: String, w: Dictionary) -> void:
	openings._of(key).latches[w.id] = false
	await _stand(w.from, w.way.hole)
	var t := entry.look()
	_say("looking at the window finds it", t.get("type", "") == "window" and t.id == w.id)
	await _press(JOY_BUTTON_X)
	_say("X opens a menu: %s" % [entry.choices], entry.choices == ["open", "break"])
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	await _choose("open")
	await _wait(0.8)
	_say("it opens", openings.state(w) == Openings.OPEN)
	await _press(JOY_BUTTON_X)
	_say("open, the menu has %s" % [entry.choices], entry.choices == ["climb", "shut"])
	await _press(JOY_BUTTON_A)
	await _wait(1.8)
	_say("climbed in (%.2f m, on the floor: %s, %s up)" % [_depth(w), player.is_on_floor(), snappedf(player.global_position.y - openings.place(w, 0, 0).y, 0.01)],
		_depth(w) > 0.3 and player.is_on_floor() and not player.climbing())
	await _stand(player.global_position, w.way.hole)
	await _choose("shut")
	await _wait(0.8)
	_say("closed from inside", openings.state(w) == Openings.SHUT)
	# The same from outside with breaking it.
	await _stand(w.from, w.way.hole)
	var hurt := [0]
	entry.cut_by_glass.connect(func(): hurt[0] += 1)
	openings._of(key).latches[w.id] = true
	if not openings.is_latched(w):
		print("  (this one is never latched)")
	else:
		await _choose("open")
		await _wait(0.2)
		_say("a latched window says so: %s" % entry._note.text, entry.is_open() and openings.state(w) == Openings.SHUT)
		await _press(JOY_BUTTON_B)
		await _wait(0.2)
	await _choose("break")
	await _wait(0.6)
	_say("it breaks", openings.state(w) == Openings.BROKEN)
	await _press(JOY_BUTTON_X)
	_say("broken, the menu has %s" % [entry.choices], entry.choices == ["clear", "climb"])
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	await _choose("climb")
	await _wait(1.8)
	_say("through the glass: inside and cut (%.2f m)" % _depth(w), _depth(w) > 0.3 and hurt[0] == 1)
	await _stand(player.global_position, w.way.hole)
	await _choose("clear")
	await _wait(2.4)
	_say("the glass is cleared", openings.state(w) == Openings.CLEARED)
	await _choose("climb")
	await _wait(1.8)
	_say("out again without a cut (%.2f m)" % _depth(w), _depth(w) < -0.3 and hurt[0] == 1)
	# Far away and back: everything as it was left.
	openings.set_door(key, 0, true)
	var a := key.split("_")
	var k := Vector2i(int(a[0]), int(a[1]))
	player.set_flying(true)
	player.global_position += Vector3(150, 40, 0)
	await _wait(1.0)
	_say("left behind", not world._interiors.has(key) and world.door_of(k, int(a[2])).open == 0.0)
	await _visit(k, int(a[2]))
	_say("and remembered", openings.state(w) == Openings.CLEARED and world.door_of(k, int(a[2])).open == 1.0 and world._interiors[key].door_shapes[0].disabled)
	await _shoot(key)


## Bullets and the axe.
func _shoot(key: String) -> void:
	var w := {}
	for e: Dictionary in world._interiors[key].windows:
		var o := openings.window_at(openings._walls(key)[e.q], e.x, e.y)
		if not o.is_empty() and openings.state(o) == Openings.SHUT and not openings.way_through(o, Openings.BROKEN, false).is_empty():
			w = o
			break
	if w.is_empty():
		print("  (no other window to shoot at)")
		return
	var size: Vector3 = w.size
	var at := openings.place(w, 0.2, (size.y + size.z) * 0.5 + 0.3)
	var out := -Vector3(w.in.x, 0, w.in.y)
	main.bullets.last_ground = {}
	main.bullets.fire(at + out * 0.8, -out * 250.0, player)
	await _wait(0.4)
	_say("a bullet breaks the window", openings.state(w) == Openings.BROKEN)
	var went: Vector3 = main.bullets.last_ground.get("at", at)
	_say("and goes on (%.2f m)" % (went - at).dot(-out), (went - at).dot(-out) > 0.3)
	openings.set_state(w, Openings.SHUT)
	var way := openings.way_through(w, Openings.BROKEN, false)
	if float(way.drop) > 1.7:
		return
	await _stand(way.feet, openings.place(w, 0.2, size.y + 0.4))
	main.gun.put(false)
	main.axe.put(true)
	await _wait(0.6)
	main.axe.swing("axe_swing")
	await _wait(1.2)
	_say("the axe breaks it too", openings.state(w) == Openings.BROKEN)


# ------------------------------------------------------------------ many buildings

# ------------------------------------------------------------------ doors for cars

func _garages(count: int, kind: String, path: String) -> void:
	if path != "":
		get_viewport().scaling_3d_scale = 0.1
	var with := {}
	for e: Array in _around(""):
		var d := world.door_of(e[1], e[2])
		var n := InteriorBuilder.all_doors(d).filter(func(x): return x.has("rolls")).size()
		if n > 0 or d.kind in ["garage", "warehouse", "fire_station", "auto_service"]:
			if not with.has(d.kind):
				with[d.kind] = [0, 0, 0]
			with[d.kind][0] += 1
			with[d.kind][1] += mini(n, 1)
			with[d.kind][2] += n
		for w: Dictionary in d.facade.walls:
			if int(w.g) in [Facade.GARAGE, Facade.TRUCK]:
				_say("%s: a door that is only painted on" % Openings.key_of(e[1], e[2]), false)
	print("  buildings, of them with doors for cars, how many doors: ", with)
	var done := 0
	var locked := 0
	var all := 0
	for e: Array in _around(kind):
		if done >= count:
			break
		var plan := world.door_of(e[1], e[2])
		if (kind == "garage" and done % 2 == 0) != plan.has("aside") and kind == "garage":
			continue                     # every other one a small garage
		if not InteriorBuilder.all_doors(plan).any(func(x): return x.has("rolls")) or not await _visit(e[1], e[2]):
			continue
		done += 1
		var key := Openings.key_of(e[1], e[2])
		var doors := InteriorBuilder.all_doors(plan)
		for n in doors.size():
			if doors[n].has("rolls"):
				all += 1
				locked += int(openings.is_locked(key, n))
		var n := range(doors.size()).filter(func(q): return doors[q].has("rolls"))[0] as int
		await _garage_steps("%s %s" % [plan.kind, key], key, e[1], n, doors[n], path.replace(".png", "_%d_%s.png" % [done, "%s"]))
	print("  %d of %d doors for cars locked" % [locked, all])
	_say("found some", done > 0)


func _garage_steps(what: String, key: String, k: Vector2i, n: int, d: Dictionary, path: String) -> void:
	var inward := Vector3(d.in.x, 0, d.in.y)
	var middle := entry._door_middle({"door": d, "k": k})
	var ground := func(p: Vector3) -> Vector3:
		var r := openings._ray(p + Vector3.UP * 0.8, p + Vector3.DOWN * 6.0, [player.get_rid()])
		return r.position if not r.is_empty() else p + Vector3.DOWN * 1.05
	var out: Vector3 = ground.call(middle - inward * 1.3)
	var into: Vector3 = ground.call(middle + inward * 0.6)
	if path != "":
		var side := Vector3(d.e.x, 0, d.e.y)
		await _picture(path % "shut", middle - inward * 5.5 + side * 2.5, middle)
		d.open = 0.99
		openings.set_door(key, n, true)
		await _wait(0.2)
		await _picture(path % "open", middle - inward * 5.5 + side * 2.5, middle)
		await _picture(path % "inside", middle + inward * 4.5 + side, middle)
		return
	openings._door(key, n).locked = true
	await _stand(out, middle)
	_say("%s: it says \"%s\"" % [what, main.prompt.text], main.prompt.text.ends_with("Garage door"))
	await _choose("open_door")
	await _wait(0.4)
	_say("%s: locked, it stays shut from outside" % what, d.open == 0.0 and openings.is_locked(key, n) and not world._interiors[key].door_shapes[n].disabled)
	await _stand(into, middle)
	var chose := await _choose("open_door")
	await _wait(1.8)
	_say("%s: it opens from inside" % what, chose and d.open == 1.0 and not openings.is_locked(key, n))
	# The unlocked one from outside, in two goes.
	openings.set_door(key, n, false)
	await _wait(1.8)
	await _stand(out, middle)
	chose = await _choose("open_door")
	await _wait(1.8)
	_say("%s: not locked, it opens from outside" % what, chose and d.open == 1.0)
	var p := world.door_of(k, int(key.get_slice("_", 2)))
	if p.has("aside"):
		# The door for people is at the side: can one stand before it, and get in?
		var m := entry._door_middle({"door": p, "k": k})
		await _stand(ground.call(m - Vector3(p.in.x, 0, p.in.y) * 0.8), m)
		chose = await _choose("open_door") or openings.is_open(key, 0)
		await _wait(0.8)
		player.auto_move = Vector2(0, -1)
		await _wait(1.0)
		player.auto_move = Vector2.ZERO
		var side := (player.global_position - m).dot(Vector3(p.in.x, 0, p.in.y))
		_say("%s: in by the door at the side (%.1f m)" % [what, side], chose and side > 0.2)
	if main.atv == null:
		return
	var from := middle - inward * 4.5
	var atv: Node3D = main.atv
	var before := _in_the_way(atv, inward, (ground.call(from) as Vector3) + Vector3.UP * 0.85, Vector3(1.3, 1.0, 2.4))
	atv.freeze = true
	atv.global_transform = Transform3D(Basis.looking_at(inward), (ground.call(from) as Vector3) + Vector3.UP * 0.5)
	atv.linear_velocity = Vector3.ZERO
	await _wait(0.1)
	player.get_on(atv)
	atv.freeze = false
	await _wait(0.6)
	var deep := -9.0
	var time := 0.0
	while time < 5.0 and deep < 0.8:
		player.auto_move = Vector2(0, -0.45)
		await get_tree().physics_frame
		time += 1.0 / Engine.physics_ticks_per_second
		deep = (atv.global_position - middle).dot(inward)
	player.auto_move = Vector2.ZERO
	player.get_off()
	var at_it := _in_the_way(atv, inward, atv.global_position + Vector3.UP * 0.4, Vector3(1.5, 0.9, 2.4))
	if (deep < -3.4 and not (before + at_it).is_empty()) or (deep < 0.8 and str(before + at_it).contains("\"cars\"")):
		# It never got going: a fence or another building 5 m away, or a car is parked in the driveway. That is not the door's fault.
		print("  %s: no room to start the ATV before it: %s" % [what, before + at_it])
		return
	if deep < 0.8:
		print("  %.1f m wide, %.1f m beside its middle; in its way: " % [InteriorBuilder.door_w(d), (atv.global_position - middle).dot(Vector3(d.e.x, 0, d.e.y))], _in_the_way(atv, inward, atv.global_position + inward * 1.2 + Vector3.UP * 0.6, Vector3(1.1, 0.7, 1.2)), " at it: ", at_it)
	_say("%s: the ATV drives in (%.1f m, floor %.2f above the ground)" % [what, deep, d.floor - d.ground], deep >= 0.8)


func _in_the_way(atv: Node3D, way: Vector3, at: Vector3, size: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size
	q.shape = box
	q.transform = Transform3D(Basis.looking_at(way), at)
	q.exclude = [(atv as CollisionObject3D).get_rid(), player.get_rid()]
	return world.get_world_3d().direct_space_state.intersect_shape(q, 8).map(func(r): return "%s/%s %s" % [r.collider.get_parent().name, r.collider.name, r.collider.get_groups()])


func _picture(path: String, eye: Vector3, at: Vector3) -> void:
	player.set_flying(true)
	player.global_position = eye + Vector3.UP * 0.7 - Player.EYE
	var d := at - (player.global_position + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	get_viewport().scaling_3d_scale = 1.0
	await main._save_view(path)
	get_viewport().scaling_3d_scale = 0.1            # (nobody looks while it goes to the next one)
	player.set_flying(false)


func _scan(count: int, skip: int, kind: String) -> void:
	var sum := {}
	var slow := 0
	var seen := 0
	for e: Array in _around(kind).slice(skip, skip + count):
		if not await _visit(e[1], e[2]):
			continue
		seen += 1
		var key := Openings.key_of(e[1], e[2])
		var d := world.door_of(e[1], e[2])
		if not sum.has(d.kind):
			sum[d.kind] = [0, 0, 0, 0, 0]
		var s: Array = sum[d.kind]
		s[0] += 1
		for n in InteriorBuilder.all_doors(d).size():
			s[1] += 1
			var t0 := Time.get_ticks_usec()
			var w := openings.entry_window(key, n)
			slow = maxi(slow, Time.get_ticks_usec() - t0)
			if w.is_empty():
				s[3] += 1
				if not world._interiors[key].windows.is_empty() or not d.kind in ["garage", "shed"]:
					print("  no way into %s %s door %d, %d windows, storey %.1f" % [d.kind, key, n, world._interiors[key].windows.size(), d.facade.storey])
				continue
			if openings.is_locked(key, n):
				s[2] += 1
			if n > 0:
				continue
			# In and out.
			openings.set_state(w, maxi(openings.state(w), Openings.CLEARED))
			await _stand(w.from, w.way.hole)
			var t := entry.look()
			if t.get("type", "") != "window" or t.id != w.id:
				s[4] += 1
				_say("%s %s: the window can't be picked from outside (%s)" % [d.kind, key, t.get("type", "nothing")], false)
				continue
			player.climb(openings.way_through(w, Openings.CLEARED, true, t.x, [player.get_rid()]))
			await player.climbed
			await _wait(0.3)
			var up := player.global_position.y - openings.place(w, 0, 0).y
			var into := _depth(w)
			if into < 0.3 or up < -0.3 or up > 1.3 or not player.is_on_floor():
				s[4] += 1
				_say("%s %s: not in, %.2f m deep and %.2f up" % [d.kind, key, into, up], false)
				continue
			var way := openings.way_through(w, Openings.CLEARED, false, 0.0, [player.get_rid()])
			if way.is_empty():
				s[4] += 1
				_say("%s %s: no way out again" % [d.kind, key], false)
				continue
			player.climb(way)
			await player.climbed
			await _wait(0.4)
			if _depth(w) > -0.3:
				s[4] += 1
				_say("%s %s: not out, %.2f m" % [d.kind, key, _depth(w)], false)
			await _upstairs(key, d.kind)
	print("AUTOTEST entry scan: %d buildings; kind: buildings, doors, locked, no other way in (never locked), failed" % seen)
	for k: String in sum:
		print("   %s: %s" % [k, sum[k]])
	print("AUTOTEST entry scan: looking for a way in takes up to %.1f ms" % (slow / 1000.0))
	print("AUTOTEST entry scan: out of upstairs windows: %d of %d buildings; looking at things takes %.2f ms, at most %.2f" % [
		_up[0], _up[1], _looks[0] / maxf(_looks[1], 1.0) / 1000.0, _looks[2] / 1000.0])


var _up := [0, 0]
var _looks := [0, 0, 0]

## Out of the first window upstairs that has a way, and down.
func _upstairs(key: String, kind: String) -> void:
	for q in 24:
		var t0 := Time.get_ticks_usec()
		openings.find(player.eyes(), Vector3(sin(q * TAU / 24.0), 0, cos(q * TAU / 24.0)), EntryMenu.FAR, [player.get_rid()])
		var t := Time.get_ticks_usec() - t0
		_looks = [_looks[0] + t, _looks[1] + 1, maxi(_looks[2], t)]
	if int(world._interiors[key].floors) < 2:
		return
	_up[1] += 1
	for wall: Dictionary in openings._walls(key):
		for bay in int(wall.w.n):
			var size := Facade.window_size(wall.w.u, wall.w.bw, wall.look.storey)
			var w := Openings.window_at(wall, Facade.MARGIN + (bay + 0.5) * float(wall.w.bw), float(wall.look.storey) + (size.y + size.z) * 0.5)
			if w.is_empty():
				continue
			var into := openings.way_through(w, Openings.CLEARED, true)
			var out := openings.way_through(w, Openings.CLEARED, false)
			if into.is_empty() or out.is_empty():
				continue
			openings.set_state(w, Openings.CLEARED)
			await _stand(into.feet, out.hole)
			var o := entry.offers(entry.look()) if not entry.look().is_empty() else [[], "nothing there"]
			player.climb(openings.way_through(w, Openings.CLEARED, false, 0.0, [player.get_rid()]))
			await player.climbed
			await _wait(1.6)
			var down := openings.place(w, 0, 0).y - player.global_position.y
			if _depth(w) < -0.3 and player.is_on_floor():
				_up[0] += 1
				if _up[0] % 5 == 1:
					print("  %s %s: %s, fell %.1f m" % [kind, key, o, down])
			else:
				_say("%s %s: out of an upstairs window, %.2f m deep, %.1f down, on the floor: %s" % [kind, key, _depth(w), down, player.is_on_floor()], false)
			return


# ------------------------------------------------------------------ pictures

func _views(path: String, kind: String) -> void:
	for e: Array in _around(kind).slice(0, 25):
		if not await _visit(e[1], e[2]):
			continue
		var key := Openings.key_of(e[1], e[2])
		var d := world.door_of(e[1], e[2])
		var w := openings.entry_window(key, 0)
		if w.is_empty() or float(d.floor) - float(d.ground) > 0.6:
			continue
		var shot := func(which: String) -> void: await main._save_view(path.replace(".png", "_%s.png" % which))
		var middle := entry._door_middle({"door": d, "k": e[1]})
		var out := middle - Vector3(d.in.x, 0, d.in.y) * 1.7
		var under := openings._ray(out, out + Vector3.DOWN * 3.0, [player.get_rid()])
		openings._door(key, 0).locked = true
		openings._door(key, 0).tried = true
		await _stand(under.position, middle)
		await _press(JOY_BUTTON_X)
		await shot.call("door")
		await _press(JOY_BUTTON_B)
		await _wait(0.2)
		var back: Vector3 = w.from - (w.way.way as Vector3) * 0.8
		await _stand(back, w.way.hole)
		await _press(JOY_BUTTON_X)
		await shot.call("window")
		await _press(JOY_BUTTON_B)
		await _wait(0.2)
		if openings.opens(w):
			openings.set_state(w, Openings.OPEN)
			await shot.call("open")
			openings.set_state(w, Openings.SHUT)
		main.bullets.smash(w, w.way.hole, w.way.way * 3.0)
		await _wait(0.12)
		await main.get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_smash.png"))
		await _wait(1.0)
		await _press(JOY_BUTTON_X)
		await shot.call("broken")
		await _press(JOY_BUTTON_B)
		openings.set_state(w, Openings.CLEARED)
		await shot.call("cleared")
		openings.set_state(w, Openings.BROKEN)
		var inner: Vector3 = w.way.feet + (w.way.way as Vector3) * 0.5
		await _stand(inner, w.way.hole)
		await shot.call("inside")
		return


## Pictures of doors, close by and along the wall: nothing should show between a shut door and its frame.
func _doors(path: String, kind: String, count: int, views: PackedStringArray) -> void:
	var done := 0
	for e: Array in _around(kind):
		var d := world.door_of(e[1], e[2])
		if done >= count or float(d.floor) - float(d.ground) > 0.9 or not await _visit(e[1], e[2]):
			continue
		var middle := entry._door_middle({"door": d, "k": e[1]})
		var out := -Vector3(d.in.x, 0, d.in.y)
		var along := Vector3(d.e.x, 0, d.e.y)
		player.set_flying(true)
		player.set_process(false)
		player.set_physics_process(false)
		for v: Array in [["near", out * 0.45 + along * 0.95, along * -0.5], ["other", out * 0.45 - along * 0.95, along * 0.5], ["front", out * 2.6 + along * 0.8, Vector3.ZERO], ["in", out * -1.6 + along * 0.6, Vector3.ZERO]]:
			if not v[0] in views:
				continue
			player.global_position = middle + (v[1] as Vector3) + Vector3.UP * 0.35 - Player.EYE
			var look := middle + (v[2] as Vector3) - (player.global_position + Player.EYE)
			player.set_look(atan2(-look.x, -look.z), atan2(look.y, Vector2(look.x, look.z).length()))
			await main._save_view(path.replace(".png", "_%d_%s.png" % [done, v[0]]))
		openings.set_door(Openings.key_of(e[1], e[2]), 0, true)
		await _wait(1.2 if "open" in views else 0.0)
		player.global_position = middle + out * 1.9 + along * 0.7 + Vector3.UP * 0.35 - Player.EYE
		var look := middle - (player.global_position + Player.EYE)
		player.set_look(atan2(-look.x, -look.z), atan2(look.y, Vector2(look.x, look.z).length()))
		if "open" in views:
			await main._save_view(path.replace(".png", "_%d_open.png" % done))
		player.set_process(true)
		player.set_physics_process(true)
		done += 1


func _action(path: String, kind: String) -> void:
	for e: Array in _around(kind).slice(0, 25):
		if not await _visit(e[1], e[2]):
			continue
		var w := openings.entry_window(Openings.key_of(e[1], e[2]), 0)
		if w.is_empty():
			continue
		var save := func(which: String) -> void:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % which))
		await _stand(w.from - (w.way.way as Vector3) * 0.8, w.way.hole)
		main.bullets.smash(w, w.way.hole, w.way.way * 3.0)
		for t in 3:
			await _wait(0.12)
			await save.call("smash%d" % t)
		player.set_third_person(true)
		player.climb(w.way)
		for t in 3:
			await _wait(0.3)
			await save.call("climb%d" % t)
		await player.climbed
		player.set_third_person(false)
		await _stand(w.way.feet + (w.way.way as Vector3) * 0.5, w.way.hole)
		await save.call("inside")
		return
