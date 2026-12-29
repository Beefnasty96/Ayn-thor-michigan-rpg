class_name BoatTest
extends Node
## Automated check of canoes and kayaks.
##   godot --headless -- --radius=0 --far=0 --boats=scan [--at=LON,LAT] [--around=3]    where they lie, tile by tile
##   godot --headless --fixed-fps 60 -- --boats=1 [--at=...]       the way from a yard onto the water, with the Thor's buttons
##   godot --headless --fixed-fps 60 -- --boats=kinds              paddles every kind: speed, turning, how it lies in the water
##   godot -- --boats=views --shot=out.jpg [--kinds=rec,strip]     pictures of paddling
##   godot --headless --fixed-fps 60 -- --boats=motor ...        those with a motor and their trailers, see MotorTest
##   godot --headless --fixed-fps 60 -- --boats=load ...         furniture and bags on boats, see BoatLoadTest
##   godot -- --boats=lying --shot=out.jpg [--count=6]             pictures of those lying about

var main: Node3D
var player: Player
var streamer: WorldStreamer
var boats: Boats
var _shot := ""
var _bad := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	streamer = main.streamer
	boats = main.boats
	_shot = args.get("path", "")
	player.set_flying(false)
	if String(args.boats).begins_with("motor"):
		var more := MotorTest.new()
		add_child(more)
		await more.run(self, args)
	elif String(args.boats).begins_with("load"):
		var load_test := BoatLoadTest.new()
		add_child(load_test)
		await load_test.run(self, args)
	else:
		await _run(args)
	print("AUTOTEST boats: %s" % ("OK" if _bad == 0 else "%d FAILED" % _bad))
	get_tree().quit(1 if _bad > 0 else 0)


func _run(args: Dictionary) -> void:
	match String(args.boats):
		"scan": _scan(int(args.get("around", "3")))
		"kinds": await _kinds()
		"views": await _views(args.get("kinds", "rec,strip").split(","))
		"lying": await _lying(int(args.get("count", "6")))
		_: await _way()


func _check(what: String, good: bool, more := "") -> void:
	print("AUTOTEST boats %s: %s %s" % [what, "ok" if good else "FAILED", more])
	if not good:
		_bad += 1


# ------------------------------------------------------------------ where they lie

func _scan(around: int) -> void:
	var c := streamer.tile_of(streamer.to_world(player.global_position))
	var ks := []
	for j in range(-around, around + 1):
		for i in range(-around, around + 1):
			if streamer.catalog.status(c + Vector2i(i, j)) == MapCatalog.TILE:
				ks.append(c + Vector2i(i, j))
	var kinds := {}
	var hows := [0, 0, 0]
	var waters := {}
	var all := 0
	for k: Vector2i in ks:
		var src := WorldStreamer._source(streamer.catalog, k)
		if src.is_empty():
			continue
		var res := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, streamer.assets.shared)
		src = src.merged(res)
		var list: Array = res.get("boats", []).filter(func(b): return not BoatCatalog.has_motor(b.kind))
		all += list.size()
		for b: Dictionary in list:
			kinds[b.kind] = kinds.get(b.kind, 0) + 1
			hows[b.how] += 1
			var f := Vector2(-sin(b.yaw), -cos(b.yaw)) * float(BoatCatalog.ALL[b.kind].long) * 0.5
			var ends := []
			for q: Vector2 in [b.at + f, b.at - f, b.at]:
				var w := RideSurface.water_at(res.ride, q.x, q.y)
				ends.append(not w.is_empty() and w[0] > MapTileBuilder.height_at(src, q.x, q.y))
			var how: String = "nose on shore" if ends[0] != ends[1] else "in the water" if ends[0] else ["on land", "turned over", "on a rack"][b.how]
			waters[how] = waters.get(how, 0) + 1
			var ll := streamer.catalog.world_to_lonlat(Boats._w(k, b.at))
			print("AUTOTEST boats at %.5f,%.5f %s %s look=%d wear=%.2f yaw=%.0f %s" % [ll.x, ll.y, b.id, b.kind, b.look, b.wear, rad_to_deg(b.yaw), how])
			if ends[0] and ends[1]:
				_check("lies on land", false, b.id)
		print("AUTOTEST boats tile %s: %d" % [k, list.size()])
	print("AUTOTEST boats scan: %d boats in %d tiles\n  %s\n  %s" % [all, ks.size(), waters, kinds])


