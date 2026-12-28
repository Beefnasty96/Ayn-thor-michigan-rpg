class_name ZombieTest
extends Node
## Automated check of what zombies do and of shoving, stomping and sore muscles.
##   godot --headless --fixed-fps 60 -- --zombies=1 --radius=0 --far=0 [--at=LON,LAT]       everything
##   ... --zombies=mind | indoors | body | rules | cost                                       only a part of it
##   godot --fixed-fps 60 -- --zombies=hands | tools | stomp | sore | pack | house --shot=out.png    pictures

var main: Node3D
var player: Player
var crowd: ZombieCrowd
var world: WorldStreamer
var _failed := false
var _grabs := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	crowd = main.crowd
	world = main.streamer
	crowd.rng.seed = 4
	seed(4)
	player.set_flying(false)
	player.gun.put(false)
	main.survivor.grabs.use_seed(3)
	main.survivor.grabs.tried.connect(func(_z, _part, _kind): _grabs += 1)
	await _wait(1.5)
	while world.pending_count() > 0 or world.interiors_pending() > 0:
		await _wait(0.2)
	var what: String = args.zombies
	if args.has("path"):
		await _views(what, args.path)
	else:
		if what in ["1", "rules"]:
			_rules()
		if what in ["1", "body"]:
			await _body()
		if what in ["1", "mind"]:
			await _mind()
		if what == "indoors":
			crowd.paths.space = player.get_world_3d().direct_space_state
			await _indoors()
		if what in ["1", "cost"]:
			await _cost()
	print("AUTOTEST zombies: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST zombies %s: %s" % ["ok" if ok else "FAILED", what])


## Waits until something is so, at most so long. Returns the seconds it took, or -1.
func _until(what: Callable, most: float) -> float:
	var t := 0.0
	while t < most:
		if what.call():
			return t
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return -1.0


func _clear() -> void:
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		z.free()
	crowd.broke.clear()
	_grabs = 0
	player.health.begin()
	player.velocity = Vector3.ZERO


## Puts one down, `turn` from the way to the player (0: it looks at them).
func _put(at: Vector3, turn := 0.0, kind := "zombie_man") -> ZombieShow:
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(world, kind)
	var to := player.global_position - at
	z.stand(at, atan2(-to.x, -to.z) + turn)
	return z


## An open place near by: [the player's, the way that is free, meters].
func _open(far: float) -> Vector3:
	var best := Vector3.ZERO
	var best_far := 0.0
	for k in 32:
		var way := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 32.0)
		var free := 0.0
		while free < far + 4.0:
			var a := player.global_position + way * free
			var g := crowd.ground(a)
			var b := a + way
			if is_nan(g) or absf(crowd.ground(b) - g) > 0.3 or not crowd.paths.is_free(Vector3(b.x, crowd.ground(b) + 0.05, b.z)) or not crowd.paths.is_clear(Vector3(a.x, g, a.z), Vector3(b.x, crowd.ground(b), b.z)):
				break
			free += 1.0
		if free > best_far:
			best_far = free
			best = way
	print("ZOMBIES %.0f m free" % best_far)
	return best


func _on_ground(at: Vector3) -> Vector3:
	var g := crowd.ground(at)
	return Vector3(at.x, g if not is_nan(g) else at.y, at.z)


func _button(b: JoyButton, hold := 0.05) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold if down else 0.1)


