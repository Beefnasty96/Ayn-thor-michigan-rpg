class_name RideTest
extends Node
## Automated check of riding.
##   godot --headless -- --ride=1 [--at=LON,LAT]     prints AUTOTEST ride lines
##   godot --headless -- --ride=rough                off road, into a building, into water
##   godot --headless -- --ride=circle --at=...      full lock at several speeds (use open ground)
##   godot --headless -- --ride=pad                  the same buttons as on the Thor
##   godot -- --ride=look --shot=out.png [--at=...]  saves views of the parked ATV
##   godot -- --ride=views --shot=out.png            saves views of riding it
##   godot -- --ride=flicker --shot=out.png          saves 6 pictures in a row at 10 m/s, in 4 directions: nothing but the world behind it may change

var main: Node3D
var player: Player
var streamer: WorldStreamer
var atv: ATV
var _shot := ""


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	streamer = main.streamer
	_shot = args.get("path", "")
	player.set_flying(false)
	await _wait(2.0)
	atv = main.atv
	if atv == null:
		print("AUTOTEST ride: FAILED no ATV was parked")
		get_tree().quit(1)
		return
	print("AUTOTEST ride parked: distance=%.1f frozen=%s wheels_down=%d gap=%.3f" % [
		player.global_position.distance_to(atv.global_position), atv.freeze, atv.on_ground, _gap()])
	if _shot != "":
		if args.ride == "look":
			await _portraits()
		elif args.ride == "flicker":
			await _flicker()
		else:
			await _ride_views()
		get_tree().quit()
		return
	if args.ride == "rough":
		await _rough()
		get_tree().quit()
		return
	if args.ride == "circle":
		await _circle()
		get_tree().quit()
		return
	if args.ride == "pad":
		await _gamepad()
		get_tree().quit()
		return
	# Walk up and get on.
	player.global_position = atv.global_transform * Vector3(-1.5, 0.3, 0)
	await _wait(0.3)
	print("AUTOTEST ride in reach: ", player.vehicle_in_reach() == atv)
	_to_road()
	atv.crashed.connect(func(change: float): print("AUTOTEST ride felt: a bump of %.1f m/s" % change))
	player.get_on(atv)
	await _wait(0.5)

	# Straight-line speed and brakes.
	var start := atv.global_position
	var t60 := await _until(func() -> bool: return atv.speed > 13.4, Vector2(0, -1), 8.0)
	await _hold(Vector2(0, -1), 3.0)
	var top := atv.speed
	var shifted := start.distance_to(atv.global_position)
	print("AUTOTEST ride gas: 0-30mph=%.1fs after=%.1f mph gap=%.3f tilt=%.0f moved=%.0f" % [t60, top * 2.237, _gap(), _tilt(), shifted])
	var before := atv.global_position
	var stop := await _until(func() -> bool: return atv.speed < 0.6, Vector2(0, 1), 10.0)
	print("AUTOTEST ride brake: %.1fs %.0fm tilt=%.0f" % [stop, before.distance_to(atv.global_position), _tilt()])
	await _hold(Vector2(0, 1), 1.5)
	print("AUTOTEST ride reverse: %.1f m/s" % atv.speed)

	# Full lock at walking pace and at speed: must stay on its wheels.
	var worst := 0.0
	for turn: float in [-1.0, 1.0]:
		player.auto_move = Vector2.ZERO
		_to_road()
		await _wait(0.5)
		await _hold(Vector2(0, -1), 2.5)
		var yaw := atv.heading()
		for _i in 120:
			player.auto_move = Vector2(turn, -1)
			await get_tree().physics_frame
			worst = maxf(worst, _tilt())
		print("AUTOTEST ride turn %+.0f: yaw change=%.0f deg speed=%.1f worst tilt=%.0f" % [
			turn, rad_to_deg(angle_difference(yaw, atv.heading())), atv.speed, worst])

	# A drop, to see it fly and land.
	player.auto_move = Vector2.ZERO
	_to_road()
	atv.global_position.y += 3.0
	atv.linear_velocity = -atv.global_transform.basis.z * 14.0
	await _wait(0.35)
	print("AUTOTEST ride air: air_time=%.2f" % atv.air_time)
	await _wait(2.5)
	print("AUTOTEST ride land: wheels_down=%d tilt=%.0f gap=%.3f" % [atv.on_ground, _tilt(), _gap()])

	# On its roof, it has to come back by itself.
	atv.linear_velocity = Vector3.ZERO
	atv.global_transform = Transform3D(Basis(Vector3.BACK, PI), atv.global_position + Vector3.UP * 1.3)
	await _wait(4.0)
	print("AUTOTEST ride rolled: tilt=%.0f wheels_down=%d" % [_tilt(), atv.on_ground])

	# Crossing the floating-origin line at speed.
	var shifts := [0]
	streamer.origin_shifted.connect(func(_o): shifts[0] += 1)
	var old := streamer.recenter_distance
	_to_road()
	await _hold(Vector2(0, -1), 2.0)
	var w0 := streamer.to_world(atv.global_position)
	var v0 := atv.speed
	streamer.recenter_distance = 1.0
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	streamer.recenter_distance = old
	print("AUTOTEST ride origin: shifts=%d jump=%.2f m speed %.1f -> %.1f rider=%.2f" % [shifts[0],
		w0.distance_to(streamer.to_world(atv.global_position)), v0, atv.speed,
		player.global_position.distance_to(atv.global_transform * atv.seat)])

	# Off again, and it parks itself.
	await _until(func() -> bool: return atv.speed < 0.6, Vector2(0, 1), 10.0)
	player.auto_move = Vector2.ZERO
	player.get_off()
	await _wait(2.5)
	print("AUTOTEST ride off: riding=%s on_floor=%s distance=%.2f parked=%s" % [player.vehicle != null,
		player.is_on_floor(), player.global_position.distance_to(atv.global_position), atv.freeze])
	get_tree().quit()


