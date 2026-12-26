class_name TreeHouseTest
extends Node
## Automated check of the tree houses.
##   godot --headless -- --radius=0 --far=0 --treehouse=scan --at=LON,LAT [--tiles=9] [--skip=0]
##       which there are on tiles around there, with the nearest address, and what building them takes
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --treehouse=1 --at=LON,LAT [--count=40] [--kind=club] [--from=0]
##       builds so many of all kinds one after the other on open ground, goes up and down each with the buttons of the Thor,
##       walks about in it and looks whether what is in it can be searched
##   ... --treehouse=views [--kind=club] [--from=0] [--count=1] --shot=out.png          pictures of those
##   ... --treehouse=real --shot=out.png [--only=front,climb]       pictures of the nearest one that really is there
##   godot --fixed-fps 60 -- --treehouse=cost --at=LON,LAT       what the nearest one costs to draw, from in front of it

var main: Node3D
var player: Player
var world: WorldStreamer
var ladders: Ladders
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	ladders = main.ladders
	RenderingServer.render_loop_enabled = not args.has("path")
	main.hud.visible = not args.has("path")
	player.set_flying(true)
	await _wait(0.3)
	while world.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.treehouse == "scan":
		_scan(int(args.get("tiles", 1)), int(args.get("skip", 0)))
	elif args.treehouse == "cost":
		await _cost()
	elif args.treehouse == "real":
		await _real(args)
	else:
		await _all(args)
	print("AUTOTEST treehouse: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST treehouse FAILED: ", what)


# ------------------------------------------------------------------ which there are

func _scan(count: int, skip: int) -> void:
	AddressBook.load_list()
	var c := world.tile_of(world.to_world(player.global_position))
	var tally := {}
	var houses := 0
	var tiles := 0
	for n in range(skip, skip + count):
		# In rings around the middle.
		var k := c
		if n > 0:
			var r := ceili((sqrt(n + 1.0) - 1.0) * 0.5)
			var on := n - (2 * r - 1) * (2 * r - 1)
			var side := on / (2 * r)
			var o := on % (2 * r) - r
			k += [Vector2i(o, -r), Vector2i(r, o), Vector2i(-o, r), Vector2i(-r, -o)][side]
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		tiles += 1
		var res := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		for b: Dictionary in t.vec.get("buildings", []):
			houses += 1 if b.c in ["house", "detached", "residential"] else 0
		for h: Dictionary in res.get("tree_houses", []):
			var name_: String = ("woods " if h.woods else "yard ") + h.kind
			tally[name_] = tally.get(name_, 0) + 1
			var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + h.p.x, (k.y + 1) * 1000.0 - h.p.y))
			var near := ""
			var best := 1200.0
			for a: Dictionary in AddressBook.read(k.x, k.y):
				if a.at.distance_to(h.p) < best:
					best = a.at.distance_to(h.p)
					near = "%s %s" % [AddressBook.number_text(a), AddressBook.street_name(a.street)]
			print("  %-13s %.5f,%.5f  floor %.1f, %s, %s, %s, trunk %.2f, size %.2f, %d things, %d + %d triangles, cut %d + %d, near %s (%.0f m)" % [name_, ll.x, ll.y, h.floor, h.ladder.type, h.get("walls_of", ""), TreeModels.species[TreeModels.of[h.model]].key, h.r, h.size, h.containers.size(),
				_triangles(h.main), _triangles(h.fine), h.trim.limbs.size(), h.trim.tips.size(), near, best])
	print("AUTOTEST treehouse scan: %d tiles, %d houses, %s" % [tiles, houses, tally])


static func _triangles(mesh: ArrayMesh) -> int:
	return 0 if mesh == null else mesh.surface_get_array_index_len(0) / 3


# ------------------------------------------------------------------ one after the other

