class_name DigTest
extends Node
## Checks of digging and basements.
##   --dig=views --at=LON,LAT --shot=out.png     pictures of a pit, a tunnel and a pile of dirt
##   --dig=1             (headless) digs with the buttons of the Thor, falls in, climbs out, walks into a basement
##   --dig=time          (headless) how long a shovelful and a basement take
##   --dig=ride          (headless) the ATV over holes and heaps
##   --dig=shovel --shot=out.png [--third=1]     the shovel in the hands, through each move
##   --dig=beside --shot=out.png [--skip=2]      ... and of a trench along a house
##   --dig=cellar --shot=out.png [--kind=bar] [--skip=2 or --bi=1197] [--lamp=1]     ... and of the basement of a building near there

var main: Node3D
var player: Player
var streamer: WorldStreamer
var digs: Digs
var _bad := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	streamer = main.streamer
	digs = streamer.digs
	player.set_flying(true)
	for _f in 10:
		await get_tree().physics_frame
	match String(args.dig):
		"views":
			await _views(args)
		"beside":
			await _beside(args)
		"cellar":
			await _cellar(args)
		"time":
			await _time()
		"ride":
			await _ride()
			print("AUTOTEST dig ride: %s" % ("FAILED" if _bad > 0 else "all ok"))
		"shovel":
			await _shovel_views(args)
		_:
			await _play()
			print("AUTOTEST dig: %s" % ("FAILED" if _bad > 0 else "all ok"))
	if _bad > 0:
		print("DIG: %d problems" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("DIG %s: %s" % ["ok" if ok else "PROBLEM", what])
	if not ok:
		_bad += 1


## Wait until the ground is up to date.
func _settle() -> void:
	while digs.pending() > 0:
		await get_tree().process_frame
	for _f in 3:
		await get_tree().physics_frame


## The nearest place with `room` meters of ground to dig all around, from the player on.
func _open_spot(room: float) -> Vector3:
	var here := streamer.to_world(player.global_position)
	for ring in 60:
		for q in maxi(ring * 6, 1):
			var w := here + Vector2.from_angle(TAU * q / maxi(ring * 6, 1)) * ring * 4.0
			var ok := not is_nan(streamer.height_at(w))
			for e in 17:
				if ok:
					var o := w + (Vector2.from_angle(TAU * e / 8.0) * room * (0.5 if e < 8 else 1.0) if e < 16 else Vector2.ZERO)
					var z := streamer.height_at(o)
					ok = not is_nan(z) and _trees(streamer.to_scene(o, z)) == 0 and digs.refusal(streamer.to_scene(o, z)) == "" and not digs.near_building(streamer.to_scene(o, z))
			if ok:
				return streamer.to_scene(w, streamer.height_at(w))
	return Vector3.INF


## Trees around a place, whose roots hold the ground.
func _trees(at: Vector3) -> int:
	var k := streamer.tile_of(streamer.to_world(at))
	var p := streamer.to_tile(k, at)
	var n := 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			n += streamer._loaded[k].trunks.get(Vector2i(int(p.x / Digs.S) + x, int(p.z / Digs.S) + y), []).filter(func(t): return t.distance_to(Vector2(p.x, p.z)) < 3.0).size()
	return n


## A shovelful at a place seen from `at`: east, up, south.
func _dig(at: Vector3, off: Vector3, r := 0.62, add := false) -> void:
	digs.dig(at + off, r, add)


func _save(path: String, name: String, from: Vector3, to: Vector3) -> void:
	player.global_position = from - Player.EYE
	var d := (to - from).normalized()
	player.set_look(atan2(-d.x, -d.z), asin(d.y))
	for _f in 6:
		await get_tree().process_frame
	path = path.replace(".png", "_%s.png" % name)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)


