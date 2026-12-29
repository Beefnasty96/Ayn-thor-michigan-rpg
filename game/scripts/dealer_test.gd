class_name DealerTest
extends Node
## Builds the car dealerships whose map data is on this machine, without showing them, and reports what is missing. Run with
##   --headless -- --radius=0 --far=0 --dealers=scan [--part=0/4] [--from=0 --to=200 | --only=3,7] [--every=10] [--brand=2] [--draw=DIR] [--views=DIR]
##   --headless --fixed-fps 60 -- --radius=0 --far=0 --dealers=drive --only=3,7       a showroom's car out through its door
##   -- --radius=0 --far=0 --dealers=cars --kinds=scamry,bmwhy --draw=x.png     these cars in rows of five, on the lot before a dealership
## --draw saves a floor plan of each. --views writes DIR/shots.txt for --shots, with pictures from the road, the showroom and the service department.
## A dealership is fine with a door for customers, 2 to 10 cars altogether, two of them outside, all of its rooms open to people, a
## counter in the showroom and nothing in it that can't be reached.

var _draw_to := ""
var _sums := {}


func run(main: Node, args: Dictionary) -> void:
	if args.dealers == "drive":
		await _drive(main, args.get("only", "").split(","))
		return
	if args.dealers == "cars":
		await _line_up(main, args.get("kinds", "").split(",", false), args.draw)
		return
	_draw_to = args.get("draw", "")
	var shops := data()
	var part := String(args.get("part", "0/1")).split("/")
	var by_tile := {}
	for n in range(int(args.get("from", "0")), mini(shops.size(), int(args.get("to", "99999")))):
		if (args.has("only") and not str(n) in args.only.split(",")) or n % int(args.get("every", "1")) != 0 or (args.has("brand") and int(shops[n][5]) != int(args.brand)):
			continue
		var k := Vector2i(floori(float(shops[n][0]) / 1000.0), floori(float(shops[n][1]) / 1000.0))
		if absi(k.x * 7 + k.y) % int(part[1]) != int(part[0]) or main.streamer.catalog.status(k) != MapCatalog.TILE:
			continue
		if not by_tile.has(k):
			by_tile[k] = []
		by_tile[k].append(n)
	var assets: Dictionary = WorldAssets.new().shared
	var bad := 0
	var done := 0
	for k: Vector2i in by_tile:
		var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		var before := Time.get_ticks_msec()
		var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, assets)
		_count("ms full tiles", Time.get_ticks_msec() - before)
		before = Time.get_ticks_msec()
		if not t.dls.is_empty():
			DealerExterior.build(t, tile.doors, tile.occ)
			_count("ms outsides once more", Time.get_ticks_msec() - before)
		for piece: String in ["near", "fine", "tall"]:
			var mesh: ArrayMesh = tile.dealer.get(piece)
			if mesh != null and mesh.get_surface_count() > 0:
				_count("vertices outside, " + piece, mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
				if Array(mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]).any(func(c): return c.a > 0.999 and not c.is_equal_approx(Color(Skins.SECOND, 1.0))):
					print("  %s: a color without a texture outside" % k)
					bad += 1
		for n: int in by_tile[k]:
			var at := McFatface._local(t, shops[n][0], shops[n][1])
			var mine: Array = t.dls.filter(func(v): return v.at.distance_to(at) < 0.5)
			if mine.is_empty():
				_count("no building (another store has it, or it is on the next tile)")
				continue
			done += 1
			bad += int(not _check(t, tile, mine[0], n, k).is_empty())
			if args.has("views"):
				_views(main, args.views, n, k, mine[0], t)
	var keys := _sums.keys()
	keys.sort()
	for key: String in keys:
		print("   %6d  %s" % [_sums[key], key])
	print("DEALERS shops=%d bad=%d" % [done, bad])
	get_tree().quit()


static func data() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/dealers.json")).stores


func _count(what: String, by := 1) -> void:
	_sums[what] = int(_sums.get(what, 0)) + by