## Sore muscles, without the game around them.
func _rules() -> void:
	var b := BodyHealth.new()
	var s := Skills.new()
	var breath := Stamina.new(s, b)
	var can := Abilities.new(s, b, breath)
	_say("nobody is sore to begin with: %.2f, push %.2f" % [can.arms(), can.push()], can.arms() == 1.0 and can.push() == 1.0 and b.strain() == 0.0)
	var swings := {}
	for level: int in [1, 5, 9]:
		b.begin()
		breath.left = 100.0
		s.points["strength"] = Skills.sum_to("strength", level)
		s.points["fitness"] = Skills.sum_to("fitness", level)
		var n := 0
		while b.strain() < float(BodyHealth.STRAINS[1][0]) and n < 500:
			n += 1
			b.tire("upper_arm_r", 0.85 * can.strain("axe"))
			b.pass_time(1.2)
		swings[level] = n
		if level == 1:
			_say("the arm of somebody weak hurts then: pain %d, use %.2f, blows %.2f" % [b.pain_of("upper_arm_r"), b.use_of("upper_arm_r"), can.blow("axe") / (0.75 + 0.05)], b.pain_of("upper_arm_r") > 5.0 and b.use_of("upper_arm_r") < 0.95)
			_say("the health page lists it, and it costs no health: %d" % b.health(), b.hurt_parts().map(func(p): return p.id).has("upper_arm_r") and b.health() == 100.0)
			var kept: Dictionary = JSON.parse_string(JSON.stringify(b.save()))
			var other := BodyHealth.new()
			other.restore(kept)
			_say("it is kept on the disk: %.1f" % other.strain(), absf(other.strain() - b.strain()) < 0.1)
			var t := 0.0
			while b.strain() > 1.0 and t < 60.0:
				b.pass_time(1.0)
				t += 1.0 / 60.0
			_say("and is gone after %.1f minutes of rest" % t, t > 2.0 and t < 10.0)
	_say("swings of the axe until the muscles are strained, by strength and fitness: %s" % swings, swings[1] < 25 and swings[5] > swings[1] * 1.6 and swings[9] == 500)


