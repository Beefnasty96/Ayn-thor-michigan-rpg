class_name ApartmentTest
extends Node3D
## Checks and pictures of apartment buildings (Apartments):
##   godot --headless -- --apartments=scan [--part=0/3] [--level=0] [--every=1] [--furnish=1] [--tiles=527,466;714,201]
##       builds every one on the tiles that come with the game (or on these): rooms nobody gets into, flats that open into each other,
##       doors to balconies that lead into a bath, furniture in the way
##   godot --headless -- --apartments=names                     some invented names of each level
##   godot -- --apartments=rooms --level=2 --shot=out.png [--skip=3] [--flat=2]     plan of a storey from above, furnished
## and in the game (a run with the map, so with --at= or by itself in the tiles that come with it):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --apartments=balcony [--level=1] [--count=6]     walks out onto balconies
##   godot -- --apartments=outside --level=0 --shot=out.png [--skip=2] [--yaw=30] [--far_off=30] [--high=4]       pictures
##   --force=0, 1, 2: all have this level

const HERE := ["scan", "names", "rooms"]       ## what needs no map around

var _args: Dictionary
var _assets: WorldAssets


func run(args: Dictionary) -> void:
	_args = args
	Apartments.force = int(args.get("force", "-1"))
	match String(args.apartments):
		"names": _names()
		"rooms": await _rooms()
		_: _scan()
	get_tree().quit()


func _names() -> void:
	for level in 3:
		var list := []
		for q in 24:
			list.append(Apartments.name_of(level, absi(hash([level, q]))))
		print("APARTMENTS %s: %s" % [Apartments.LEVELS[level], ", ".join(list)])


## The buildings of a level, tile by tile: calls what([tile's source, tile, number, plan]).
func _each(what: Callable) -> void:
	_assets = WorldAssets.new()
	var catalog := MapCatalog.new()
	add_child(catalog)
	var tiles: Array = catalog.builtin_world.tiles.map(func(t): return Vector2i(int(t[0]), int(t[1])))
	if _args.has("tiles"):
		tiles = Array(String(_args.tiles).split(";")).map(func(t): return Vector2i(int(t.split(",")[0]), int(t.split(",")[1])))
	var part := String(_args.get("part", "0/1")).split("/")
	for q in tiles.size():
		if q % int(part[1]) != int(part[0]):
			continue
		var src := WorldStreamer._source(catalog, tiles[q])
		if src.is_empty():
			print("APARTMENTS no tile %s" % tiles[q])
			continue
		var t0 := Time.get_ticks_msec()
		var tile := MapTileBuilder.build(src, MapTileBuilder.LOD_NEAR, _assets.shared)
		if _args.has("times"):
			var tris := {true: 0, false: 0}
			for piece: Array in tile.get("apartments", {}).get("parts", []):
				tris[piece[2]] += piece[0].surface_get_array_index_len(0) / 3
			print("APARTMENTS tile %s built in %d ms; fittings %d triangles, %d more close by" % [tiles[q], Time.get_ticks_msec() - t0, tris[true], tris[false]])
		for bi in tile.doors.size():
			var plan: Dictionary = tile.doors[bi]
			if plan.has("apt") and plan.has("facade") and (not _args.has("level") or int(plan.apt.level) == int(_args.level)):
				if not what.call([src, tiles[q], bi, plan]):
					return


func _scan() -> void:
	var by := {}
	var said := [0]
	var every := int(_args.get("every", "1"))
	var n := [0]
	_each(func(e: Array) -> bool:
		n[0] += 1
		if n[0] % every != 0:
			return true
		_check(e, by, said)
		return true)
	for key: String in by:
		var s: Dictionary = by[key]
		print("APARTMENTS %-14s %s" % [key, ", ".join(s.keys().map(func(k): return "%s %s" % [k, s[k]]))])