# ------------------------------------------------------------------ helpers

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _hold(stick: Vector2, s: float) -> void:
	player.auto_move = stick
	await _wait(s)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _wait(0.1)


func _tilt(b: Vehicle) -> float:
	return rad_to_deg(acos(clampf(b.global_basis.y.y, -1.0, 1.0)))


## A place on open water that is deep enough all round, near the player.
func _open_water(room: float) -> Vector2:
	var here := streamer.to_world(player.global_position)
	for r in range(5, 900, 12):
		for a in 24:
			var at := here + Vector2.from_angle(a * TAU / 24.0) * r
			var good := true
			for q in 9:
				var p := at + (Vector2.ZERO if q == 8 else Vector2.from_angle(q * TAU / 8.0) * room)
				var w := streamer.water_at(p)
				if w.is_empty() or w[0] - streamer.height_at(p) < 0.4:
					good = false
					break
			if good:
				return at
	return Vector2.INF


## The nearest boat of the map that fits.
func _nearest(fits: Callable) -> Dictionary:
	var here := streamer.to_world(player.global_position)
	var best := {}
	var near := INF
	for k: Vector2i in streamer._loaded:
		for item: Dictionary in streamer._loaded[k].get("boats", []):
			var w := Boats._w(k, item.at)
			if fits.call(item) and w.distance_to(here) < near:
				near = w.distance_to(here)
				best = item.duplicate()
				best["w"] = w
	return best


func _go_to(item: Dictionary) -> Boat:
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(item.w + Vector2(0, 3.0), streamer.height_at(item.w + Vector2(0, 3.0)) + 1.0)
	for _i in 600:
		await get_tree().process_frame
		OS.delay_msec(4)                 # models are built on other threads, in real time
		if boats.live.has(item.id):
			return boats.live[item.id]
	print("  waited for %s: player %.0f m away, tasks %d, boats there %s" % [item.id, streamer.to_world(player.global_position).distance_to(item.w), boats._tasks.size(), boats.live.keys()])
	return null


## Stands next to a boat on its land side.
func _stand_by(b: Boat, along := 0.0) -> void:
	var w := streamer.to_world(b.global_position)
	var best := Vector3.ZERO
	var most := -INF
	for side: float in [-1.0, 1.0]:
		var p := b.global_position + Basis(Vector3.UP, b.heading()) * Vector3(side * (float(b.s.wide) * 0.5 + 0.7), 0, along * b.half)
		var h := streamer.height_at(streamer.to_world(p))
		if h > most:
			most = h
			best = p
	best.y = streamer.to_scene(w, most).y + 0.15
	player.global_position = best
	player.velocity = Vector3.ZERO
	await _wait(0.4)


# ------------------------------------------------------------------ from the yard to the water