## Shoving, falling, stomping, with the Thor's buttons.
func _body() -> void:
	crowd.paths.space = player.get_world_3d().direct_space_state
	player.health.hurt_now.connect(func(_p, _k, _m): player.health.lost = 0.0)
	main.survivor.grabs.wait = 1000.0
	var way := _open(10.0)
	var here := player.global_position
	player.set_look(atan2(-way.x, -way.z), 0.0)
	var got := {"n": 0, "fell": 0}
	player.hands.shoved.connect(func(n, fell):
		got.n += n
		got.fell += fell)
	var tools := {"empty hands": null, "the pistol": player.gun, "the axe": player.axe, "the shovel": player.shovel, "the pry bar": player.pry_bar}
	for tool: String in tools:
		_clear()
		for t: Node in [player.gun, player.axe, player.shovel, player.pry_bar]:
			t.put(t == tools[tool])
		got.n = 0
		var z := _put(_on_ground(here + way * 1.0))
		await _wait(0.5)
		player.stamina.left = 100.0
		var left := player.stamina.left
		var strained := player.health.strain()
		await _button(JOY_BUTTON_LEFT_SHOULDER)
		await _wait(0.7)
		_say("L1 with %s: pushed %d, now %s, %.2f m farther; breath %.1f, strain %.2f" % [tool, got.n, "lying" if z.lying != "" else "standing", z.global_position.distance_to(here) - 1.0, left - player.stamina.left, player.health.strain() - strained],
			got.n == 1 and z.global_position.distance_to(here) > 1.3 and player.stamina.left < left and player.health.strain() > strained and not z.dead)
		if tools[tool] != null:
			_say("and it is ready again", await _until(func(): return not player.hands.busy() and not (tools[tool].pushing if tool == "the pistol" else tools[tool]._pushing), 1.0) >= 0.0)
	# How often they fall.
	for t: Node in [player.gun, player.axe, player.shovel, player.pry_bar]:
		t.put(false)
	var falls := {}
	for level: int in [0, 5, 10]:
		player.skills.points["strength"] = Skills.sum_to("strength", level)
		got.n = 0
		got.fell = 0
		_clear()
		for k in 60:
			var z := _put(_on_ground(here + way * 1.0))
			player.stamina.left = 100.0
			player.hands._shove()
			z.free()
		falls[level] = got.fell
	_say("of 60 shoved so many fall, by strength: %s" % falls, falls[0] < falls[5] and falls[5] < falls[10] and falls[0] > 1 and falls[10] < 50)
	player.skills.begin()
	_clear()
	for k in 5:
		_put(_on_ground(here + way.rotated(Vector3.UP, (k - 2) * 0.35) * 1.1))
	got.n = 0
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	await _wait(0.6)
	_say("of five in front three are pushed: %d" % got.n, got.n == 3)

	# On the ground.
	for forward: bool in [false, true]:
		_clear()
		player.stamina.left = 100.0
		var z := _put(_on_ground(here + way * (2.2 if not forward else 2.4)), 0.0 if not forward else PI)
		await _wait(0.3)
		z.fall(way, forward)
		var side := z.lying
		await _wait(1.4)
		_say("knocked down it lies on its %s" % side, z.lying == ("front" if forward else "back"))
		var t := await _until(func(): return not z.busy(), 12.0)
		_say("and gets up again after %.1f s" % t, t > 2.0 and not z.dead)
		# Somebody who goes on stomping.
		_put(_on_ground(here + way * 9.0), PI)
		z.fall(way, forward)
		await _wait(1.3)
		var head := z.middle_of("head")
		player.global_position = _on_ground(head - way * 0.6) + Vector3.UP * 0.05
		var n := 0
		var spent := 100.0
		var knees: float = player.health.parts.thigh_r.strain
		player.stamina.left = 100.0
		_say("the screen says: %s" % player.hands.prompt(true), player.hands.prompt(true).contains("Stomp"))
		while not z.dead and n < 12:
			n += 1
			await _button(JOY_BUTTON_LEFT_SHOULDER)
			await _wait(0.9)
		spent -= player.stamina.left
		_say("%d stomps on the head end it: %s; breath %.1f, the leg %.1f sore" % [n, z.actor.moves.assigned_animation, spent, player.health.parts.thigh_r.strain - knees],
			z.dead and n <= 6 and spent > 2.0 and player.health.parts.thigh_r.strain > knees and String(z.actor.moves.assigned_animation).begins_with("die_"))
		player.global_position = here
	# Sore from fighting.
	_clear()
	player.skills.points["strength"] = Skills.sum_to("strength", 2)
	player.skills.points["fitness"] = Skills.sum_to("fitness", 2)
	player.axe.put(true)
	await _wait(0.5)
	var blow := player.able.blow("axe")
	Input.action_press("fire")
	await _wait(30.0)
	Input.action_release("fire")
	_say("half a minute of swinging with weak arms: %s, a blow has %.2f of its force; sprinting: %s" % [BodyHealth.STRAINS[maxi(BodyHealth._step(player.health.strain(), BodyHealth.STRAINS.map(func(s): return s[0])) - 1, 0)][1], player.able.blow("axe") / blow, player.able.can_sprint()],
		player.health.strain() > 15.0 and player.able.blow("axe") < blow * 0.8)
	player.axe.put(false)
	player.skills.begin()
	main.survivor.grabs.wait = 0.0