func _views(args: Dictionary) -> void:
	main.hud.visible = false
	player.set_physics_process(false)
	var at := _open_spot(8.0)
	player.global_position = at
	print("DIG at ", main._world_to_lonlat(streamer.to_world(at)))
	main.cover.grow_now()
	for _f in 30:
		await get_tree().process_frame
	await _save(args.path, "before", at + Vector3(4.5, 2.6, 4.5), at)
	var t := Time.get_ticks_msec()
	var n := 0
	for y in 7:
		for q in 5:
			_dig(at, Vector3((q % 3) * 0.7 - 0.7, 0.28 - y * 0.4, (q / 3) * 0.7 - 0.3), PlayerShovel.BITE)
			n += 1
	# A tunnel to the north, heaps of dirt to the west.
	for q in 10:
		for y in 3:
			_dig(at, Vector3(0.12 * sin(q * 1.3), -2.05 + y * 0.55, -1.2 - q * 0.5), PlayerShovel.BITE + PlayerShovel.WIDER)
			n += 1
	for q in 9:
		_dig(at, Vector3(-3.6 + 0.7 * (q % 3) - 0.3 * (q / 3), -0.28 + 0.2 * (q / 4), 0.9 * (q / 3) - 0.9), PlayerShovel.BITE, true)
		n += 1
	while digs.pending() > 0:
		OS.delay_msec(1)
		digs.update()
	print("DIG %d shovelfuls in %d ms" % [n, Time.get_ticks_msec() - t])
	for _f in 30:
		await get_tree().process_frame
	await _save(args.path, "pit", at + Vector3(4.2, 2.6, 4.2), at + Vector3(-0.6, -0.6, 0))
	await _save(args.path, "heap", at + Vector3(-1.4, 1.7, 3.6), at + Vector3(-3.4, 0.2, 0.0))
	await _save(args.path, "in", at + Vector3(0.0, -0.9, 1.0), at + Vector3(0, -1.6, -4))
	await _save(args.path, "out", at + Vector3(0.0, -1.2, -5.0), at + Vector3(0, -0.9, 3))
	player.lamp.visible = true
	await _save(args.path, "lamp", at + Vector3(0.0, -1.1, -1.6), at + Vector3(0, -1.6, -6))


func _beside(args: Dictionary) -> void:
	main.hud.visible = false
	player.set_physics_process(false)
	for e: Array in _with_cellar("house").slice(int(args.get("skip", "0"))):
		var here: Dictionary = streamer._loaded[e[1]]
		var ring: PackedVector2Array = here.occ.rings[e[2]]
		var tile: Vector3 = here.node.global_position
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			var out := Vector2(b.y - a.y, a.x - b.x).normalized()
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.3, ring):
				out = -out
			var clear := a.distance_to(b) > 5.0
			for n in 6:
				var p := (a + b) * 0.5 + out * n * 0.9
				var spot := tile + Vector3(p.x, 0, p.y)
				spot.y = streamer.height_at(streamer.to_world(spot))
				clear = clear and digs.refusal(spot) == "" and _trees(spot) == 0 and (n < 2 or not digs.near_building(spot))
			if not clear:
				continue
			var mid := (a + b) * 0.5
			var at := tile + Vector3(mid.x, 0, mid.y)
			at.y = streamer.height_at(streamer.to_world(at + Vector3(out.x, 0, out.y)))
			var along := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
			var away := Vector3(out.x, 0, out.y)
			player.global_position = at + away * 4.0
			main.cover.grow_now()
			for m in 7:
				for y in 4:
					_dig(at, away * 0.5 + along * (m * 0.55 - 1.7) + Vector3.UP * (0.2 - y * 0.42), PlayerShovel.BITE)
			await _settle()
			await _save(args.path, "beside", at + away * 3.4 + along * 2.0 + Vector3.UP * 1.9, at - Vector3.UP * 0.6)
			return