func _check(e: Array, by: Dictionary, said: Array) -> void:
	var b: Dictionary = e[0].vec.buildings[e[2]]
	var plan: Dictionary = e[3]
	var key: String = Apartments.LEVELS[plan.apt.level] + ("" if plan.apt.own else " over shop")
	var s: Dictionary = by.get_or_add(key, {"buildings": 0, "storeys": 0, "closed up": 0, "balconies": 0, "back doors": 0, "flats": 0, "one bedroom": 0, "two": 0, "studio": 0, "shared": 0, "shut rooms": 0, "bad flats": 0, "bad balconies": 0, "trouble": 0, "empty": 0, "rooms": 0, "ms": 0, "worst ms": 0})
	var t0 := Time.get_ticks_msec()
	var r := InteriorBuilder.build(b, e[0], plan)
	var ms := Time.get_ticks_msec() - t0
	s.ms += ms
	s["worst ms"] = maxi(s["worst ms"], ms)
	s.buildings += 1
	s.storeys += int(plan.facade.floors)
	s["closed up"] += int(int(r.get("floors", 0)) < int(plan.facade.floors))
	s["back doors"] += plan.extra.filter(func(d): return d.has("back")).size()
	s["shut rooms"] += int(r.get("closed", 0))
	var say := func(text: String) -> void:
		said[0] += 1
		if said[0] < int(_args.get("show", "40")):
			print("  %s %s building %d (%s, %d floors): %s" % [key, e[1], e[2], Apartments.look(plan.apt).n, plan.facade.floors, text])
	if int(r.get("floors", 0)) < int(plan.facade.floors):
		say.call("only %d floors open" % int(r.get("floors", 0)))
	var flats := {}
	for h: Dictionary in r.get("homes", []):
		if int(h.k) > 1:
			continue
		s.rooms += 1
		var role: String = h.get("use", h.room.role)
		if role.begins_with("ax_"):
			s.shared += 1
		elif h.room.flat >= RoomSurvey.OWN_FLAT:
			flats.get_or_add(Vector2i(h.k, h.room.flat), []).append(role)
		elif role == "apartment":
			s.studio += 1
			s.flats += 1
		if _args.has("furnish"):
			var f := HomeFurnish.furnisher(h)
			var list := f.furnish(h)
			s.empty += int(list.is_empty())
			if list.is_empty():
				say.call("nothing in %s of %s" % [role, h.room.box.size])
			for w: Array in HomeTest._trouble(f, list):
				s.trouble += 1
				say.call("%s: %s in %s %s floor %d" % [w[0], w[1], role, h.room.box.size, h.k])
	for id: Vector2i in flats:
		var roles: Array = flats[id]
		s.flats += 1
		s["two" if roles.count("bedroom") > 1 else "one bedroom"] += 1
		if not "living" in roles or not "bathroom" in roles or not "bedroom" in roles or not "kitchen" in roles:
			s["bad flats"] += 1
			say.call("a flat on floor %d has only %s" % [id.x, roles])
	for d: Dictionary in plan.get("inside", []):
		s.balconies += 1
		if roundi((float(d.floor) - float(plan.floor)) / float(plan.facade.storey)) > 1:
			continue
		var at: Vector2 = d.c + (d["in"] as Vector2) * 0.6
		var found := ""
		for h: Dictionary in r.get("homes", []):
			var room: RoomSurvey = h.room
			if int(h.k) == 1 and room.box.grow(0.05).has_point(room.frame.to_f(at)) and (room.whole or room.has_point(room.frame.to_f(at))):
				found = room.role
		if not found in ["living", "bedroom", "apartment", "kitchen", "dining", "office"]:
			s["bad balconies"] += 1
			say.call("a balcony at %s leads into '%s'" % [d.c, found])


# ------------------------------------------------------------------ pictures of the rooms

func _rooms() -> void:
	var skip := [int(_args.get("skip", "0"))]
	var found := []
	_each(func(e: Array) -> bool:
		if not e[3].apt.own or int(e[3].facade.floors) < 2:
			return true
		skip[0] -= 1
		if skip[0] < 0:
			found.append(e)
		return skip[0] >= 0)
	if found.is_empty():
		print("APARTMENTS there is none like that")
		return
	var e: Array = found[0]
	var plan: Dictionary = e[3]
	var r := InteriorBuilder.build(e[0].vec.buildings[e[2]], e[0], plan)
	print("APARTMENTS %s: %s, %s, tile %s building %d at %s" % [Apartments.LEVELS[plan.apt.level], plan.apt.name, Apartments.look(plan.apt).n, e[1], e[2], plan.c])
	var had := {}
	for h: Dictionary in r.homes:
		var role: String = h.get("use", h.room.role)
		had[role] = int(had.get(role, 0)) + 1
		if int(h.k) <= 1:
			print("   floor %d %s%d flat %d %s" % [h.k, role, had[role], h.room.flat, h.room.box.size.snappedf(0.1)])
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var show := HomeTest.new()
	show._args = _args
	show._assets = _assets
	add_child(show)
	await show._picture({"r": r}, cam, String(_args.path).replace(".png", ""))


# ------------------------------------------------------------------ in the game

func _frames(n: int) -> void:
	for _f in n:
		await get_tree().physics_frame


func in_game(main: Node, args: Dictionary) -> void:
	_args = args
	if args.apartments == "balcony":
		await _balconies(main)
	else:
		await _outside(main)
	get_tree().quit()


## Every building with apartments of the tiles around the player: [tile, number, plan].
func _around(world: WorldStreamer) -> Array:
	var out := []
	for k: Vector2i in world._loaded:
		var doors: Array = world._loaded[k].get("doors", [])
		for bi in doors.size():
			if doors[bi].has("apt") and doors[bi].has("facade") and doors[bi].apt.own and (not _args.has("level") or int(doors[bi].apt.level) == int(_args.level)):
				out.append([k, bi, doors[bi]])
	return out