func _mind() -> void:
	crowd.paths.space = player.get_world_3d().direct_space_state
	player.health.hurt_now.connect(func(_p, _k, _m): player.health.begin.call_deferred())
	var way := _open(18.0)
	var here := player.global_position

	# Eyes.
	var z := _put(_on_ground(here + way * 12.0), PI)
	await _wait(4.0)
	_say("one that looks the other way 12 m off doesn't notice somebody who stands still", z.mind.state < ZombieMind.SEEK)
	_clear()
	z = _put(_on_ground(here + way * 12.0))
	var t := await _until(func(): return z.mind.state == ZombieMind.HUNT, 8.0)
	_say("one that looks this way notices them after %.1f s" % t, t >= 0.0)
	t = await _until(func(): return z.global_position.distance_to(player.global_position) < 1.25, 25.0)
	_say("and comes, at %.1f m/s, in %.1f s" % [z.mind.fast, t], t > 3.0)
	t = await _until(func(): return _grabs > 0, 6.0)
	_say("and grabs after %.1f s" % t, t >= 0.0)
	_say("it doesn't walk into them: %.2f m" % z.global_position.distance_to(player.global_position), z.global_position.distance_to(player.global_position) > 0.5)

	# Ears.
	_clear()
	z = _put(_on_ground(here + way * 14.0), PI)
	get_tree().call_group("ears", "hear", here, 1.0)
	t = await _until(func(): return z.mind.state >= ZombieMind.SEEK, 3.0)
	_say("one that looks away hears a shot, and starts after %.1f s" % t, t >= 0.0)
	var from := z.global_position.distance_to(here)
	await _wait(4.0)
	_say("it comes to look: from %.1f to %.1f m" % [from, z.global_position.distance_to(here)], z.global_position.distance_to(here) < from - 1.5)

	# They call each other.
	_clear()
	z = _put(_on_ground(here + way * 9.0))
	var other := _put(_on_ground(here + way * 14.0), PI)
	t = await _until(func(): return z.mind.state == ZombieMind.HUNT and other.mind.state >= ZombieMind.SEEK, 8.0)
	_say("its groan calls the one behind it after %.1f s" % t, t >= 0.0)

	# They forget.
	_clear()
	z = _put(_on_ground(here + way * 14.0))
	await _until(func(): return z.mind.state == ZombieMind.HUNT, 8.0)
	player.set_flying(true)
	player.global_position = here + Vector3.UP * 30.0
	t = await _until(func(): return z.mind.state == ZombieMind.IDLE, 60.0)
	_say("somebody who is gone is forgotten after %.0f s" % t, t > 4.0)
	player.set_flying(false)
	player.global_position = here
	player.velocity = Vector3.ZERO

	# Over a fence.
	_clear()
	await _wait(0.5)
	var fence := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(60.0, 1.1, 0.06)
	fence.add_child(cs)
	fence.add_to_group("fences")
	fence.collision_layer = FenceKit.OPEN_LAYER
	main.add_child(fence)
	fence.global_transform = Transform3D(Basis.looking_at(way), _on_ground(here + way * 4.0) + Vector3.UP * 0.5)
	z = _put(_on_ground(here + way * 8.0))
	t = await _until(func(): return z.lying == "front", 25.0)
	_say("a fence 1.1 m high: it falls over it after %.1f s %s" % [t, crowd.broke], t >= 0.0 and "over_fence" in crowd.broke)
	t = await _until(func(): return not z.busy(), 8.0)
	_say("gets up again %.1f s later, on this side of it: %.1f m from the player" % [t, z.global_position.distance_to(here)], t > 1.0 and z.global_position.distance_to(here) < 4.0)
	t = await _until(func(): return _grabs > 0, 12.0)
	_say("and comes on", t >= 0.0)
	fence.free()
	await _indoors()


## Into the nearest house: {"key", "d": its plan, "at": place in the plan -> place in the scene}, {} if there is none.
func _go_in() -> Dictionary:
	_clear()
	var here: Vector2 = world.to_world(player.global_position)
	var h: Dictionary = {}
	for one: Dictionary in world.interiors_near(here):
		if one.kind == "house" and h.is_empty():
			h = one
	if h.is_empty():
		h = world.find_kind(here, "house")
	if h.is_empty():
		return {}
	var d: Dictionary = world.door_of(h.k, h.bi)
	var at := func(p: Vector2, up: float) -> Vector3: return world.to_scene(Vector2(h.k.x * 1000.0 + p.x, (h.k.y + 1) * 1000.0 - p.y), float(d.floor) + up)
	player.global_position = at.call(Vector2(d.c) + Vector2(d.in) * 1.6, 0.1)
	await _wait(3.0)
	while world.interiors_pending() > 0:
		await _wait(0.2)
	await _wait(1.0)
	return {"key": Openings.key_of(h.k, h.bi), "d": d, "at": at}