func _way() -> void:
	await _wait(1.0)
	var item := _nearest(func(i): return int(i.how) != Boat.UPRIGHT)
	if item.is_empty():
		_check("turned over ones near", false)
		return
	var b: Boat = await _go_to(item)
	_check("is there", b != null, "%s how=%d" % [item.kind, item.how])
	if b == null:
		return
	await _stand_by(b)
	_check("in reach", player.vehicle_in_reach() == b, "gap=%.2f '%s'" % [b.gap(player.global_position), main.prompt.text])
	await _press(JOY_BUTTON_X)
	await _wait(2.0)
	_check("turned over", b.lying == Boat.UPRIGHT and _tilt(b) < 30.0, "tilt=%.0f" % _tilt(b))
	await _wait(1.0)
	await _stand_by(b, -0.9)
	print("  prompt: ", main.prompt.text)
	if not b.can_board():
		await _press(JOY_BUTTON_X)
	else:                                    # it lay at the edge of the water
		player.haul(b)
	_check("rope in hand", player.hauling == b)
	# To the water.
	var spot := _open_water(4.0)
	var t := 0.0
	var most := 0.0
	while not b.can_board() and t < 60.0 and player.hauling == b:
		var to := streamer.to_scene(spot, 0.0) - player.global_position
		player.rotation.y = atan2(-to.x, -to.z)
		player.auto_move = Vector2(0, -1)
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		most = maxf(most, _tilt(b))
		if fmod(t, 3.0) < 0.016:
			print("  %.0f s: %.1f m to go, rope %.1f m, boat %.1f m/s, player %.1f m/s, tilt %.0f, afloat %.2f" % [t, Vector2(to.x, to.z).length(),
				b.global_position.distance_to(player.global_position), b.linear_velocity.length(), player.velocity.length(), _tilt(b), b.afloat])
	player.auto_move = Vector2.ZERO
	_check("pulled to the water", b.can_board() and player.hauling == b, "%.0f s, worst tilt %.0f, %s" % [t, most, main.prompt.text])
	await _hold(Vector2(0, -1), 1.0)
	player.auto_move = Vector2.ZERO
	await _wait(0.5)
	print("  prompt: ", main.prompt.text)
	await _press(JOY_BUTTON_X)
	await _wait(0.5)
	_check("got in", player.vehicle == b and player.hauling == null)
	if player.vehicle != b:
		return
	print("  prompt: ", main.prompt.text)
	b.linear_velocity = Vector3.ZERO
	var to := streamer.to_scene(spot, 0.0) - b.global_position
	b.place(streamer.to_world(b.global_position), atan2(-to.x, -to.z))
	var from := b.global_position
	await _hold(Vector2(0, -1), 6.0)
	_check("paddled off", from.distance_to(b.global_position) > 6.0, "%.1f m, %.1f m/s, tilt=%.0f" % [from.distance_to(b.global_position), b.speed, _tilt(b)])
	await _press(JOY_BUTTON_RIGHT_STICK)
	_check("third person", player.third_person)
	player.auto_move = Vector2.ZERO
	await _press(JOY_BUTTON_X)
	await _wait(1.0)
	_check("got out", player.vehicle == null and player.global_position.distance_to(b.global_position) < 4.0, "%.1f m away" % player.global_position.distance_to(b.global_position))
	var left := b.global_position
	await _wait(8.0)
	_check("boat waits", left.distance_to(b.global_position) < 4.0, "moved %.2f" % left.distance_to(b.global_position))
	# Get back in from the water, and its rope.
	player.global_position = b.global_transform * Vector3(0.9, 0.2, 0)
	player.set_look(b.heading() + PI * 0.5, -0.6)
	await _wait(0.3)
	print("  prompt: ", main.prompt.text)
	await _press(JOY_BUTTON_B)
	_check("rope of a floating boat", player.hauling == b)
	await _press(JOY_BUTTON_B)
	_check("rope let go", player.hauling == null)
	# Far away and back: still where it was left.
	var w := streamer.to_world(b.global_position)
	player.global_position += Vector3(0, 30, 0)
	player.set_flying(true)
	var side := Vector3(500, 0, 0) if streamer.has_surface(w + Vector2(500, 0)) else Vector3(-500, 0, 0)
	player.global_position += side
	await _wait(3.0)
	_check("gone from afar", not boats.live.has(item.id) and boats.used.has(item.id))
	player.global_position = streamer.to_scene(w, 0.0) + Vector3(0, streamer.height_at(w) + 15.0, 0)
	await _wait(3.0)
	_check("back where it was", boats.live.has(item.id) and streamer.to_world(boats.live[item.id].global_position).distance_to(w) < 3.0)
	# Called at the shore.
	player.set_flying(false)
	var count := boats._called.size()
	player.global_position = streamer.to_scene(spot, streamer.water_at(spot)[0] - 0.5)
	await _wait(1.0)
	await _press(JOY_BUTTON_DPAD_UP)
	_check("one came", boats._called.size() == count + 1)
	await _wait(1.0)
	await _press(JOY_BUTTON_DPAD_UP)
	_check("the next replaces it", boats._called.size() == count + 1)
	# Over the line where the scene is recentered.
	b = boats.live[boats._called[-1]]
	player.get_on(b)
	await _hold(Vector2(0, -1), 4.0)
	var before := streamer.to_world(b.global_position)
	var v := b.speed
	var old := streamer.recenter_distance
	streamer.recenter_distance = 1.0
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	streamer.recenter_distance = old
	_check("recentered", before.distance_to(streamer.to_world(b.global_position)) < 0.6 and absf(b.speed - v) < 0.6)