func _shovel_views(args: Dictionary) -> void:
	main.hud.visible = false
	var at := _open_spot(8.0)
	player.set_flying(false)
	player.global_position = at + Vector3.UP * 0.05
	player.set_look(0.0, -0.55)
	var tool: PlayerShovel = main.shovel
	main.gun.put(false)
	tool.put(true)
	main.cover.grow_now()
	for _f in 20:
		await get_tree().process_frame
	tool._raise = 1.0
	player.set_physics_process(false)
	var third := args.has("third")
	player.set_third_person(third)
	if third:
		tool._far_hold.weight = 1.0
		player.camera.top_level = true
		player.body.visible = true
		var from := at + Vector3(1.9, 1.5, -1.7)
		player.camera.global_transform = Transform3D(Basis.IDENTITY, from).looking_at(at + Vector3(0, 0.85, -0.4))
	for m: Array in [["shovel_ready", 0.0], ["shovel_dig", 0.17], ["shovel_dig", 0.31], ["shovel_dig", 0.46], ["shovel_dig", 0.60], ["shovel_dig", 0.72], ["shovel_dig", 0.84], ["shovel_fill", 0.24], ["shovel_fill", 0.40],
			["shovel_fill", 0.59], ["shovel_fill", 0.74], ["shovel_hit", 0.30], ["shovel_hit", 0.46], ["shovel_hit", 0.60]]:
		for h: HoldLayer in [tool._near_hold, tool._far_hold]:
			h.hold(m[0], 0.0, true)
			h._fade = 1.0
			h.time = h.length() * m[1]
			h.pause = 100.0
		tool._landed = true
		tool._digging = true
		for _f in 3:
			await get_tree().process_frame
		var path := String(args.path).replace(".png", "_%s_%02d.png" % [m[0], int(m[1] * 100)])
		get_viewport().get_texture().get_image().save_png(path)
		print("Saved screenshot ", path)


# ------------------------------------------------------------------ the whole thing, with buttons

func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		for _f in 4:
			await get_tree().physics_frame


func _wait(s: float) -> void:
	for _f in int(s * 60.0):
		await get_tree().physics_frame


func _face(p: Vector3) -> void:
	var d := (p - player.camera.global_position).normalized()
	player.set_look(atan2(-d.x, -d.z), asin(clampf(d.y, -0.999, 0.999)))


## Hold a trigger until so many shovelfuls were moved, looking at each place in turn. How many it took.
func _work_at(places: Array, axis := JOY_AXIS_TRIGGER_RIGHT) -> int:
	var done := [0]
	var count := func(_a, _v, _add): done[0] += 1
	digs.changed.connect(count)
	_axis(axis, 1.0)
	for p: Vector3 in places:
		var before: int = done[0]
		for _f in 200:
			_face(p)
			await get_tree().physics_frame
			if done[0] > before:
				break
	_axis(axis, 0.0)
	await _wait(1.2)
	digs.changed.disconnect(count)
	return done[0]


## Meters to the wall in the north.
func _wall() -> float:
	var wall: Dictionary = main.bullets.ray(player.global_position + Vector3.UP, player.global_position + Vector3(0, 1, -5), [player.get_rid()])
	return INF if wall.is_empty() else player.global_position.z - (wall.position as Vector3).z


func _depth() -> float:
	return streamer.height_at(streamer.to_world(player.global_position)) - player.global_position.y