## Behind a shut door, and beside a window.
func _indoors() -> void:
	var h := await _go_in()
	if h.is_empty():
		_say("no house near", false)
		return
	var d: Dictionary = h.d
	var at: Callable = h.at
	var key: String = h.key
	print("ZOMBIES in the house at ", world.to_world(player.global_position), " doors ", InteriorBuilder.all_doors(d).size())
	world.openings.set_door(key, 0, false)
	var out: Vector2 = Vector2(d.c) - Vector2(d.in) * 5.0
	var z := _put(_on_ground(at.call(out, 0.3)))
	crowd.paths.forget()
	z.mind.hear(player.global_position, true)
	var t := await _until(func(): return z.mind.state == ZombieMind.THUMP, 20.0)
	_say("the door is shut: it bangs on %s after %.1f s" % [z.mind.gate.get("type", "nothing"), t], t >= 0.0)
	if t < 0.0:
		var f := crowd.paths.flood_to(player.global_position)
		print("  at %s, state %d, goal %s, step %s; flood %d cells, done %s, gates %s" % [z.global_position, z.mind.state, z.mind.goal, z.mind.step_to, f.cost.size(), f.done, f.gate.values().map(func(g): return g.id)])
	for k in 3:
		_put(_on_ground(at.call(out + Vector2(d.in).orthogonal() * (k - 1.0) * 1.2, 0.3))).mind.hear(player.global_position, true)
	t = await _until(func(): return not crowd.broke.is_empty(), 60.0)
	_say("four of them get through after %.1f s: %s" % [t, crowd.broke], t > 3.0)
	t = await _until(func(): return _grabs > 0, 40.0)
	_say("and one gets to the player %.1f s later" % t, t >= 0.0)
	for one: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		print("  zombie at %.1f m, up %.2f, state %d" % [one.global_position.distance_to(player.global_position), one.global_position.y - player.global_position.y, one.mind.state])
	_say("a door that burst stays open", not "door" in crowd.broke or (world.openings.is_burst(key, 0) and world.openings.is_open(key, 0)) or InteriorBuilder.all_doors(d).size() > 1)

	# Through a window.
	_clear()
	var w := world.openings.entry_window(key, 0)
	if w.is_empty():
		print("ZOMBIES: no window to climb through here")
		return
	world.openings._door(key, 0)["burst"] = false
	world.openings.set_door(key, 0, false)
	await _wait(0.6)
	crowd.paths.ban("%s:0" % key, 90.0)           # the door doesn't exist for them now
	z = _put(w.from)
	z.mind.hear(player.global_position, true)
	t = await _until(func(): return "over_window" in crowd.broke, 40.0)
	_say("one at a window breaks it and falls in after %.1f s: %s" % [t, crowd.broke], t >= 0.0 and crowd.broke[0] == "window")
	if t < 0.0:
		var f := crowd.paths.flood_to(player.global_position)
		print("  at %s, state %d, goal %s, step %s; flood %d cells, done %s, gates %s; window from %s to %s sill %.2f over the feet" % [z.global_position, z.mind.state, z.mind.goal, z.mind.step_to, f.cost.size(), f.done, f.gate.values().map(func(g): return g.id), w.from, w.way.feet, w.way.low - w.from.y])
	await _wait(1.5)
	t = await _until(func(): return not z.busy(), 8.0)
	_say("it stands inside then: %.2f m over the floor" % (z.global_position.y - (w.way.feet as Vector3).y), t >= 0.0 and absf(z.global_position.y - (w.way.feet as Vector3).y) < 0.3 and main.horde.in_building(world.to_world(z.global_position)))


## What hundreds of them cost the processor.
func _cost() -> void:
	_clear()
	player.health.safe = true
	await _wait(1.0)
	main.horde._rng.seed = 5
	main.horde.add(200)
	while main.horde.asked > 0:
		await get_tree().process_frame
	for on: bool in [false, true]:
		if on:
			for m in crowd.minds:
				m.hear(player.global_position, true)
		var used := 0
		var most := 0
		crowd.set_physics_process(false)
		for _i in 600:
			await get_tree().physics_frame
			var t := Time.get_ticks_usec()
			crowd._physics_process(1.0 / 60.0)
			t = Time.get_ticks_usec() - t
			used += t
			most = maxi(most, t)
		crowd.set_physics_process(true)
		var states := {}
		for m in crowd.minds:
			states[m.state] = int(states.get(m.state, 0)) + 1
		_say("%d zombies %s: %.2f ms a physics step, at most %.1f; states %s, got through %s" % [crowd.minds.size(), "all after the player" if on else "standing about", used / 600000.0, most / 1000.0, states, crowd.broke],
			used / 600000.0 < 4.0)