## Set the ATV down on the longest straight road nearby, pointing along it.
func _to_road() -> void:
	var w := streamer.to_world(player.global_position)
	var best := []
	var score := -INF
	for k: Vector2i in streamer._loaded:
		for rd in streamer._loaded[k].data.vec.get("roads", []):
			if rd.c not in ["residential", "tertiary", "secondary", "primary", "unclassified"] or rd.has("br"):
				continue
			var p: Array = rd.p
			var cnt := p.size() / 3
			var a := Vector2(p[0], p[1])
			var b := Vector2(p[cnt * 3 - 3], p[cnt * 3 - 2])
			var length := 0.0
			for q in cnt - 1:
				length += Vector2(p[q * 3], p[q * 3 + 1]).distance_to(Vector2(p[q * 3 + 3], p[q * 3 + 4]))
			if a.distance_to(b) < length * 0.998 or length < 80.0:
				continue
			var aw := Vector2(k.x * 1000.0 + a.x, (k.y + 1) * 1000.0 - a.y)
			var bw := Vector2(k.x * 1000.0 + b.x, (k.y + 1) * 1000.0 - b.y)
			var s := minf(length, 300.0) - aw.distance_to(w) * 0.5
			if s > score and streamer.has_surface(aw):
				score = s
				best = [aw, bw]
	if best.is_empty():
		return
	var d: Vector2 = (best[1] - best[0]).normalized()
	atv.place(best[0] + d * 12.0, atan2(-d.x, d.y))


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _hold(stick: Vector2, s: float) -> void:
	player.auto_move = stick
	await _wait(s)


func _until(done: Callable, stick: Vector2, limit: float) -> float:
	player.auto_move = stick
	var t := 0.0
	while not done.call() and t < limit:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	return t


func _tilt() -> float:
	return rad_to_deg(acos(clampf(atv.global_transform.basis.y.y, -1.0, 1.0)))


## Largest distance between a grounded tyre's lowest point and the drawn surface.
func _gap() -> float:
	var worst := 0.0
	for wh in atv.wheels:
		if not wh.grounded:
			continue
		var p := atv.global_transform * (wh.center - Vector3(0, wh.radius, 0))
		var s := streamer.surface_at(streamer.to_world(p), p.y + 0.3)
		if not s.is_empty() and absf(p.y - float(s[0])) > absf(worst):
			worst = p.y - float(s[0])
	return worst


func _view(suffix: String, third: bool) -> void:
	player.set_third_person(third)
	for _i in 2:
		await get_tree().process_frame
	_save(suffix)


func _save(suffix: String) -> void:
	get_viewport().get_texture().get_image().save_png(_shot.replace(".png", suffix + ".png"))
	print("Saved screenshot ", suffix)


func _ride_views() -> void:
	_to_road()
	player.get_on(atv)
	await _hold(Vector2(0, -1), 1.6)
	await _view("_1st", false)
	await _view("_3rd", true)
	await _hold(Vector2(-0.8, -1), 0.5)
	await _view("_turn", true)
	await _view("_turn_1st", false)
	player.auto_move = Vector2.ZERO
	_to_road()
	atv.global_position.y += 3.0
	atv.linear_velocity = -atv.global_transform.basis.z * 14.0
	player.third_person = true
	await _wait(0.2)
	player._ride_yaw = 2.2
	await _view("_air", true)


