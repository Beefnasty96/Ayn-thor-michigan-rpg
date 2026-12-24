class_name VulvaleanTest
extends Node
## Builds the Vulvaleans and Family Steal Mechanics whose map data is on this machine, without showing them,
## and reports what is missing. Run with
##   --headless -- --radius=0 --far=0 --vulvalean=scan [--from=0 --to=200 | --only=3,7] [--every=10] [--draw=DIR] [--full=1] [--views=DIR]
##   --headless --fixed-fps 60 -- --radius=0 --far=0 --vulvalean=drive --only=3,7      through their bay doors, closed and open
## --draw saves a floor plan of each; --full builds whole tiles, signs and all, instead of just the shops.
## --views writes DIR/shots.txt for --shots, with three pictures of each: the front, the bays, the waiting room.
## A shop is fine with a door for customers, a bay door unless the ground is too steep, at least one hoist and
## one toolbox, and nothing in it that can't be reached.

var _draw_to := ""
var _sums := {}


func run(main: Node, args: Dictionary) -> void:
	if args.vulvalean == "drive":
		await _drive(main, args.get("only", "1704").split(","))
		return
	_draw_to = args.get("draw", "")
	InteriorBuilder.debug = args.has("debug")
	var shops := Vulvalean.data()
	var by_tile := {}
	for n in range(int(args.get("from", "0")), mini(shops.size(), int(args.get("to", "99999")))):
		if (args.has("only") and not str(n) in args.only.split(",")) or n % int(args.get("every", "1")) != 0:
			continue
		var k := Vector2i(floori(float(shops[n][0]) / 1000.0), floori(float(shops[n][1]) / 1000.0))
		if not by_tile.has(k):
			by_tile[k] = []
		by_tile[k].append(n)
	var assets: Dictionary = WorldAssets.new(0.1).shared if args.has("full") else {}
	var bad := 0
	var done := 0
	var skipped := 0
	for k: Vector2i in by_tile:
		var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			skipped += by_tile[k].size()
			continue
		var before := Time.get_ticks_msec()
		var plans := {}
		if args.has("full"):
			var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, assets)
			_count("ms full tile", Time.get_ticks_msec() - before)
			for vv: Dictionary in t.vv:
				plans[vv.bi] = tile.doors[vv.bi]
			if not t.vv.is_empty() and not (tile.vulvalean as Dictionary).has("near"):
				print("  %s: nothing outside" % k)
			for part: String in ["near", "fine", "tall"]:
				var mesh: ArrayMesh = tile.vulvalean.get(part) if not t.vv.is_empty() else null
				if mesh != null and Array(mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]).any(func(c): return c.a > 0.999 and not c.is_equal_approx(Color(Skins.SECOND, 1.0))):
					print("  %s: a color without a texture outside" % k)
					bad += 1
		else:
			plans = plan_shops(t)
			_count("ms planning", Time.get_ticks_msec() - before)
		for n: int in by_tile[k]:
			var at := McFatface._local(t, shops[n][0], shops[n][1])
			var mine: Array = t.vv.filter(func(v): return v.at.distance_to(at) < 0.5)
			if mine.is_empty():
				_count("no building (another store has it, or it is on the next tile)")
				continue
			done += 1
			bad += int(not _check(t, plans[mine[0].bi], mine[0], n, k).is_empty())
			var lay := _lay_of(plans[mine[0].bi], mine[0])
			if args.has("views") and not lay.is_empty():
				_views(main, args.views, n, k, lay)
	var keys := _sums.keys()
	keys.sort()
	for key: String in keys:
		print("   %6d  %s" % [_sums[key], key])
	print("VULVALEAN shops=%d bad=%d without map data=%d" % [done, bad, skipped])
	get_tree().quit()


func _views(main: Node, dir: String, n: int, k: Vector2i, lay: Dictionary) -> void:
	var f := FileAccess.open(dir.path_join("shots.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(dir.path_join("shots.txt")) else FileAccess.WRITE)
	f.seek_end()
	var long: float = lay.long
	var far := clampf(long * 0.75 + 4.0, 11.0, 24.0)
	for v: Array in [["front", Vulvalean.point(lay, -far, long * 0.2), Vulvalean.point(lay, 0.0, long * 0.5), 2.0, 5.0],
			["bays", Vulvalean.point(lay, 1.0, float(lay.lobby) + 0.8), Vulvalean.point(lay, minf(lay.deep, 9.0), long - 1.5), 2.3, -8.0],
			["lobby", Vulvalean.point(lay, 0.8, maxf(float(lay.lobby) - 0.7, 0.6)), Vulvalean.point(lay, maxf(lay.lobby_deep, 3.0) - 0.8, 0.8), 1.9, -10.0]]:
		var to: Vector2 = v[2] - v[1]
		var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + v[1].x, (k.y + 1) * 1000.0 - v[1].y))
		f.store_line("%s/%d_%s.png %.7f %.7f %.1f %.1f %.2f" % [dir, n, v[0], ll.x, ll.y, rad_to_deg(atan2(to.x, -to.y)), v[4], v[3]])