# ------------------------------------------------------------------ all kinds

func _kinds() -> void:
	await _wait(0.5)
	var spot := _open_water(28.0)
	if spot == Vector2.INF:
		_check("open water", false)
		return
	for kind: String in BoatCatalog.ALL.keys().filter(func(id): return not BoatCatalog.has_motor(id)):
		var b := boats.bring(kind, 0, spot, 0.6)
		await _wait(1.0)
		var level: float = streamer.water_at(spot)[0]
		var empty := level - streamer.origin.y * 0.0 - b.global_position.y
		player.get_on(b)
		await _wait(1.5)
		var deep := level - b.global_position.y
		var free := float(b.s.deep) - deep
		var t := 0.0
		var worst := 0.0
		var top := 0.0
		player.auto_move = Vector2(0, -1)
		for i in 480:
			await get_tree().physics_frame
			worst = maxf(worst, _tilt(b))
			if i > 360:
				top += b.speed / 119.0
		var drift := absf(rad_to_deg(angle_difference(0.6, b.heading())))
		player.auto_move = Vector2.ZERO
		Input.action_press("handbrake")
		while b.speed > 0.4 and t < 8.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("handbrake")
		var yaw := b.heading()
		var turned := 0.0
		player.auto_move = Vector2(1, 0)
		for i in 180:
			await get_tree().physics_frame
			turned += rad_to_deg(angle_difference(b.heading(), yaw))
			yaw = b.heading()
			worst = maxf(worst, _tilt(b))
		player.auto_move = Vector2(-0.7, -1)
		for i in 120:
			await get_tree().physics_frame
			worst = maxf(worst, _tilt(b))
		player.auto_move = Vector2(0, 1)
		await _wait(3.0)
		var back := b.speed
		player.auto_move = Vector2.ZERO
		player.get_off()
		await _wait(0.4)
		var good := absf(top - float(b.s.speed)) < 0.8 and worst < 12.0 and turned > 60.0 and back < -0.5 and drift < 25.0 and free > 0.06 and absf(deep - float(b.s.draft)) < 0.05
		_check(kind, good, "speed %.1f (%.1f), stops in %.1f s, turns %.0f deg in 3 s, back %.1f, drift %.0f, tilt %.0f, sits %.2f deep (%.2f), empty %.2f" % [
			top, b.s.speed, t, turned, back, drift, worst, deep, b.s.draft, empty])
		boats.live.erase(b.name.trim_prefix("Boat_"))
		boats._called.clear()
		b.queue_free()


# ------------------------------------------------------------------ pictures

func _save(suffix: String) -> void:
	for _i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_shot.replace(".jpg", suffix + ".jpg"), 0.92)
	print("Saved screenshot ", suffix)


