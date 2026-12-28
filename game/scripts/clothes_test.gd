class_name ClothesTest
extends Node
## Automated check of the clothes and their menu.
##   godot --headless -- --clothes=1                       prints AUTOTEST clothes lines
##   godot --headless -- --clothes=crowd --count=300       how long a crowd of dressed zombies takes
##   godot -- --clothes=views --shot=out.png [--count=60]  saves pictures: the menu, sleeves, a crowd

var main: Node3D
var player: Player
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	player.set_flying(false)
	await _wait(1.5)
	if args.has("path"):
		await _views(args.path, int(args.get("count", "60")))
	elif args.clothes == "crowd":
		await _crowd_time(int(args.get("count", "300")))
	else:
		await _check()
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST clothes %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton, hold := 0.05) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold if down else 0.1)


func _check() -> void:
	var c := Wardrobe.catalog()
	var count := {}
	for i: Dictionary in c.items:
		count[i.slot] = count.get(i.slot, 0) + 1
	_say("%d pieces: %s" % [c.items.size(), count], c.items.size() >= 500 and Wardrobe.items.size() == c.items.size())
	var tex: TextureLayered = load("res://textures/clothes.jpg")
	_say("%d pictures of %d pixels" % [tex.get_layers(), tex.get_width()], tex.get_width() == 128 and tex.get_layers() >= c.items.size() + c.hair_colors.size())

	# Every shape on every body: whole, where the body is, and hung on the right bones.
	var bad := []
	var most := 0
	for kind: String in Character.PEOPLE + Character.ZOMBIES:
		var who := Character.create(kind, {})
		main.add_child(who)
		var g := who.body_mesh()
		for i in g.skin.get_bind_count():
			var n := String(g.skin.get_bind_name(i))
			if n == "":
				n = who.skeleton.get_bone_name(g.skin.get_bind_bone(i))
			if n != c.bones[i]:
				bad.append("%s numbers its bones another way" % kind)
				break
		var naked: PackedVector3Array = who.bare().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var box := AABB(naked[0], Vector3.ZERO)
		for p in naked:
			box = box.expand(p)
		var done := {}
		for i: Dictionary in c.items:
			if done.has(i.shape):
				continue
			done[i.shape] = true
			who.wear({i.slot: i.id})
			var a := g.mesh.surface_get_arrays(0)
			var tris: int = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			most = maxi(most, tris)
			for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
				if not p.is_finite() or not box.grow(0.35).has_point(p):
					bad.append("%s on %s at %s" % [i.shape, kind, p])
					break
		who.free()
	_say("77 shapes on 5 bodies, at most %d triangles with one piece on %s" % [most, bad], bad.is_empty())

	# Random outfits.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var wrong := []
	var tris := 0
	var spent := 0
	for n in 150:
		var kind: String = Character.ZOMBIES[n % 3]
		var o := Wardrobe.random_outfit(kind, rng)
		for slot: String in o:
			if slot in Wardrobe.SLOTS and (Wardrobe.items[o[slot]].slot != slot or (Wardrobe.items[o[slot]].sex == "w" and not Wardrobe.is_woman(kind))):
				wrong.append(o)
		if o.has("bottom") and o.has("top") and Wardrobe.items[o.top].get("whole", false):
			wrong.append(o)
		if n < 40:
			var t := Time.get_ticks_usec()
			var m := Wardrobe.mesh(kind, o, 0.7, n)
			spent += Time.get_ticks_usec() - t
			tris += m.surface_get_array_index_len(0) / 3
			if m.get_surface_count() != 1:
				wrong.append("more than one surface")
	_say("150 random outfits; dressed they have %d triangles on average and take %.1f ms to make" % [tris / 40, spent / 40000.0], wrong.is_empty())

	# The menu.
	var before: Dictionary = player.body.outfit.duplicate()
	_say("the player starts in %s" % [before], before.has("top") and before.has("bottom"))
	var menu: ClothesMenu = main.wardrobe
	await _press(JOY_BUTTON_START)
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	_say("START, then L1 opens the menu, seen from the front", menu.is_open() and get_viewport().get_camera_3d() == menu._camera and player.body.visible)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	var next: String = player.body.outfit.top
	_say("right: %s" % next, next != before.top)
	for pulled: float in [1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_RIGHT
		e.axis_value = pulled
		Input.parse_input_event(e)
		await _wait(0.1)
	_say("RT: %s, another kind" % player.body.outfit.top, Wardrobe.items[player.body.outfit.top].shape != Wardrobe.items[next].shape)
	await _press(JOY_BUTTON_DPAD_RIGHT, 1.0)
	_say("held: goes on to %s" % player.body.outfit.top, true)
	await _press(JOY_BUTTON_DPAD_DOWN)
	_say("down: %s" % ClothesMenu.ROWS[menu.picked][1], ClothesMenu.ROWS[menu.picked][0] == "outer")
	var hair: String = player.body.outfit.hair
	await _press(JOY_BUTTON_X)
	_say("X: %s" % [player.body.outfit], player.body.outfit.hair == hair)
	var chosen: Dictionary = player.body.outfit.duplicate()
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	_say("B closes it, first person again", not menu.is_open() and get_viewport().get_camera_3d() == player.camera and not player.third_person and player.process_mode == Node.PROCESS_MODE_INHERIT)
	var bare_arms := 0
	for top: String in ["", "black_hoodie"]:
		player.wear({"top": top} if top != "" else {})
		player.dress_arms()
		var n: int = main.gun.arms.body_mesh().mesh.surface_get_array_index_len(0) / 3
		if top == "":
			bare_arms = n
		else:
			_say("first-person arms: %d triangles bare, %d in a hoodie" % [bare_arms, n], n != bare_arms and main.axe.arms.look == player.body.look)
	player.wear(chosen)
	player.set_body("woman")
	player.set_body("man")
	_say("still dressed after being the woman for a while", player.body.outfit == chosen)


## A block of zombies in front of the player, each in clothes of its own.
func _crowd(count: int, first := 5.0) -> Array:
	var side := Basis(Vector3.UP, player.rotation.y)
	var all := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var wide := ceili(sqrt(count * 1.6))
	for i in count:
		var z := ZombieShow.new()
		main.add_child(z)
		z.setup(main.streamer, Character.ZOMBIES[[0, 1, 0, 1, 2][i % 5]])
		var at := Vector3((i % wide - (wide - 1) * 0.5) * 1.05 + rng.randf_range(-0.3, 0.3), 0, -first - (i / wide) * 1.15 + rng.randf_range(-0.3, 0.3))
		z.stand(player.global_position + side * at, player.rotation.y + PI + rng.randf_range(-0.6, 0.6))
		z._act = rng.randi() % 4
		z._left = rng.randf() * 3.0
		z.actor.play(["walk", "idle", "run", "walk"][i % 4], 0.0)
		z.actor.moves.seek(rng.randf(), true)
		all.append(z)
	return all


func _crowd_time(count: int) -> void:
	var before := await _frame_time()
	var t := Time.get_ticks_usec()
	var all := _crowd(count)
	print("CROWD %d zombies made in %.1f s, %d looks kept" % [count, (Time.get_ticks_usec() - t) / 1e6, Wardrobe._made.size()])
	await _wait(1.0)
	var after := await _frame_time()
	print("CROWD the slowest frame of a second takes the processor %.2f ms without and %.2f ms with them (without drawing)" % [before, after])
	for z in all:
		z.actor.moves.active = false
	print("CROWD %.2f ms when they stand frozen" % await _frame_time())
	for z in all:
		z.free()


func _frame_time() -> float:
	await _wait(2.2)                     # the engine tells the slowest frame of the last second
	return Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0


func _views(path: String, count: int) -> void:
	main.hud.visible = false
	if main.atv != null:
		main.atv.visible = false
	player.set_look(deg_to_rad(-35.0 + 12.0), -0.06)     # with the sun behind us
	var menu: ClothesMenu = main.wardrobe
	player.rotation.y += PI
	menu.open()
	await _shoot(path.replace(".png", "_menu.png"), 0.3)
	menu.surprise()
	await _shoot(path.replace(".png", "_menu2.png"), 0.3)
	menu.close()
	player.wear(Wardrobe.START.man)
	player.dress_arms()
	await _shoot(path.replace(".png", "_sleeves.png"), 1.2)
	player.wear({"top": "white_t_shirt", "outer": "brown_leather_jacket", "hands": "black_leather_gloves"})
	player.dress_arms()
	await _shoot(path.replace(".png", "_jacket.png"), 0.2)
	player.rotation.y -= PI
	main.gun.put(false)
	_crowd(count, 3.0)
	player.set_look(player.rotation.y, -0.10)
	player.global_position.y += float(count) / 150.0
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _shoot(path.replace(".png", "_crowd.png"), 1.0)
	print("CROWD of %d: %d thousand triangles, %d draw calls with everything else" % [count, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _shoot(path: String, after: float) -> void:
	await _wait(after)
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)