## dir/shots.txt: from the road, from closer by, in the showroom, before the hoists.
func _views(main: Node, dir: String, n: int, k: Vector2i, mcf: Dictionary, t: Dictionary) -> void:
	var f := FileAccess.open(dir.path_join("shots.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(dir.path_join("shots.txt")) else FileAccess.WRITE)
	f.seek_end()
	var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
	var ext := McFatface.extent(ring, mcf.to)
	var lay: Dictionary = mcf.lay
	var wide: float = lay.width
	var far := clampf(wide * 0.62 + 7.0, 13.0, 34.0)
	var list := [["road", -far, wide * 0.10, 0.0, wide * 0.5, 3.0, 2.0], ["other", -far * 0.7, wide * 0.95, 0.0, wide * 0.45, 1.9, 6.0],
		["show", float(lay.front) - 0.9, lerpf(lay.hall[0], lay.hall[1], 0.12), 1.0, lerpf(lay.hall[0], lay.hall[1], 0.62), 1.9, -8.0],
		["desk", 1.0, lerpf(lay.hall[0], lay.hall[1], 0.30), float(lay.front), lerpf(lay.hall[0], lay.hall[1], 0.62), 1.9, -8.0]]
	if not lay.service.is_empty():
		list.append(["service", float(lay.service[0]) + 0.8, float(lay.service[2]) + 0.8, float(lay.service[1]), float(lay.service[3]) - 1.0, 2.1, -6.0])
	list.push_front(list[2])                 # Cars show up a moment after the tile.
	for v: Array in list:
		var from := Dealer.point(mcf, ext, v[1], v[2])
		var to := Dealer.point(mcf, ext, v[3], v[4]) - from
		var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + from.x, (k.y + 1) * 1000.0 - from.y))
		f.store_line("%s/%d_%s.png %.7f %.7f %.1f %.1f %.2f" % [dir, n, v[0], ll.x, ll.y, rad_to_deg(atan2(to.x, -to.y)), v[6], v[5]])