## Puts the player into rooms on the first floor above and lets them walk through the door out onto the balcony, and against its railing.
func _balconies(main: Node) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	await _frames(10)
	var list := _around(world).filter(func(e): return e[2].has("terraces"))
	var total := [0, 0]
	for q in mini(list.size(), int(_args.get("count", "6"))):
		var e: Array = list[q * list.size() / mini(list.size(), int(_args.get("count", "6")))]
		var plan: Dictionary = e[2]
		var n := InteriorBuilder.all_doors(plan).size()
		var key := Openings.key_of(e[0], e[1])
		for u in mini(3, plan.inside.size()):
			var d: Dictionary = plan.inside[u * plan.inside.size() / mini(3, plan.inside.size())]
			total[1] += 1
			player.set_flying(true)
			player.velocity = Vector3.ZERO
			var at: Vector2 = d.c + (d["in"] as Vector2) * 0.75
			player.global_position = world.to_scene(Vector2(e[0].x * 1000.0 + at.x, (e[0].y + 1) * 1000.0 - at.y), float(d.floor) + 0.1)
			var out: Vector2 = -(d["in"] as Vector2)
			player.set_look(atan2(-out.x, -out.y), 0.0)
			for _t in 600:
				await get_tree().process_frame
				OS.delay_msec(3)
				if world._interiors.get(key, {}).get("node") != null and world.interiors_pending() == 0:
					break
			player.set_flying(false)
			await _frames(15)
			world.openings.set_locked(key, n + plan.inside.find(d), false)
			world.openings.set_door(key, n + plan.inside.find(d), true)
			await _frames(40)
			player.auto_move = Vector2(0, -1)
			await _frames(110)
			player.auto_move = Vector2.ZERO
			var w := world.to_world(player.global_position)
			var here := Vector2(w.x - e[0].x * 1000.0, (e[0].y + 1) * 1000.0 - w.y)
			var far: float = (here - d.c).dot(out)
			var y: float = player.global_position.y - world.to_scene(w, d.floor).y
			if far > 0.35 and far < Apartments.TERRACE_DEEP[plan.apt.level] and absf(y) < 0.25:
				total[0] += 1
			else:
				print("  %s building %d (%s): %.2f m out, %.2f up" % [e[0], e[1], Apartments.LEVELS[plan.apt.level], far, y])
	print("APARTMENTS out on the balcony %d of %d" % total)


func _outside(main: Node) -> void:
	var world: WorldStreamer = main.streamer
	var cam: Camera3D = main.player.camera if "camera" in main.player else get_viewport().get_camera_3d()
	RenderingServer.render_loop_enabled = false          # (drawn only for the pictures)
	main.hud.visible = false
	await _frames(30)
	var list := _around(world)
	if _args.has("style"):
		list = list.filter(func(e): return Apartments.look(e[2].apt).n == _args.style)
	if _args.has("floors"):
		list = list.filter(func(e): return int(e[2].facade.floors) >= int(_args.floors))
	if _args.has("sign"):
		list = list.filter(func(e): return int(e[2].apt.no) == 0)
	print("APARTMENTS %d buildings" % list.size())
	if list.is_empty():
		return
	for q in int(_args.get("count", "1")):
		var e: Array = list[(int(_args.get("skip", "0")) + q) % list.size()]
		var plan: Dictionary = e[2]
		var out: Vector2 = -(plan["in"] as Vector2)
		var from: Vector2 = plan.c + out.rotated(deg_to_rad(float(_args.get("yaw", "28")))) * float(_args.get("far_off", "26"))
		var high := float(_args.get("high", "3"))
		var look := world.to_scene(Vector2(e[0].x * 1000.0 + plan.c.x, (e[0].y + 1) * 1000.0 - plan.c.y), float(plan.floor) + float(_args.get("aim", "3.5")))
		var at := world.to_scene(Vector2(e[0].x * 1000.0 + from.x, (e[0].y + 1) * 1000.0 - from.y), float(plan.floor) + high)
		print("APARTMENTS picture %d: %s (%s, %s, %d floors), tile %s building %d" % [q, plan.apt.name, Apartments.LEVELS[plan.apt.level], Apartments.look(plan.apt).n, plan.facade.floors, e[0], e[1]])
		main.player.set_flying(true)
		main.player.set_physics_process(false)
		main.player.set_process(false)
		main.player.global_position = at - Vector3.UP * 1.6
		cam.global_position = at
		cam.look_at(look)
		var since := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < 40000:
			await get_tree().process_frame
			if world.interiors_pending() == 0 and world.pending_count() == 0 and world.is_loaded(Vector2i(e[0])) and Time.get_ticks_msec() - since > 4000:
				break
		RenderingServer.render_loop_enabled = true
		cam.global_position = at
		cam.look_at(look)
		await _frames(3)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(_args.path).replace(".png", "_%d.png" % q))
		print("APARTMENTS after %.0f s" % (Time.get_ticks_msec() / 1000.0))
		RenderingServer.render_loop_enabled = false