func _views(kinds: PackedStringArray) -> void:
	await _wait(0.3)
	var spot := _open_water(14.0)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	for name_ in kinds:
		var kind := name_.get_slice(":", 0)
		var b := boats.bring(kind, int(name_.get_slice(":", 1)) if ":" in name_ else 0, spot, player.rotation.y)
		player.get_on(b)
		player.auto_move = Vector2(0, -1)
		await _wait(3.0)
		player.set_third_person(false)
		await _save("_%s_1st" % kind)
		player.set_third_person(true)
		await _wait(0.35)
		await _save("_%s_3rd" % kind)
		for k in 3:
			var h: float = b.heading() + [1.9, -0.9, 2.7][k]
			var at := b.global_position + Vector3(sin(h) * -4.2, [1.3, 1.0, 2.2][k], cos(h) * -4.2)
			cam.look_at_from_position(at, b.global_position + Vector3.UP * 0.35)
			cam.make_current()
			await _save("_%s_%d" % [kind, k])
			await _wait(0.4)
		player.camera.make_current()
		player.auto_move = Vector2.ZERO
		player.get_off()
		await _wait(0.2)


func _lying(count: int) -> void:
	await _wait(0.3)
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var seen := []
	for n in count:
		var item := _nearest(func(i): return i.id not in seen and int(i.how) == [0, 1, 0, 2][n % 4])
		if item.is_empty():
			item = _nearest(func(i): return i.id not in seen)
		if item.is_empty():
			break
		seen.append(item.id)
		var b: Boat = await _go_to(item)
		if b == null:
			continue
		var ll := streamer.catalog.world_to_lonlat(item.w)
		var c := b.global_position + Vector3.UP * 0.3
		var best := Vector3.ZERO
		var most := -INF
		for a in 16:
			var at := c + Vector3(sin(a * TAU / 16.0) * 5.5, 0, cos(a * TAU / 16.0) * 5.5)
			at.y = maxf(at.y, streamer.to_scene(item.w, streamer.height_at(streamer.to_world(at))).y) + 1.9
			var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.6, at, 0xFFFFFFFF, [b.get_rid(), player.get_rid()])
			if not b.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				continue
			# From the land, over the boat to the water if it can be.
			var past := streamer.water_at(streamer.to_world(c - (at - c) * 2.0))
			var score := (2.0 if not past.is_empty() else 0.0) - absf((at - c).normalized().dot(-b.global_basis.z))
			if score > most:
				most = score
				best = at
		player.global_position = best + (best - c).normalized() * 2.0
		player.velocity = Vector3.ZERO
		cam.look_at_from_position(best, c)
		cam.make_current()
		print("  %d: %s %s how=%d at %.5f,%.5f" % [n, item.id, item.kind, item.how, ll.x, ll.y])
		await _wait(0.5)
		await _save("_%d" % n)
	# Pulling one, from both views.
	var item := _nearest(func(i): return int(i.how) == Boat.UPRIGHT)
	if item.is_empty():
		return
	var b: Boat = await _go_to(item)
	await _stand_by(b, -1.2)
	player.haul(b)
	var shore := _open_water(3.0)
	var to := streamer.to_scene(shore, 0.0) - player.global_position
	player.set_look(atan2(-to.x, -to.z), -0.1)
	player.third_person = true
	await _hold(Vector2(0, -1), 1.6)
	var side := player.global_basis.x * 4.2 - player.global_basis.z * 0.8 + Vector3.UP * 2.0
	if not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.eyes(), player.global_position + side, 0xFFFFFFFF, [player.get_rid()])).is_empty():
		side -= player.global_basis.x * 8.4
	cam.look_at_from_position(player.global_position + side, player.global_position.lerp(b.global_position, 0.5) + Vector3.UP * 0.5)
	await _save("_rope")
	player.set_third_person(false)
	player.camera.make_current()
	player.set_look(player.rotation.y + PI, -0.35)
	await _hold(Vector2(0, 1), 0.6)
	await _save("_rope_1st")