func _check(t: Dictionary, tile: Dictionary, mcf: Dictionary, n: int, k: Vector2i) -> Array:
	var b: Dictionary = t.vec.buildings[mcf.bi]
	var plan: Dictionary = tile.doors[mcf.bi]
	var trouble := []
	var who := int(mcf.brand) - Dealer.FIRST
	if plan.is_empty() or plan.kind != Dealer.KIND:
		print("  %d %s bi=%d %s: no way in   TROUBLE" % [n, k, mcf.bi, b.c])
		_count("TROUBLE no way in")
		return ["door"]
	if not plan.has("extra") or mcf.doors.size() > 0 and not mcf.doors[int(plan.q)]:
		trouble.append("door where there is no glass")
	var doors := InteriorBuilder.all_doors(plan)
	var before := Time.get_ticks_msec()
	var r := InteriorBuilder.build(b, t, plan)
	_count("ms inside", Time.get_ticks_msec() - before)
	before = Time.get_ticks_msec()
	var rooms := {}
	var groups := {}
	var many := 0
	var hoisted := 0
	var lists := []
	for e: Dictionary in r.get("homes", []):
		if not e.has("mcf"):
			continue
		var h := HomeFurnish.furnisher(e)
		var list := h.furnish(e)
		rooms[e.use] = int(rooms.get(e.use, 0)) + 1
		lists.append([e, h, list])
		many += list.size()
		for p: Dictionary in list:
			_count("  piece " + String(p.d.g[0]) if String(p.d.id).begins_with("dl_") else "  other pieces")
			for g: String in p.d.g:
				groups[g] = int(groups.get(g, 0)) + 1
			if "vv_lift" in p.d.g and not p.l.empty:
				hoisted += 1
			for bad: String in ["vv_car", "vv_oldcar", "vv_wreck", "vv_masked", "vv_name", "vv_emblem", "vv_sign", "vv_prices", "vv_poster", "vv_decor"]:
				if bad in p.d.g:
					trouble.append("a " + String(p.d.id))
		h.s.reach.cut_off(h._solids)
		var spots := h.s.reach.spots()
		for q in list.size():
			if list[q].d.has("lb") and not h.can_search(q, spots):
				trouble.append("can't search %s in %s" % [list[q].d.id, e.use])
	_count("ms furnishing", Time.get_ticks_msec() - before)
	var home := "%d_%d_%d" % [t.i, t.j, mcf.bi]
	var cars: Array = tile.cars.filter(func(c): return c.home == home)
	var inside := cars.filter(func(c): return c.has("floor")).size()
	var all := cars.size() + hoisted
	if all < Dealer.FEWEST or all > Dealer.MOST:
		trouble.append("%d cars" % all)
	if cars.size() - inside < 2:
		_count("fewer than two outside")
	if hoisted > int(mcf.raised):
		trouble.append("too many on hoists")
	for c: Dictionary in cars:
		if who < Dealer.MAKES and not c.kind in Dealer.STOCK[who]:
			trouble.append("somebody else's car")
	var front := "dl_sales" if mcf.lay.small else "dl_show"
	if not rooms.has(front):
		trouble.append("no " + front)
	elif int(groups.get("dl_counter", 0)) + int(groups.get("dl_countersmall", 0)) == 0:
		trouble.append("no counter")
	var many_rooms := 0
	for e: Array in mcf.lay.rooms:
		many_rooms += 1
	var bays: int = mcf.bays.size()
	if not mcf.tall and rooms.values().reduce(func(a, c): return a + c, 0) < many_rooms:
		var missing := []
		for e: Array in mcf.lay.rooms:
			if not rooms.has(e[0]) and not e[0] in missing:
				missing.append(e[0])
		_count("dealerships with fewer rooms than planned")
		if not missing.is_empty():
			_count("no " + ", ".join(missing))
	_count("cars: %d" % all)
	_count("in showrooms", inside)
	_count("on hoists", hoisted)
	_count("bay doors", bays)
	_count("with a service department", int(not mcf.lay.service.is_empty()))
	_count("... and no bay door", int(not mcf.lay.service.is_empty() and bays == 0))
	_count("pieces", many)
	_count("small ones", int(mcf.lay.small))
	_count("tall ones", int(mcf.tall))
	if _draw_to != "":
		_draw(b, lists, doors, mcf, "%s/%04d.png" % [_draw_to, n])
	for w: String in trouble:
		_count("TROUBLE " + w)
	print("  %d %s bi=%d %s %.0f m2, %.1f deep x %.1f, showroom %.1f, cars %d (%d inside, %d raised), bays %d, %s, %d pieces, storey %.1f x %d%s" % [n, k, mcf.bi, Dealer.SIGNS[who],
		absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))), mcf.lay.length, mcf.lay.width, mcf.lay.front, all, inside, hoisted, bays, rooms, many, plan.facade.storey, plan.facade.floors,
		"" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble)])
	return trouble