## Builds one in the nearest tile, and gives it back.
func _make(n: int, only: String) -> Dictionary:
	var k := world.tile_of(world.to_world(player.global_position)) if not world._loaded.is_empty() else Vector2i.ZERO
	if not world._loaded.has(k):
		k = world._loaded.keys()[0]
	var tile: Dictionary = world._loaded[k]
	var t: Dictionary = tile.data
	var site := TreeHouses.Site.new(t, tile.occ, [])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["tree house test", n])
	var kinds := []
	for q: String in TreeHouses.IN_YARDS:
		kinds.append(["yard", q])
	for q: String in TreeHouses.IN_WOODS:
		kinds.append(["woods", q])
	if only != "":
		kinds = kinds.filter(func(e): return e[1] == only)
	var e: Array = kinds[n % kinds.size()]
	var ok := func(p: Vector2) -> bool: return not site.built(p, 1.0) and not site.cover(p) in [GroundPaint.WATER, GroundPaint.BANK, GroundPaint.TREE, GroundPaint.WETLAND] and not t.fence_cells.has(FenceKit.cell(p)) \
		and not Bunkers._road_near(t.vec.get("roads", []), p, 7.0)
	var d := site._begin(rng, {e[1]: 1.0}, e[0], e[0])
	var near := world.to_tile(k, player.global_position)
	for q in 6000:
		var p := Vector2(near.x, near.z) + Vector2.from_angle(rng.randf() * TAU) * (20.0 + q * 0.1)
		var h := site._here(d, p, rng.randf() * TAU, ok, 0.55 if e[0] == "yard" else 0.8, rng)
		if h.is_empty():
			continue
		h["bi"] = -1
		h["id"] = "test_%d" % n
		var ms := Time.get_ticks_usec()
		TreeHouseKit.build(h, t)
		h["ms"] = (Time.get_ticks_usec() - ms) / 1000.0
		TreeHouses.show(tile.node, h)
		tile.tree_houses.append(h)
		h["k"] = k
		return h
	return {}


func _gone(h: Dictionary) -> void:
	var tile: Dictionary = world._loaded[h.k]
	tile.tree_houses.erase(h)
	for n: Node in tile.node.get_children():
		if n.is_in_group("tree_houses"):
			n.queue_free()


func _all(args: Dictionary) -> void:
	var count := int(args.get("count", 40 if args.treehouse == "1" else 1))
	var ok := 0
	var ms := 0.0
	var tally := {}
	var home := player.global_position
	for n in range(int(args.get("from", 0)), int(args.get("from", 0)) + count):
		player.set_flying(true)
		player.global_position = home
		var h := _make(n, args.get("kind", ""))
		if h.is_empty():
			_wrong("no place for number %d" % n)
			continue
		ms += h.ms
		player.global_position = world._loaded[h.k].node.to_global((h.at as Transform3D) * Vector3(0, 0, 9))
		await _wait(0.15)
		if args.has("path"):
			print("%d: %s %s" % [n, h.kind, _about(h)])
			await _pictures(h, String(args.path).replace(".png", "_%d_%s" % [n, h.kind]), String(args.get("only", "")))
			_gone(h)
			continue
		var before := _failed
		await _try_out(h, "number %d, %s %s" % [n, h.kind, _about(h)])
		tally[h.kind] = tally.get(h.kind, 0) + 1
		ok += 1 if _failed == before else 0
		if ladders.on:
			ladders.leave()
		_gone(h)
	print("AUTOTEST treehouse tried: %d of %d ok, %.0f ms each to build, %s" % [ok, count, ms / count, tally])


func _about(h: Dictionary) -> String:
	return "(%s, %s, floor %.2f, %s, roof %s, rails %s, slide %d, r %.2f, model %d)" % ["woods" if h.woods else "yard", h.ladder.type, h.floor, h.walls_of, h.roof.type, h.rails, h.slide, h.r, h.model]


func _to_scene(h: Dictionary, p: Vector3) -> Vector3:
	return world._loaded[h.k].node.to_global((h.at as Transform3D) * p)


func _from_scene(h: Dictionary, p: Vector3) -> Vector3:
	return (h.at as Transform3D).affine_inverse() * world._loaded[h.k].node.to_local(p)


func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet
	player.velocity = Vector3.ZERO
	var d := at - (feet + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 0.5))
	await _wait(0.2)