func _play() -> void:
	var said := []
	var tool: PlayerShovel = main.shovel
	tool.said.connect(func(s): said.append(s))
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	var at := _open_spot(9.0)
	if at == Vector3.INF:
		_check(false, "nowhere to dig around here")
		return
	player.set_flying(false)
	player.global_position = at + Vector3.UP * 0.1
	await _wait(0.8)
	_check(player.is_on_floor() and absf(_depth()) < 0.1, "stands on the ground, %.2f m from it" % _depth())
	for _q in 2:
		await _press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.5)
	_check(tool.out and not main.gun.out and not main.axe.out and tool.arms.visible, "D-pad right twice takes the shovel")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(0.5)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_check(said.size() == 1, "nothing to put down yet: %s" % [said])

	# Down: the ground around the feet, again and again.
	var ring := []
	for q in 24:
		ring.append(Vector3(sin(q * TAU / 6.0) * 0.5 * float(q % 4 != 0), -1.0, cos(q * TAU / 6.0) * 0.5 * float(q % 4 != 0)))
	var n := 0
	for o: Vector3 in ring:
		n += await _work_at([player.global_position + o])
		if _depth() > 1.6:
			break
	var deep := _depth()
	_check(deep > 1.2, "%d shovelfuls: %.2f m deep, %.0f shovelfuls of dirt" % [n, deep, tool.dirt])
	_check(player.is_on_floor(), "stands in the hole")
	print("DIG daylight in the hole %.2f" % streamer.daylight_at(player.global_transform * Player.EYE))

	# The last shovelful may have gone deeper than anybody can climb: some dirt back, as a player would.
	for _q in 4:
		if _depth() < Player.LEDGE - 0.15:
			break
		await _work_at([player.global_position + Vector3(0.1, -0.5, 0)], JOY_AXIS_TRIGGER_LEFT)
		print("DIG too deep, some dirt back: %.2f m deep" % _depth())
	deep = _depth()

	# A wall holds, and the way out is a climb.
	player.set_look(0.0, 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait(1.5)
	_check(_depth() > deep - 0.75, "walking doesn't get out of it: %.2f m deep" % _depth())
	await _press(JOY_BUTTON_A)
	await _wait(2.0)
	if _depth() > 0.25:
		var line := ""
		for q in 10:
			var p := player.global_position + Vector3(0, 0, -0.4 - 0.14 * q)
			var s := streamer.surface_at(streamer.to_world(p), player.global_position.y + Player.LEDGE + 0.2)
			line += " %.2f(%.2f)%s" % [s[0] - player.global_position.y, s[1].y, "" if player._room_at(Vector3(p.x, s[0] + 0.06, p.z)) else "x"]
		print("DIG edge:%s; %s %s, up %s" % [line, player.is_on_floor(), player.is_on_wall(), player.test_move(player.global_transform, Vector3.UP * 0.8)])
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_check(_depth() < 0.25 and player.is_on_floor(), "A climbs out: %.2f m deep, %.1f m away" % [_depth(), player.global_position.distance_to(at)])

	# Deeper, and a tunnel from the bottom.
	player.global_position = at - Vector3.UP * (deep - 0.2)
	await _wait(0.6)
	for o: Vector3 in ring:
		if _depth() > 2.9:
			break
		n += await _work_at([player.global_position + o])
	deep = _depth()
	await _press(JOY_BUTTON_A)
	await _wait(0.8)
	_check(_depth() > deep - 0.1, "%.2f m is too deep to climb out" % deep)
	var from := player.global_position
	var dug := 0
	for q in 5:
		# At the wall: its foot, its middle and above the head.
		var ahead := player.global_position + Vector3(0, 0, -minf(_wall(), 2.0))
		dug += await _work_at([ahead + Vector3(0, 0.3, 0), ahead + Vector3(0, 1.0, 0), ahead + Vector3(0, 1.6, 0)])
		player.set_look(0.0, 0.0)
		_axis(JOY_AXIS_LEFT_Y, -1.0)
		await _wait(0.5)
		_axis(JOY_AXIS_LEFT_Y, 0.0)
	var eye := player.global_transform * Player.EYE
	var over := digs.surface(streamer.tile_of(streamer.to_world(eye)), streamer.to_tile(streamer.tile_of(streamer.to_world(eye)), eye).x, streamer.to_tile(streamer.tile_of(streamer.to_world(eye)), eye).z, INF)
	print("DIG tunnel: %d shovelfuls, went %.1f m, %.2f m deep, ground above at %.2f m over the eyes, daylight %.2f" % [dug, from.z - player.global_position.z, _depth(),
		(float(over[0]) - eye.y) if not over.is_empty() else INF, streamer.daylight_at(eye)])
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait(1.0)
	var gap := _wall()
	if gap > 1.1:
		var f := player.global_position
		for x: float in [-0.3, 0.0, 0.3]:
			var line := ""
			for q in 14:
				var a := f + Vector3(x, 1.0, -q * 0.2)
				var lo: Dictionary = main.bullets.ray(a, a + Vector3.DOWN * 3.0, [player.get_rid()])
				var hi: Dictionary = main.bullets.ray(a, a + Vector3.UP * 5.0, [player.get_rid()])
				line += " %.2f/%.2f" % [lo.position.y - f.y if not lo.is_empty() else -9.0, hi.position.y - f.y if not hi.is_empty() else 9.0]
			print("DIG profile at %.1f:%s" % [x, line])
		for q in player.get_slide_collision_count():
			var c := player.get_slide_collision(q)
			print("DIG touches %s normal %s" % [c.get_position() - f, c.get_normal()])
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_check(from.z - player.global_position.z > 0.8 and _depth() > 1.5 and gap < 1.1, "walks to the end of the tunnel: %.1f m, the wall is %.2f m ahead" % [from.z - player.global_position.z, gap])

	# Dirt back under the feet, up to the top.
	player.global_position = at - Vector3.UP * (deep - 0.2)
	await _wait(0.6)
	var had := tool.dirt
	n = 0
	for _q in 20:
		if n >= 16 or _depth() <= 0.2:
			break
		n += await _work_at([player.global_position + Vector3(0.15 * (n % 3 - 1), -0.5, 0.15 * (n % 2))], JOY_AXIS_TRIGGER_LEFT)
	_check(_depth() < 0.4 and tool.dirt < had, "%d shovelfuls put down: %.2f m deep, %.0f of %.0f left, %s" % [n, _depth(), tool.dirt, had, said.slice(1)])

	# Zombies: hit, not dug.
	player.global_position = at + Vector3(5.0, 0.3, 0)
	await _wait(0.6)
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(streamer, "zombie_man")
	z.set_process(false)
	z.actor.play("idle", 0.0)
	z.stand(player.global_position + Vector3(0, 0.1, -1.2), PI)
	var hits := []
	tool.landed.connect(func(r): hits.append(r))
	await _wait(0.1)
	for _q in 8:
		if z.dead:
			break
		_face(z.actor.bone_place("head") * z.actor.brain)
		_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _wait(0.2)
		_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _wait(1.0)
	_check(z.dead and not hits.is_empty() and hits.all(func(r): return r.get("severed", "") == ""), "%d hits to the head: dead %s, %s" % [hits.size(), z.dead, hits.slice(-1)])
	z.queue_free()

	await _refusals(said)
	await _down_the_stairs()


## Road, house floor and wall: not with a shovel.
func _refusals(said: Array) -> void:
	var road := Vector3.INF
	var here := streamer.to_world(player.global_position)
	for r in 60:
		for q in 12:
			var w := here + Vector2.from_angle(TAU * q / 12.0) * r * 4.0
			var s := streamer.surface_at(w, INF)
			if road == Vector3.INF and not s.is_empty() and s[2]:
				road = streamer.to_scene(w, s[0])
	if road != Vector3.INF:
		player.global_position = road + Vector3.UP * 0.1
		await _wait(0.5)
		said.clear()
		await _swing_once(player.global_position + Vector3(0.0, 0.0, -0.6))
		_check(said == [Digs.PAVED] or said == ["That is too hard to dig"], "a road: %s" % [said])
	var it := await _some_inside()
	if not it.is_empty():
		player.set_flying(false)
		await _wait(0.5)
		said.clear()
		await _swing_once(player.global_position + Vector3(0.0, 0.0, -0.6))
		_check(said.size() == 1 and digs.pending() == 0, "a floor: %s" % [said])


func _swing_once(p: Vector3) -> void:
	_face(p)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(0.2)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _wait(1.2)


var _walk: Dictionary

func _some_inside() -> Dictionary:
	for e: Array in _with_cellar("house").slice(0, 6):
		player.set_flying(true)
		_walk = await _go_in(e[1], e[2])
		if not _walk.is_empty():
			return _walk
	return {}


## Walk down into a basement and up again.
func _down_the_stairs() -> void:
	if _walk.is_empty():
		_check(false, "a basement to walk into")
		return
	var c: Dictionary = _walk.cellar
	var tile: Vector3 = streamer._loaded[_walk.k].node.global_position
	var down := Vector3(c.dir.x, 0, c.dir.y)
	var top := tile + Vector3(c.top.x, float(c.floor), c.top.y)
	await _settle()
	player.set_flying(false)
	player.global_position = top - down * 0.35 + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	await _wait(0.3)
	var floor_y := player.global_position.y
	player.set_look(atan2(-down.x, -down.z), 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait((float(c.length) + 1.0) / Player.WALK_SPEED + 0.6)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.3)
	var went := floor_y - player.global_position.y
	_check(player.is_on_floor() and went > 2.3, "down the stairs: %.2f m, light %.2f" % [went, streamer.daylight_at(player.global_transform * Player.EYE)])
	player.set_look(atan2(down.x, down.z), 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait((float(c.length) + 1.5) / Player.WALK_SPEED + 0.6)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.3)
	_check(absf(floor_y - player.global_position.y) < 0.15, "and up again: %.2f m below the floor" % (floor_y - player.global_position.y))


## Work off what is asked for, one at a time. [[ms until it is done, ms of that on the main thread]], sorted.
func _timed(jobs: Array) -> Array:
	var all := []
	for job: Callable in jobs:
		job.call()
		var from := Time.get_ticks_usec()
		var busy := 0
		while digs.pending() > 0:
			var t := Time.get_ticks_usec()
			digs.update()
			busy = maxi(busy, Time.get_ticks_usec() - t)
			OS.delay_usec(200)
		all.append([(Time.get_ticks_usec() - from) / 1000.0, busy / 1000.0])
		await get_tree().process_frame
	return all


func _time() -> void:
	var at := _open_spot(8.0)
	var jobs := []
	for q in 40:
		jobs.append(_dig.bind(at, Vector3((q % 5) * 0.6 - 1.2, 0.2 - (q / 10) * 0.45, (q / 5 % 2) * 0.7), PlayerShovel.BITE))
	var houses := []
	for e: Array in _with_cellar("house").slice(20, 50):
		var here: Dictionary = streamer._loaded[e[1]]
		var plan: Dictionary = here.doors[e[2]]
		houses.append(digs.open_cellar.bind("time_%d" % e[2], e[1], here.occ.rings[e[2]], float(plan.floor) - float(plan.cellar.depth)))
	for what: Array in [["a shovelful", await _timed(jobs)], ["a basement", await _timed(houses)]]:
		for q in 2:
			var list: Array = what[1].map(func(e): return e[q])
			list.sort()
			print("DIG %s takes %.1f ms, at most %.1f %s" % [what[0], list[list.size() / 2], list.back(), "until it is there" if q == 0 else "on the main thread"])


## The ATV drives into a pit and over heaps, and drops when somebody digs under it.
func _ride() -> void:
	await _wait(1.5)
	var atv: Vehicle = main.atv
	var at := _open_spot(9.0)
	player.set_flying(false)
	player.global_position = at + Vector3(0, 0.2, 7.0)
	atv.place(streamer.to_world(at), 0.0)
	await _wait(2.0)
	var y := atv.global_position.y
	_check(atv.freeze, "parked")
	for q in 16:
		_dig(at, Vector3((q % 4) * 0.6 - 0.9, 0.2 - 0.3 * float(q % 2), (q / 4) * 0.8 - 1.2), PlayerShovel.BITE)
	await _settle()
	await _wait(2.5)
	_check(atv.global_position.y < y - 0.4 and atv.global_position.y > y - 1.6, "dug out under it: %.2f m lower, %d wheels down" % [y - atv.global_position.y, atv.on_ground])
	# A ditch across the way, a heap after it.
	atv.place(streamer.to_world(at + Vector3(5.5, 0, 6.5)), 0.0)
	for q in 7:
		_dig(at + Vector3(5.5, 0, 0), Vector3(q * 0.5 - 1.5, 0.1, 1.5), PlayerShovel.BITE)
		_dig(at + Vector3(5.5, 0, 0), Vector3(q * 0.5 - 1.5, -0.25, -3.0), PlayerShovel.BITE, true)
	await _settle()
	player.get_on(atv)
	await _wait(0.4)
	var from := atv.global_position
	player.auto_move = Vector2(0, -1)
	var lowest := INF
	var highest := -INF
	for _f in 150:
		await get_tree().physics_frame
		var h := atv.global_position.y - streamer.height_at(streamer.to_world(atv.global_position))
		lowest = minf(lowest, h)
		highest = maxf(highest, h)
	player.auto_move = Vector2.ZERO
	_check(from.distance_to(atv.global_position) > 9.0 and lowest > -1.3 and lowest < 0.0 and highest > 0.15, "over a ditch and a heap: went %.1f m, %.2f to %.2f m from the old ground" % [from.distance_to(atv.global_position), lowest, highest])


# ------------------------------------------------------------------ basements

## The buildings of a kind with a basement, nearest first: [[distance, tile, building]].
func _with_cellar(kind: String) -> Array:
	var out := []
	var w := streamer.to_world(player.global_position)
	for k: Vector2i in streamer._loaded:
		var doors: Array = streamer._loaded[k].get("doors", [])
		for bi in doors.size():
			if doors[bi].has("cellar") and String(doors[bi].kind) == kind:
				out.append([streamer._local(k, w).distance_to(doors[bi].c), k, bi])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


## Go to a building and wait until its inside is there. {} if it has no basement after all.
func _go_in(k: Vector2i, bi: int) -> Dictionary:
	var d := streamer.door_of(k, bi)
	var inside: Vector2 = d.c + d.in * 1.2
	player.global_position = streamer.to_scene(Vector2(k.x * WorldStreamer.TILE + inside.x, (k.y + 1) * WorldStreamer.TILE - inside.y), float(d.floor) + 0.1)
	player.velocity = Vector3.ZERO
	streamer.update_interiors_now()
	var key := "%d_%d_%d" % [k.x, k.y, bi]
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 40000:
		await get_tree().process_frame
		var it: Dictionary = streamer._interiors.get(key, {})
		if it.get("node") != null and (it.has("containers") or not it.has("cellar")) and streamer.interiors_pending() == 0:
			return it if it.has("cellar") else {}
	return {}


## A place in a tile, given in the frame of a building.
func _in_frame(it: Dictionary, f: Vector2, y: float) -> Vector3:
	var p: Vector2 = it.homes[0].room.frame.to_uv(f)
	return streamer._loaded[it.k].node.global_position + Vector3(p.x, y, p.y)


func _cellar(args: Dictionary) -> void:
	main.hud.visible = false
	player.set_physics_process(false)
	var list := _with_cellar(args.get("kind", "house"))
	print("DIG %d with a basement" % list.size())
	var it := {}
	if args.has("bi"):
		list = list.filter(func(e): return e[2] == int(args.bi))
	for e: Array in list.slice(int(args.get("skip", "0"))):
		it = await _go_in(e[1], e[2])
		if not it.is_empty():
			print("DIG basement of building %s, %.0f m away" % [e.slice(1), e[0]])
			break
	if it.is_empty():
		return
	var c: Dictionary = it.cellar
	var tile: Vector3 = streamer._loaded[it.k].node.global_position
	var top := tile + Vector3(c.top.x, float(c.floor), c.top.y)
	var down := Vector3(c.dir.x, 0, c.dir.y)
	await _save(args.path, "door", top - down * 0.1 + Vector3.UP * 1.65, top + down * 2.2 - Vector3.UP * 0.1)
	await _save(args.path, "stairs", top + down * 0.6 + Vector3.UP * 1.65, top + down * 4.0 - Vector3.UP * 1.4)
	player.lamp.visible = args.has("lamp")
	var n := 0
	for e: Dictionary in it.homes:
		if int(e.k) >= 0:
			continue
		var s: RoomSurvey = e.room
		print("DIG room %s %s" % [s.role, s.box])
		var best := s.box.get_center()
		for q: Vector2 in s.reach.spots():
			if q.distance_to(s.box.position) < best.distance_to(s.box.position):
				best = q
		var far := s.box.end if best.distance_to(s.box.end) > 1.5 else s.box.get_center()
		await _save(args.path, "%d_%s" % [n, s.role], _in_frame(it, best, float(e.z) + 1.65), _in_frame(it, far, float(e.z) + 0.7))
		n += 1