## Floor plan, 20 pixels per meter. White dots: the front of a piece. Doors for cars are orange, cars pink.
func _draw(b: Dictionary, lists: Array, doors: Array, mcf: Dictionary, file: String) -> void:
	const PX := 20.0
	const ROOMS := {"dl_show": Color(0.30, 0.40, 0.52), "dl_sales": Color(0.30, 0.40, 0.52), "dl_service": Color(0.32, 0.33, 0.36), "dl_office": Color(0.45, 0.38, 0.30), "dl_finance": Color(0.50, 0.30, 0.30),
		"dl_restroom": Color(0.30, 0.46, 0.40), "dl_parts": Color(0.36, 0.32, 0.42), "dl_store": Color(0.42, 0.32, 0.36), "dl_lounge": Color(0.36, 0.46, 0.32)}
	var fr := InteriorBuilder.Frame.new(InteriorBuilder._ring(b))
	var ring := PackedVector2Array()
	for p in InteriorBuilder._ring(b):
		ring.append(fr.to_f(p))
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(1.5)
	var img := Image.create_empty(int(box.size.x * PX), int(box.size.y * PX), false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.12))
	var to := func(r: Rect2) -> Rect2i: return Rect2i((r.position - box.position) * PX, r.size * PX)
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var p := box.position + Vector2(x + 2, y + 2) / PX
			if Geometry2D.is_point_in_polygon(p, ring):
				var c := Color(0.2, 0.2, 0.2)
				for e: Array in lists:
					if e[1].s.has_point(p):
						c = ROOMS.get(e[0].use, c)
				img.fill_rect(Rect2i(x, y, 4, 4), c)
	for e: Array in lists:
		for r: Rect2 in e[1].s.blocked:
			img.fill_rect(to.call(r.intersection(e[1].s.box)), Color(0.42, 0.46, 0.42))
		for r: Rect2 in e[1].s.solid:
			img.fill_rect(to.call(r), Color(0.95, 0.45, 0.65))
		for p: Dictionary in e[2]:
			var c := Color.from_hsv(absi(hash(p.d.g[0])) % 97 / 97.0, 0.65, 0.85)
			if p.has("solids"):
				img.fill_rect(to.call(p.at), Color(0.55, 0.52, 0.40))
				for r: Rect2 in p.solids:
					img.fill_rect(to.call(r), Color(0.95, 0.80, 0.2))
			else:
				img.fill_rect(to.call(p.at), c if p.solid else c.darkened(0.4))
			var mid: Vector2 = p.at.get_center() + RoomSurvey.inward(p.side) * float(p.s.z) * 0.4
			img.fill_rect(Rect2i(Vector2i((mid - box.position) * PX) - Vector2i.ONE * 2, Vector2i(5, 5)), Color.WHITE)
	for d: Dictionary in doors:
		var half: Vector2 = d.e * InteriorBuilder.door_w(d) * 0.5
		img.fill_rect(to.call(Rect2(fr.to_f(d.c - half), Vector2.ZERO).expand(fr.to_f(d.c + half)).grow(0.12)), Color(1.0, 0.5, 0.1) if d.has("bay") else (Color(0.3, 1.0, 0.4) if not d.has("back") else Color(0.9, 0.2, 0.2)))
	img.save_png(file)


## The car behind the big door of these showrooms: does it stand on the floor, does the door stop it, does it get out?
func _drive(main: Node, only: Array) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var cars: Cars = main.cars
	var failed := 0
	cars.no_gift = true
	player.set_flying(true)
	for id: String in only:
		var shop: Array = data()[int(id)]
		var w := Vector2(shop[0], shop[1])
		var k := Vector2i(floori(w.x / 1000.0), floori(w.y / 1000.0))
		player.global_position = world.to_scene(w, 600.0)
		for _f in 5:
			await get_tree().physics_frame
		while world.pending_count() > 0 or not world._loaded.has(k):
			await get_tree().process_frame
			OS.delay_msec(3)
		var t: Dictionary = world._loaded[k].data
		var mine: Array = t.dls.filter(func(v): return v.at.distance_to(McFatface._local(t, w.x, w.y)) < 0.5)
		if mine.is_empty():
			print("  %s: no building" % id)
			continue
		var bi: int = mine[0].bi
		var key := Openings.key_of(k, bi)
		var doors := InteriorBuilder.all_doors(world._loaded[k].doors[bi])
		var n := -1
		for q in doors.size():
			if doors[q].get("use", "") == "show":
				n = q
		if n < 0:
			print("  %s: no door for its cars" % id)
			continue
		var d: Dictionary = doors[n]
		var inside: Vector2 = d.c + d["in"] * 3.5
		player.global_position = world.to_scene(Cars.world_of(k, d.c + d["in"] * 8.5), float(d.floor) + 0.5)
		world.update_interiors_now()
		while not world._interiors.get(key, {}).has("windows") or world.interiors_pending() > 0:
			await get_tree().process_frame
			OS.delay_msec(3)
		await get_tree().create_timer(2.0).timeout
		var car: Car = null
		for c: Car in cars.live.values():
			if world.to_world(c.global_position).distance_to(Cars.world_of(k, inside)) < 2.6:
				car = c
		if car == null:
			print("  %s: no car behind the door, %d live   FAILED" % [id, cars.live.size()])
			failed += 1
			continue
		var up := car.global_position.y - world.to_scene(Cars.world_of(k, inside), float(d.floor)).y
		Cars.make_good(car.state)
		car.refresh()
		player.set_flying(false)
		player.get_on(car)
		car.running = true
		var out := Vector3(-d["in"].x, 0, -d["in"].y)
		var ahead := 1.0 if (-car.global_basis.z).dot(out) > 0.0 else -1.0
		for open: bool in [false, true]:
			world.openings.set_door(key, n, open)
			player.auto_move = Vector2.ZERO
			await get_tree().create_timer(2.2).timeout
			var past := -9.0
			var time := 0.0
			while time < 7.0 and past < 7.0:
				player.auto_move = Vector2(0, -0.4 * ahead)
				await get_tree().physics_frame
				time += 1.0 / Engine.physics_ticks_per_second
				var p := world.to_world(car.global_position)
				past = -(Vector2(p.x - k.x * 1000.0, (k.y + 1) * 1000.0 - p.y) - (d.c as Vector2)).dot(d["in"])
			player.auto_move = Vector2.ZERO
			var ok := (past > 4.0 if open else past < 0.5) and absf(up) < 0.25
			failed += int(not ok)
			print("  %s %s, %s, %.2f m over the floor, %s: %.1f m out after %.1f s, step %.2f, tilt %.0f   %s" % [id, car.state.kind, "ahead" if ahead > 0.0 else "in reverse", up, "open" if open else "closed", past, time,
				d.floor - d.ground, rad_to_deg(acos(clampf(car.global_basis.y.y, -1.0, 1.0))), "ok" if ok else "FAILED"])
		player.get_off()
		player.set_flying(true)
	print("DEALERS drive: %d failed" % failed)
	get_tree().quit(int(failed > 0))