## Walks straight on until it gets there or time is up.
func _walk(h: Dictionary, to: Vector3, time := 4.0) -> bool:
	var goal := _to_scene(h, to)
	while time > 0.0:
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < 0.15:
			break
		player.set_look(atan2(-d.x, -d.z), 0.0)
		player.auto_move = Vector2(0, -0.6)
		await get_tree().physics_frame
		time -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.3)
	return time > 0.0


func _try_out(h: Dictionary, what: String) -> void:
	var f: float = h.floor
	var land: Vector3
	if h.ladder.type == "stairs":
		var x: float = h.ladder.x
		var z0: float = h.ladder.z
		land = Vector3(x, f, z0 - 0.5)
		await _stand(_to_scene(h, Vector3(x, 0.8, z0 + f * TreeHouseKit.FLIGHT + 0.7)), _to_scene(h, Vector3(x, 1.5, z0)))
		await _wait(0.4)
		if not await _walk(h, land, 8.0) or absf(_from_scene(h, player.global_position).y - f) > 0.15:
			_wrong("stairs up, at %s of %s: %s" % [_from_scene(h, player.global_position), land, what])
			return
	else:
		var wrong := await _up_and_down(h)
		if wrong != "":
			_wrong(wrong + ": " + what)
			return
		land = (h.at as Transform3D).affine_inverse() * (h.way.land as Vector3)
	# Everywhere one can stand in it, from where one gets on.
	var step := 0.07
	var start := Vector2i(roundi(land.x / step), roundi(land.z / step))
	var seen := {start: true}
	var list := [start]
	var room := 0
	while not list.is_empty():
		var c: Vector2i = list.pop_back()
		if not Geometry2D.is_point_in_polygon(Vector2(c) * step, h.poly):
			if not h.has("porch") or not (h.porch as Rect2).has_point(Vector2(c) * step):
				continue
		if not player.fits(_to_scene(h, Vector3(c.x * step, f + 0.02, c.y * step))):
			continue
		room += 1
		for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(c + o):
				seen[c + o] = true
				list.append(c + o)
	var area := room * step * step
	if area < (0.5 if h.kind == "blind" else 1.0):
		_wrong("room for the feet %.2f m2: %s" % [area, what])
	if h.has("cabin") and h.kind != "ruin":
		var inside := seen.keys().any(func(c): return player.fits(_to_scene(h, Vector3(c.x * step, f + 0.02, c.y * step))) and (h.cabin as Rect2).grow(-0.4).has_point(Vector2(c) * step))
		if not inside:
			_wrong("can't get into the cabin: " + what)
			_map(h, seen, step)
	print("  %.1f m2 for the feet, %d things: %s" % [area, h.containers.size(), what])
	# What is in it can be looked into.
	for c: Dictionary in h.containers:
		var m: Vector3 = (h.at as Transform3D).affine_inverse() * ((c.at as Transform3D) * (c.box as AABB).get_center())
		var found := false
		for q: Vector2i in seen:
			var p := Vector3(q.x * step, f + 0.02, q.y * step)
			if found or p.distance_to(m) > 1.9 or not player.fits(_to_scene(h, p)):
				continue
			var eye := _to_scene(h, p) + Player.EYE
			found = main.searcher.find(eye, (_to_scene(h, m) - eye).normalized()).get("key", "") == c.key
		if not found:
			_wrong("%s can't be searched, at %s: %s" % [c.get("name", c.key), m, what])
	# Down the slide.
	if h.slide != 0:
		var z := TreeHouses.slide_z(h)
		var x: float = h.deck.end.x if h.slide > 0 else h.deck.position.x
		await _stand(_to_scene(h, Vector3(x - h.slide * 0.5, f + 0.05, z)), _to_scene(h, Vector3(x + h.slide * 3.0, f, z)))
		await _walk(h, Vector3(x + h.slide * (f * TreeHouseKit.SLIDE + 1.0), 0, z), 5.0)
		var feet := _from_scene(h, player.global_position)
		if absf(feet.y) > 0.9 or absf(feet.x - x) < f:
			_wrong("slide, at %s: %s" % [feet, what])
	# Over the railing.
	if h.rails != "none" and h.ladder.type != "stairs":
		await _stand(_to_scene(h, Vector3(land.x, f + 0.05, land.z)), _to_scene(h, land))
		var over := false
		for q in 8:
			player.set_look(q * PI * 0.25, 0.0)
			await get_tree().physics_frame
			over = over or not main.gates.way_over().is_empty()
		if not over:
			print("  (no way over the railing from the ladder: %s)" % what)