func _flicker() -> void:
	_to_road()
	player.get_on(atv)
	await _wait(1.0)
	main.hud.visible = false
	main.prompt.modulate.a = 0.0
	atv.freeze = true
	await _wait(0.5)
	atv.set_physics_process(false)
	var start := atv.global_transform
	for third: bool in [false, true]:
		player.set_third_person(third)
		atv._pose(0.1)
		for turn in 4:
			atv.global_transform = Transform3D(Basis(Vector3.UP, turn * PI * 0.5 + 0.3) * start.basis, start.origin)
			for n in 6:
				atv.global_position -= atv.global_transform.basis.z * 0.167
				await get_tree().process_frame
				await get_tree().process_frame
				_save("_%s%d_%d" % ["3rd" if third else "1st", turn, n])


func _portraits() -> void:
	main.hud.visible = false
	main.prompt.modulate.a = 0.0
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.make_current()
	for v in [["_front", Vector3(-1.9, 1.35, -3.0)], ["_side", Vector3(-3.8, 0.9, 0.0)], ["_back", Vector3(2.2, 1.5, 3.0)], ["_top", Vector3(-0.8, 4.2, -0.6)]]:
		cam.global_position = atv.global_transform * v[1]
		cam.look_at(atv.global_position + Vector3.UP * 0.52)
		for _i in 3:
			await get_tree().process_frame
		_save(v[0])
	cam.queue_free()
	player.camera.make_current()
	main.hud.visible = true
	main.prompt.modulate.a = 1.0