## These cars in rows of five on the lot in front of the first dealership with a big one (Toyoyo in Traverse City).
func _line_up(main: Node, kinds: Array, file: String) -> void:
	var world: WorldStreamer = main.streamer
	main.cars.no_gift = true
	main.hud.visible = false
	main.crosshair.visible = false
	main.player.set_flying(true)
	RenderingServer.render_loop_enabled = false
	var shop: Array = data()[478]
	var w := Vector2(shop[0], shop[1])
	main.player.global_position = world.to_scene(w, 260.0)
	for _f in 5:
		await get_tree().physics_frame
	while world.pending_count() > 0:
		await get_tree().process_frame
	var k := Vector2i(floori(w.x / 1000.0), floori(w.y / 1000.0))
	var t: Dictionary = world._loaded[k].data
	var mcf: Dictionary = t.dls.filter(func(v): return v.at.distance_to(McFatface._local(t, w.x, w.y)) < 0.5)[0]
	var ext := McFatface.extent(InteriorBuilder._ring(t.vec.buildings[mcf.bi]), mcf.to)
	var mid := Cars.world_of(k, Dealer.point(mcf, ext, -34.0, float(mcf.lay.width) * 0.5))
	var to := Vector2(mcf.to.x, -mcf.to.y)
	var side := to.orthogonal()
	for id: String in main.cars.records.keys():
		if main.cars.records[id].w.distance_to(mid) < 26.0:
			main.cars._remove(id)
	for n in kinds.size():
		var at: Vector2 = mid + side * (n % 5 - 2) * 3.3 - to * (n / 5) * 7.0
		if main.cars.put(kinds[n], [0, 3, 1, 5, 2, 4][n % 6], at, atan2(-to.x, to.y) + 0.45) == null:
			print("no room for ", kinds[n])
	var eye := mid + to * 13.5
	main.player.global_position = world.to_scene(eye, world.height_at(eye) + 4.6)
	main.player.set_process(false)
	main.player.set_physics_process(false)
	main.cover.grow_now()
	await get_tree().create_timer(1.5).timeout
	var cam := Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	cam.look_at_from_position(world.to_scene(eye, world.height_at(eye) + 5.6), world.to_scene(mid - to * 5.0, world.height_at(mid) + 0.4))
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for _f in 5:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(file)
	get_tree().quit()