## Its floor from above, the front at the bottom: o where one gets to, . where there would be room.
func _map(h: Dictionary, seen: Dictionary, step: float) -> void:
	var d := (h.deck as Rect2).grow(0.1)
	for j in range(floori(d.position.y / step), ceili(d.end.y / step), 2):
		var line := ""
		for i in range(floori(d.position.x / step), ceili(d.end.x / step)):
			var room := player.fits(_to_scene(h, Vector3(i * step, float(h.floor) + 0.02, j * step)))
			line += ("o" if seen.has(Vector2i(i, j)) else ".") if room else "#"
		print("    ", line)
	print("    walls ", h.walls.map(func(w): return [w.a, w.b, w.holes.filter(func(o): return o.door)]), " ladder ", h.ladder, " deck ", h.deck)


## "" or what went wrong.
func _up_and_down(h: Dictionary) -> String:
	var l: Dictionary = h.way
	var node: Node3D = world._loaded[h.k].node
	var i := Vector3(l["in"].x, 0, l["in"].y)
	var start := node.to_global(Vector3(l.body.x, float(l.low) + 0.25, l.body.y)) - i * 0.45
	if not player.fits(start):
		return "no room at the bottom"
	await _stand(start, node.to_global(Vector3(l.p.x, float(l.low) + 1.5, l.p.y)))
	if ladders.prompt(true) == "":
		return "not offered at the bottom"
	await _press(JOY_BUTTON_X)
	if not ladders.on:
		return "doesn't take hold"
	var high := float(l.top) - float(l.low)
	player.auto_move = Vector2(0, -1)
	var left := high / Ladders.SPEED + 3.0
	while ladders.on and left > 0.0:
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.5)
	var feet := node.to_local(player.global_position)
	if ladders.on or feet.distance_to(l.land) > 0.35 or not player.is_on_floor():
		return "not up there: %s from where it should be, on floor %s" % [feet - l.land, player.is_on_floor()]
	if not player.fits(player.global_position + Vector3.UP * 0.05):
		return "stuck up there"
	await _stand(player.global_position, node.to_global(Vector3(l.p.x, float(l.rail) + 0.2, l.p.y)))
	if ladders.prompt(true) == "":
		return "not offered up there"
	await _press(JOY_BUTTON_X)
	if not ladders.on:
		return "doesn't take hold up there"
	player.auto_move = Vector2(0, 1)
	left = high / Ladders.SPEED + 4.0
	while ladders.on and left > 0.0:
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.4)
	feet = node.to_local(player.global_position)
	if ladders.on or absf(feet.y - float(l.low)) > 0.9 or not player.is_on_floor():
		return "not down again: %.2f over the bottom, on floor %s" % [feet.y - float(l.low), player.is_on_floor()]
	return ""


# ------------------------------------------------------------------ pictures