## Pictures: `hands` and `tools` (shoving), `stomp` (falling, stomping), `sore` (muscle strain on the screen), `pack` (they come), `house` (door and window).
func _views(what: String, path: String) -> void:
	main.hud.visible = false
	crowd.paths.space = player.get_world_3d().direct_space_state
	player.health.hurt_now.connect(func(_p, _k, _m): player.health.lost = 0.0)
	main.survivor.grabs.wait = 1000.0
	var side := Camera3D.new()
	side.fov = 60.0
	main.add_child(side)
	var shoot := func(name: String, from := Vector3.INF, to := Vector3.ZERO) -> void:
		if from != Vector3.INF:
			player.set_third_person(true)
			side.look_at_from_position(from, to)
			side.make_current()
			for _f in 2:
				await get_tree().process_frame   # (the arms before the eyes go)
		get_tree().paused = true             # nothing moves on while it is drawn
		RenderingServer.render_loop_enabled = true
		for _f in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
		RenderingServer.render_loop_enabled = false
		get_tree().paused = false
		if from != Vector3.INF:
			player.camera.make_current()
			player.set_third_person(false)
		print("Saved ", name)
	RenderingServer.render_loop_enabled = false
	if what in ["house", "sore"]:
		if what == "house":
			await _views_house(shoot)
		else:
			await _views_sore(shoot)
		return
	var way := _open(12.0)
	var here := player.global_position
	var across := way.cross(Vector3.UP)
	player.set_look(atan2(-way.x, -way.z), -0.12)
	if what == "pack":
		for k in 14:
			_put(_on_ground(here + way * (5.0 + k * 0.6) + across * (fmod(k * 2.7, 6.0) - 3.0)), 0.0, Character.ZOMBIES[k % 3]).join_in(crowd.rng)
		await _wait(1.6)
		await shoot.call("coming")
		await _wait(1.8)
		await shoot.call("here")
		await shoot.call("around", here + across * 3.5 - way * 2.0 + Vector3.UP * 2.6, here + way * 1.0 + Vector3.UP)
		main.survivor.grabs.wait = 0.0
		await _until(func(): return _grabs > 0, 5.0)
		await _wait(0.15)
		await shoot.call("grabbed", here - across * 3.0 + way * 0.5 + Vector3.UP * 1.7, here + way * 0.6 + Vector3.UP)
		return
	var hands := player.hands
	var tools := {"hands": null, "gun": player.gun, "axe": player.axe, "shovel": player.shovel, "bar": player.pry_bar}
	for tool: String in tools if what != "stomp" else {}:
		if (tool in ["hands", "gun"]) != (what == "hands"):
			continue
		_clear()
		for t: Node in [player.gun, player.axe, player.shovel, player.pry_bar]:
			t.put(t == tools[tool])
		var z := _put(_on_ground(here + way * 1.0))
		await _wait(0.9)
		for m: float in [0.12, PlayerHands.LANDS, 0.6]:
			if hands.move == "":
				hands.act()
			await _until(func(): return hands._time >= m, 1.0)
			await shoot.call("shove_%s_%d" % [tool, int(m * 100)])
			if tool in ["hands", "axe", "gun"] and m == PlayerHands.LANDS:
				await shoot.call("shove_%s_%d_side" % [tool, int(m * 100)], here + across * 2.6 + way * 0.5 + Vector3.UP * 1.3, here + way * 0.6 + Vector3.UP * 0.95)
		z.queue_free()
		await _wait(0.6)
	for t: Node in [player.gun, player.axe, player.shovel, player.pry_bar]:
		t.put(false)
	if what != "stomp":
		return
	_clear()
	var z := _put(_on_ground(here + way * 1.0))
	await _wait(0.6)
	z._push = way * 4.0
	z.fall(way, false)
	var from := here + across * 3.2 + way * 1.4 + Vector3.UP * 1.5
	var to := here + way * 1.4 + Vector3.UP * 0.6
	for k in 3:
		await _wait(0.22)
		await shoot.call("fall_%d" % k, from, to)
	await _wait(0.8)
	player.global_position = _on_ground(z.middle_of("head") - way * 0.7) + Vector3.UP * 0.05 if z.lying == "front" else _on_ground(z.middle_of("head") + across * 0.7) + Vector3.UP * 0.05
	var look := z.middle_of("head") - player.eyes()
	player.set_look(atan2(-look.x, -look.z), -0.9)
	await _wait(0.2)
	hands.act()
	for m: float in [0.22, PlayerHands.STOMPS, 0.7]:
		await _until(func(): return hands._time >= m, 1.0)
		await shoot.call("stomp_%d" % int(m * 100))
		var h := player.global_position
		await shoot.call("stomp_%d_side" % int(m * 100), h - way * 2.4 + across * 1.2 + Vector3.UP * 1.3, h - across * 0.3 + Vector3.UP * 0.7)
	await _wait(1.0)
	if not z.dead:
		z._rise = 0.0
		for k in 3:
			await _wait(0.45)
			await shoot.call("up_%d" % k, from, to)