## Cross country flat out on changing headings, then a building, then the nearest lake.
func _rough() -> void:
	atv.crashed.connect(func(change: float): print("AUTOTEST ride felt: a bump of %.1f m/s" % change))
	player.get_on(atv)
	var worst := 0.0
	var air := 0.0
	var sunk := 0.0
	var rights := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var far := 0.0
	for leg in 12:
		var from := atv.global_position
		player.auto_move = Vector2(rng.randf_range(-0.6, 0.6), -1)
		for _i in 120:
			await get_tree().physics_frame
			worst = maxf(worst, _tilt())
			air = maxf(air, atv.air_time)
			var s := streamer.surface_at(streamer.to_world(atv.global_position), INF)
			if not s.is_empty():
				sunk = minf(sunk, atv.global_position.y - float(s[0]))
			if _tilt() > 80.0:
				rights += 1
		far += from.distance_to(atv.global_position)
		if atv.speed < 2.0:
			await _hold(Vector2(1, 1), 1.0)
	print("AUTOTEST ride rough: %.0f m, worst tilt=%.0f, frames past 80 deg=%d, longest air=%.2fs, lowest=%.2f m" % [far, worst, rights, air, sunk])

	var w := streamer.to_world(player.global_position)
	var f := streamer.find_kind(w, "house")
	if not f.is_empty():
		var d: Dictionary = streamer.door_of(f.k, f.bi)
		var c: Vector2 = d.c - Vector2(d.in) * 14.0
		var dir: Vector2 = d.in
		atv.place(Vector2(f.k.x * 1000.0 + c.x, (f.k.y + 1) * 1000.0 - c.y), atan2(-dir.x, -dir.y))
		await _hold(Vector2(0, -1), 3.0)
		var p := streamer.to_world(atv.global_position)
		var depth := (Vector2(p.x - f.k.x * 1000.0, (f.k.y + 1) * 1000.0 - p.y) - Vector2(d.c)).dot(dir)
		print("AUTOTEST ride wall: stopped %.2f m in front of the wall, speed=%.1f tilt=%.0f" % [-depth, atv.speed, _tilt()])
		player.auto_move = Vector2.ZERO
		await _wait(0.3)
		var left := atv.global_position
		player.get_off()
		await _wait(0.5)
		print("AUTOTEST ride wall off: the ATV moved %.2f m when left" % left.distance_to(atv.global_position))
		print("AUTOTEST ride wall off: on_floor=%s distance=%.2f" % [player.is_on_floor(), player.global_position.distance_to(atv.global_position)])
		player.get_on(atv)

	# Water: find the shore along some direction and ride in.
	w = streamer.to_world(player.global_position)
	for turn in 16:
		var a := TAU * turn / 16.0
		var dir := Vector2(sin(a), cos(a))
		for step in range(10, 900, 5):
			var at := w + dir * step
			var wt := streamer.water_at(at)
			var level := NAN if wt.is_empty() else wt[0]
			if is_nan(level) or level - streamer.height_at(at) < 1.0:
				continue
			var shore := at - dir * 12.0
			atv.place(shore, atan2(-dir.x, dir.y))
			await _hold(Vector2(0, -1), 6.0)
			print("AUTOTEST ride water: depth=%.2f lake bed %.1f m down speed=%.1f tilt=%.0f" % [atv.water_depth,
				level - streamer.height_at(streamer.to_world(atv.global_position)), atv.speed, _tilt()])
			await _hold(Vector2(0, 1), 9.0)
			print("AUTOTEST ride water back out: depth=%.2f moved %.0f m from the shore start" % [atv.water_depth, shore.distance_to(streamer.to_world(atv.global_position))])
			return
	print("AUTOTEST ride water: none near")


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _wait(0.1)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _gamepad() -> void:
	# Out in the street, then again under a roof, where it must refuse.
	var home := player.global_position
	player.global_position += player.global_transform.basis.x * 12.0 + Vector3.UP
	await _wait(1.0)
	print("AUTOTEST pad far: reach=%s distance=%.1f" % [player.vehicle_in_reach() != null, player.global_position.distance_to(atv.global_position)])
	await _press(JOY_BUTTON_DPAD_UP)
	await _wait(1.0)
	print("AUTOTEST pad D-pad up: distance=%.1f" % player.global_position.distance_to(atv.global_position))
	var f := streamer.find_kind(streamer.to_world(home), "house")
	var d: Dictionary = streamer.door_of(f.k, f.bi)
	var c: Vector2 = Vector2(d.c) + Vector2(d.in) * 2.5
	player.global_position = streamer.to_scene(Vector2(f.k.x * 1000.0 + c.x, (f.k.y + 1) * 1000.0 - c.y), float(d.floor) + 0.2)
	await _wait(2.0)
	# It may only appear out through the open door, never inside.
	var brought: bool = main.bring_atv()
	var above := PhysicsRayQueryParameters3D.create(atv.global_position + Vector3.UP * 1.5,
		atv.global_position + Vector3.UP * 60.0, 1, [atv.get_rid()])
	above.hit_back_faces = true
	print("AUTOTEST pad from indoors: brought=%s under a roof=%s" % [brought,
		not atv.get_world_3d().direct_space_state.intersect_ray(above).is_empty()])
	player.global_position = atv.global_transform * Vector3(-1.4, 0.3, 0)
	await _wait(0.3)
	await _press(JOY_BUTTON_X)
	print("AUTOTEST pad X: riding=%s" % (player.vehicle == atv))
	_to_road()
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(2.0)
	var yaw := atv.heading()
	print("AUTOTEST pad RT: speed=%.1f" % atv.speed)
	_axis(JOY_AXIS_LEFT_X, -1.0)
	await _wait(1.0)
	print("AUTOTEST pad stick left: turned left %.0f deg" % rad_to_deg(angle_difference(yaw, atv.heading())))
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _press(JOY_BUTTON_RIGHT_STICK)
	print("AUTOTEST pad R3: third person=%s" % player.third_person)
	await _press(JOY_BUTTON_Y)
	print("AUTOTEST pad Y while riding: flying=%s" % player.flying)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(4.0)
	print("AUTOTEST pad LT: speed=%.1f" % atv.speed)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _press(JOY_BUTTON_X)
	await _wait(0.5)
	print("AUTOTEST pad X: riding=%s on_floor=%s camera at %s" % [player.vehicle != null, player.is_on_floor(), player.camera.position])
	await _press(JOY_BUTTON_A)
	print("AUTOTEST pad A on foot: rising=%s" % (player.velocity.y > 0.5))


## Hold full lock from different speeds: how hard it turns, and whether the tail comes round.
func _circle() -> void:
	player.get_on(atv)
	var w := streamer.to_world(atv.global_position)
	for run_up: float in [0.5, 1.5, 3.0, 5.0]:
		for hand in [false, true]:
			player.auto_move = Vector2.ZERO
			atv.place(w, 0.0)
			await _hold(Vector2(0, -1), run_up)
			var v0 := atv.speed
			var worst := 0.0
			var slide := 0.0
			var yaw := atv.heading()
			for _i in 90:
				player.auto_move = Vector2(1, -0.6)
				if hand:
					Input.action_press("handbrake")
				await get_tree().physics_frame
				worst = maxf(worst, _tilt())
				var v := atv.linear_velocity
				if v.length() > 2.0:
					slide = maxf(slide, absf(rad_to_deg(angle_difference(atan2(-v.x, -v.z), atv.heading()))))
			Input.action_release("handbrake")
			print("AUTOTEST ride circle%s: from %.0f m/s turned %.0f deg in 1.5 s, end %.0f m/s, slide=%.0f deg, tilt=%.0f, road=%s" % [
				" handbrake" if hand else "", v0, rad_to_deg(angle_difference(yaw, atv.heading())), atv.speed, slide, worst, atv.on_road])