## Only what is saved is drawn: with a software renderer that is most of the time.
func _save(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _q in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	print("Saved screenshot ", path)


func _real(args: Dictionary) -> void:
	var best := _nearest()
	if best.is_empty():
		_wrong("none here")
		return
	print("%s %s" % [best.kind, _about(best)])
	await _pictures(best, String(args.path).replace(".png", ""), String(args.get("only", "")))


func _nearest() -> Dictionary:
	var best := {}
	var here := world.to_world(player.global_position)
	for k: Vector2i in world._loaded:
		for h: Dictionary in world._loaded[k].tree_houses:
			h["k"] = k
			if best.is_empty() or here.distance_to(Vector2(k.x * 1000.0 + h.p.x, (k.y + 1) * 1000.0 - h.p.y)) < here.distance_to(Vector2(best.k.x * 1000.0 + best.p.x, (best.k.y + 1) * 1000.0 - best.p.y)):
				best = h
	return best


## With and without all tree houses, by turns.
func _cost() -> void:
	var h := _nearest()
	if h.is_empty():
		_wrong("none here")
		return
	player.global_position = _to_scene(h, Vector3(3.0, 1.0, 10.0))
	var way := _to_scene(h, Vector3(0, h.floor, 0)) - player.global_position - Player.EYE
	player.set_look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	var all := get_tree().get_nodes_in_group("tree_houses")
	var ms := [[], []]
	for round_ in 8:
		for n: Node3D in all:
			n.visible = round_ % 2 == 0
		for _q in 3:
			await get_tree().process_frame
		var from := Time.get_ticks_usec()
		for _q in 5:
			await get_tree().process_frame
		if round_ > 1:
			ms[round_ % 2].append((Time.get_ticks_usec() - from) / 5000.0)
		if round_ < 2:
			print("  %s: %d triangles, %d draw calls" % ["with" if round_ == 0 else "without", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("COST of a tree house: %.0f ms with, %.0f ms without" % [ms[0].min(), ms[1].min()])


func _pictures(h: Dictionary, path: String, only := "") -> void:
	var f: float = h.floor
	var d: Rect2 = h.deck
	var m := d.get_center()
	player.set_flying(true)
	var views := {
		"front": [Vector3(m.x + 3.2, 1.0, d.end.y + 6.0), Vector3(m.x * 0.5, f + 0.7, 0)],
		"side": [Vector3(d.position.x - 6.0, 0.1, 3.0), Vector3(m.x, f + 0.5, 0.4)],
		"back": [Vector3(4.5, f + 1.5, d.position.y - 5.5), Vector3(m.x, f + 0.6, m.y)],
		"whole": [Vector3(m.x - 9.0, 0.6, d.end.y + 13.0), Vector3(0, f + 3.0, 0)],
		"top": [Vector3(m.x + 4.0, f + 4.0, d.end.y + 3.5), Vector3(m.x, f + 1.6, m.y)],
		"under": [Vector3(d.position.x - 0.7, -0.6, d.end.y + 1.2), Vector3(0.3, f, 0.2)],
	}
	if h.has("cabin"):
		var c := (h.cabin as Rect2).grow(-0.65 if h.kind == "round" else 0.0)
		views["inside"] = [Vector3(c.position.x + 0.45, f - 0.05, c.end.y - 0.45), Vector3(c.end.x - 0.5, f + 0.8, c.position.y + 0.4)]
		views["inside2"] = [Vector3(c.end.x - 0.45, f - 0.05, c.position.y + 0.45), Vector3(c.position.x + 0.3, f + 0.8, c.end.y - 0.3)]
	else:
		views["inside"] = [Vector3(d.position.x + 0.5, f, d.end.y - 0.5), Vector3(d.end.x, f + 0.6, d.position.y)]
	for name_: String in views:
		if only != "" and not name_ in only.split(","):
			continue
		player.global_position = _to_scene(h, views[name_][0])
		var way := _to_scene(h, views[name_][1]) - player.global_position - Player.EYE
		player.set_look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
		await _wait(0.3)
		await _save(path + "_" + name_ + ".png")
	if (only == "" or "climb" in only.split(",")) and h.has("way"):
		var l: Dictionary = h.way
		var node: Node3D = world._loaded[h.k].node
		var i := Vector3(l["in"].x, 0, l["in"].y)
		player.set_third_person(true)
		await _stand(node.to_global(Vector3(l.body.x, float(l.low) + 0.25, l.body.y)) - i * 0.4, node.to_global(Vector3(l.p.x, float(l.low) + 1.5, l.p.y)))
		await _press(JOY_BUTTON_X)
		player.auto_move = Vector2(0, -1)
		await _wait(0.6 * f / Ladders.SPEED)
		player.auto_move = Vector2.ZERO
		player.set_look(player.rotation.y + 0.9, 0.0)
		await _wait(0.4)
		await _save(path + "_climb.png")
		player.set_third_person(false)
		if ladders.on:
			ladders.leave()
		player.set_flying(true)