## What fighting does to the body, on the screen.
func _views_sore(shoot: Callable) -> void:
	_clear()
	for part: String in ["upper_arm_r", "upper_arm_l", "forearm_r", "chest"]:
		player.health.tire(part, 55.0 if part.ends_with("_r") else 30.0)
	player.stamina.left = 20.0
	main.hud.visible = true
	await _wait(0.5)
	await shoot.call("sore")
	main.survivor.screen.open()
	await _wait(0.5)
	await shoot.call("page")


func _views_house(shoot: Callable) -> void:
	var h := await _go_in()
	var d: Dictionary = h.d
	var into := Vector2(d.in)
	world.openings.set_door(h.key, 0, false)
	for k in 5:
		_put(_on_ground(h.at.call(Vector2(d.c) - into * (2.0 + (k % 2) * 0.8) + into.orthogonal() * (k - 2.0) * 0.8, 0.3)), 0.0, Character.ZOMBIES[k % 3]).mind.hear(player.global_position, true)
	crowd.paths.forget()
	await _until(func(): return crowd.minds.any(func(m): return m.state == ZombieMind.THUMP and m._speed < 0.05), 15.0)
	await _wait(1.0)
	var door: Vector3 = h.at.call(Vector2(d.c), 1.0)
	await shoot.call("door", h.at.call(Vector2(d.c) - into * 4.6 + into.orthogonal() * 2.6, 2.0), door)
	await _until(func(): return not crowd.broke.is_empty(), 60.0)
	await _wait(0.8)
	await shoot.call("burst", h.at.call(Vector2(d.c) + into * 2.2 + into.orthogonal() * 0.5, 1.6), door)
	_clear()
	var w: Dictionary = world.openings.entry_window(h.key, 0)
	if w.is_empty():
		return
	world.openings._door(h.key, 0)["burst"] = false
	world.openings.set_door(h.key, 0, false)
	await _wait(0.6)
	crowd.paths.ban("%s:0" % h.key, 90.0)
	var z := _put(w.from)
	z.mind.hear(player.global_position, true)
	await _until(func(): return "over_window" in crowd.broke, 40.0)
	var out: Vector3 = w.from - (w.way.feet as Vector3)
	out.y = 0.0
	for k in 3:
		await _wait(0.25)
		await shoot.call("window_%d" % k, w.from + out.normalized() * 1.8 + out.normalized().cross(Vector3.UP) * 2.4 + Vector3.UP * 1.6, w.from + Vector3.UP * 0.9)