func _count(what: String, by := 1) -> void:
	_sums[what] = int(_sums.get(what, 0)) + by


## The plans of a tile's shops only, as MapTileBuilder.build() makes them.
static func plan_shops(t: Dictionary) -> Dictionary:
	McFatface.prepare(t)
	AllMart.prepare(t)
	var buildings: Array = t.vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
	var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
	McFatface.rename(buildings, listings)
	AllMart.rename(buildings, listings)
	Vulvalean.open_shops(t, grid, listings)
	var occ := InteriorBuilder.building_grid(buildings)
	var out := {}
	for vv: Dictionary in t.vv:
		var b: Dictionary = buildings[vv.bi]
		out[vv.bi] = InteriorBuilder.plan_building(b, t, grid, listings.get(vv.bi, []), occ, vv.bi)
		Facade.plan(b, t, out[vv.bi], vv.bi, occ)
	return out


static func _lay_of(plan: Dictionary, vv: Dictionary) -> Dictionary:
	for u: Dictionary in plan.get("units", []):
		if u.kind == "mechanic":
			return u.lay
	return vv.lay


func _check(t: Dictionary, plan: Dictionary, vv: Dictionary, n: int, k: Vector2i) -> Array:
	var b: Dictionary = t.vec.buildings[vv.bi]
	var trouble := []
	var kind := "shared" if vv.share else "own"
	if plan.is_empty():
		print("  %d %s bi=%d %s: no way in   TROUBLE" % [n, k, vv.bi, b.c])
		_count(kind + ", no way in")
		return ["door"]
	var lay := _lay_of(plan, vv)
	if lay.is_empty():
		print("  %d %s bi=%d %s: no room for a shop   TROUBLE" % [n, k, vv.bi, kind])
		_count(kind + ", no room")
		return ["layout"]
	var doors := InteriorBuilder.all_doors(plan)
	var bays := doors.filter(func(d): return d.has("bay")).size()
	var before := Time.get_ticks_msec()
	var r := InteriorBuilder.build(b, t, plan)
	var ms := Time.get_ticks_msec() - before
	_count("ms inside", ms)
	before = Time.get_ticks_msec()
	var rooms := {}
	var groups := {}
	var many := 0
	var holds := 0
	var lifts_up := 0
	var lists := []
	var slowest := 0
	for e: Dictionary in r.get("homes", []):
		if not e.has("vv"):
			continue
		var one := Time.get_ticks_msec()
		var h := HomeFurnish.furnisher(e)
		var list := h.furnish(e)
		slowest = maxi(slowest, Time.get_ticks_msec() - one)
		rooms[e.use] = int(rooms.get(e.use, 0)) + 1
		lists.append([e, h, list])
		many += list.size()
		for p: Dictionary in list:
			holds += int(p.d.has("lb"))
			for g: String in p.d.g:
				groups[g] = int(groups.get(g, 0)) + 1
			if "vv_lift" in p.d.g and float(p.l.up) > VulvaleanFurnish.HEADROOM:
				lifts_up += 1
		h.s.reach.cut_off(h._solids)
		var spots := h.s.reach.spots()
		for q in list.size():
			if list[q].d.has("lb") and not h.can_search(q, spots):
				trouble.append("can't search %s in %s" % [list[q].d.id, e.use])
	ms = Time.get_ticks_msec() - before
	_count("ms furnishing", ms)
	_count(kind + ", shops")
	_count("bay doors", bays)
	_count("hoists", groups.get("vv_lift", 0))
	_count("toolboxes", groups.get("vv_toolbox", 0))
	_count("containers", holds)
	_count("pieces", many)
	_count("shops with %s hoists" % (str(groups.get("vv_lift", 0)) if groups.get("vv_lift", 0) < 4 else "4 or more"))
	if bays == 0:
		_count("no bay door: " + ("the front is too narrow" if (lay.bays as Array).is_empty() else "blocked or too steep"))
	if not rooms.has("vv_bay"):
		trouble.append("no bays")
	elif int(groups.get("vv_lift", 0)) == 0 and lay.deep > 6.4 and lay.long > 5.5:
		trouble.append("no hoist")
	if int(groups.get("vv_toolbox", 0)) == 0:
		trouble.append("no toolbox")
	if float(lay.lobby) > 0.0:
		if not rooms.has("vv_lobby"):
			trouble.append("no lobby")
		elif int(groups.get("vv_counter", 0)) + int(groups.get("smalldesk", 0)) == 0:
			trouble.append("no counter")
	if _draw_to != "":
		_draw(b, lists, doors, "%s/%04d.png" % [_draw_to, n])
	for w: String in trouble:
		_count("TROUBLE " + w.get_slice(" in ", 0))
	print("  %d %s bi=%d %s %s %s %.0f m2, front %.1f x %.1f, lobby %.1f, bays %d (doors %d), hoists %d (%d high), toolboxes %d, %s, %d pieces, %d containers, storey %.1f, %d ms (%d)%s%s" % [n, k, vv.bi, kind,
		["Vulvalean", "Family Steal"][vv.brand], ["repair", "body", "lube", "tires"][vv.type], absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))), lay.long, lay.deep, lay.lobby,
		lay.bays.size(), bays, groups.get("vv_lift", 0), lifts_up, groups.get("vv_toolbox", 0), rooms, many, holds, plan.facade.storey, ms, slowest,
		" steps " + " ".join(doors.map(func(d): return "%.1f" % (d.floor - d.ground))), "" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble)])
	return trouble


## Floor plan, 20 pixels per meter. White dots: the front of a piece. Doors for cars are orange.
func _draw(b: Dictionary, lists: Array, doors: Array, file: String) -> void:
	const PX := 20.0
	const ROOMS := {"vv_bay": Color(0.32, 0.33, 0.36), "vv_lobby": Color(0.30, 0.40, 0.52), "vv_office": Color(0.45, 0.38, 0.30), "vv_restroom": Color(0.30, 0.46, 0.40),
		"vv_store": Color(0.36, 0.32, 0.42), "vv_paint": Color(0.55, 0.55, 0.58)}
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


## On the ATV against every bay door of these shops: a closed one has to stop it, an open one to let it in.
func _drive(main: Node, only: Array) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var failed := 0
	player.set_flying(false)
	await get_tree().create_timer(2.0).timeout
	var atv: ATV = main.atv
	player.get_on(atv)
	for id: String in only:
		var shop: Array = Vulvalean.data()[int(id)]
		var w := Vector2(shop[0], shop[1])
		var k := Vector2i(floori(w.x / 1000.0), floori(w.y / 1000.0))
		var put := func(p: Vector2, y: float, d: Vector2) -> void:
			atv.linear_velocity = Vector3.ZERO
			atv.angular_velocity = Vector3.ZERO
			atv.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), world.to_scene(Vector2(k.x * 1000.0 + p.x, (k.y + 1) * 1000.0 - p.y), y))
			player.global_position = atv.global_position
		atv.freeze = true
		put.call(Vector2(w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y), 600.0, Vector2.UP)
		for _f in 5:
			await get_tree().physics_frame
		while world.pending_count() > 0 or not world._loaded.has(k):
			await get_tree().process_frame
			OS.delay_msec(3)
		var t: Dictionary = world._loaded[k].data
		var at := McFatface._local(t, w.x, w.y)
		var mine: Array = t.vv.filter(func(v): return v.at.distance_to(at) < 0.5)
		if mine.is_empty():
			continue
		var bi: int = mine[0].bi
		var key := Openings.key_of(k, bi)
		var doors := InteriorBuilder.all_doors(world._loaded[k].doors[bi])
		put.call(doors[0].c - doors[0]["in"] * 6.0, float(doors[0].floor) + 0.6, doors[0]["in"])
		world.update_interiors_now()
		while not world._interiors.get(key, {}).has("windows") or world.interiors_pending() > 0:
			await get_tree().process_frame
			OS.delay_msec(3)
		for n in doors.size():
			var d: Dictionary = doors[n]
			if not d.has("bay"):
				continue
			for open: bool in [false, true]:
				world.openings.set_door(key, n, open)
				var from: Vector2 = d.c - d["in"] * 5.0
				atv.freeze = true
				put.call(from, maxf(MapTileBuilder.height_at(t, from.x, from.y), float(d.ground)) + 0.7, d["in"])
				await get_tree().create_timer(1.8).timeout        # (the door is slow)
				atv.freeze = false
				await get_tree().create_timer(0.8).timeout
				var deep := -9.0
				var time := 0.0
				while time < 4.0 and deep < 1.6:
					player.auto_move = Vector2(0, -0.45)
					await get_tree().physics_frame
					time += 1.0 / Engine.physics_ticks_per_second
					var p := world.to_world(atv.global_position)
					deep = (Vector2(p.x - k.x * 1000.0, (k.y + 1) * 1000.0 - p.y) - (d.c as Vector2)).dot(d["in"])
				player.auto_move = Vector2.ZERO
				var ok := deep > 0.3 if open else deep < 0.2        # (behind it may be a hoist)
				failed += int(not ok)
				print("  %s door %d, %s: %.1f m past it after %.1f s, step %.2f, %s" % [id, n, "open" if open else "closed", deep, time, d.floor - d.ground, "ok" if ok else "FAILED"])
	print("VULVALEAN drive: %d failed" % failed)
	get_tree().quit(int(failed > 0))
