class_name WildsTest
extends CampgroundTest
## Automated check of what there is in the wild (Wilds). Needs the map there: packs in user://map4/packs.
##   godot --headless -- --radius=0 --far=0 --wilds=scan [--tiles=60]
##       plans tiles from all over the map that is there: how many cabins, finds and boulders, whether any stands on a road or in a
##       building, whether the cabins stand level, and what it takes
##   ... --wilds=time [--tiles=20]       how long whole tiles take to build
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --wilds=walk [--what=wild_stone]
##       goes to a cabin of each kind (or that one), opens its door, walks in, looks whether everything can be searched
##   ... --wilds=trails --at=LON,LAT [--count=40]      walks along the wooden trails there from one end to the other
##   ... --wilds=views --what=wild_stone,boulders --shot=DIR       pictures of it from outside and from inside

func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	RenderingServer.render_loop_enabled = false
	main.hud.visible = not args.has("path")
	player.set_flying(true)
	await _wait(0.2)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.wilds == "scan":
		_scan_wilds(int(args.get("tiles", 60)))
	elif args.wilds == "trails":
		await _stroll(int(args.get("count", 40)))
	elif args.wilds == "over":
		_over(String(args.get("tile", "")))
	elif args.wilds == "time":
		_time(int(args.get("tiles", 20)))
	else:
		var wanted: Array = String(args.get("what", ",".join(Wilds.CABINS.keys()))).split(",")
		var places := _places(wanted)
		for name: String in wanted:
			if not places.has(name):
				_wrong("no %s on the map that is here" % name)
				continue
			print("  %s at %s" % [name, places[name]])
			await _go_to(places[name])
			if args.wilds == "walk":
				await _walk_in(0)
			else:
				await _look_at(name, places[name], args.path)
	print("AUTOTEST wilds: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


## Tiles of land that are there, always in the same order, from all over.
func _tiles() -> Array:
	var out := []
	for r: Dictionary in world.catalog._regions.values():
		out.append_array((r.tiles as Dictionary).keys())
	out.sort_custom(func(a, b): return hash(a) < hash(b))
	return out


static func _planned(t: Dictionary) -> void:
	Campgrounds.plan(t, true)
	BridgeEnds.prepare(t)
	Wilds.plan(t, true)


## Where to find each: name -> EPSG:3078 meters.
func _places(wanted: Array) -> Dictionary:
	var out := {}
	for k: Vector2i in _tiles():
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		_planned(t)
		var at := func(p: Vector2) -> Vector2: return Vector2(k.x * 1000.0 + p.x, (k.y + 1) * 1000.0 - p.y)
		for it: Campgrounds.Item in t.get("camps", {}).get("items", []):
			if it.name in wanted and not out.has(it.name):
				out[it.name] = at.call(Vector2(it.at.origin.x, it.at.origin.z))
		if "boulders" in wanted and not out.has("boulders") and t.has("wilds"):
			for s: Array in t.wilds.stones:
				if s[1] > 1.6 and t.wilds.stones.filter(func(o): return (o[0].origin as Vector3).distance_to(s[0].origin) < 16.0).size() > 9:
					out["boulders"] = at.call(Vector2(s[0].origin.x, s[0].origin.z))
		if out.size() == wanted.size():
			break
	return out


func _go_to(at: Vector2) -> void:
	world.set_origin_near(at)
	world.load_now(at, 1)
	player.set_flying(true)
	player.global_position = world.to_scene(at, world.height_at(at) + 1.0)
	await _wait(0.4)
	var left := 4000
	while world.pending_count() > 0 and left > 0:
		left -= 1
		await get_tree().process_frame
		OS.delay_msec(3)


## Only what is around the place, and only cabins and outhouses.
func _items(names: Array) -> Array:
	return super(names).filter(func(e): return (e[0] as Campgrounds.Item).name.begins_with("wild_") and (e[1] as Node3D).to_global(e[0].at.origin).distance_to(player.global_position) < 40.0)


func _look_at(name: String, at: Vector2, path: String) -> void:
	main.cover.grow_now()
	world.trees.grow_now()
	var ground := world.to_scene(at, world.height_at(at))
	if name == "boulders":
		for q in 4:
			var way := Vector3(cos(q * PI * 0.5 + 0.5), 0, sin(q * PI * 0.5 + 0.5))
			await _view(ground - way * (7.0 if q % 2 else 13.0) + Vector3.UP * 2.4, ground + Vector3.UP * 0.5, "%s/boulders%d.png" % [path, q])
		return
	for e: Array in _items([name]):
		var it: Campgrounds.Item = e[0]
		var there := (e[1] as Node3D).global_transform * it.at
		var box := CampModels.of(name).box
		var far := box.size.length() * 0.8 + 2.5
		await _view(there * Vector3(box.get_center().x + far * 0.5, 1.9, box.end.z + far * 0.75), there * (box.get_center() * Vector3(1, 0.7, 1)), "%s/%s_a.png" % [path, name])
		main.cover.grow_now()
		await _view(there * Vector3(box.position.x - far * 0.6, 3.4, box.position.z - far * 0.6), there * (box.get_center() * Vector3(1, 0.7, 1)), "%s/%s_b.png" % [path, name])
		if CampModels.of(name).room != null:
			var d: Dictionary = CampModels.of(name).doors[0]
			var mid: Vector3 = (d.at as Transform3D) * Vector3(d.size.x * 0.5, 0, 0)
			var inside := Vector3(mid.x, mid.y + 1.65, mid.z - 0.55)
			await _view(there * inside, there * Vector3(box.get_center().x - 1.2, mid.y + 0.9, box.position.z + 1.0), "%s/%s_c.png" % [path, name])
			await _view(there * inside, there * Vector3(box.get_center().x + 2.4, mid.y + 0.7, box.position.z + 1.6), "%s/%s_d.png" % [path, name])
		return
	_wrong("%s isn't where it was planned" % name)


## Along the boards: does anything stop somebody, or let them fall through?
func _stroll(most: int) -> void:
	await _go_to(world.to_world(player.global_position))
	var done := 0
	var long := 0.0
	var stuck := 0
	var fell := 0
	for k: Vector2i in [world.tile_of(world.to_world(player.global_position))]:
		var t: Dictionary = world._loaded[k].data
		var occ := InteriorBuilder.building_grid(t.vec.get("buildings", []))
		for l: Dictionary in t.get("walks", {}).get("lines", []):
			var pts: PackedVector2Array = l.pts
			if not l.own or done >= most or pts[0].distance_to(pts[-1]) < 8.0:
				continue
			var at := func(q: int) -> Vector3: return (world._loaded[k].node as Node3D).to_global(Vector3(pts[q].x, l.z[q], pts[q].y))
			await _stand((at.call(0) as Vector3).move_toward(at.call(1), 0.6) + Vector3.UP * 0.15, at.call(1))
			done += 1
			for q in range(1, pts.size()):
				var goal: Vector3 = at.call(q)
				var by := 0.35 if q < pts.size() - 1 else 0.8        # (there may be a railing across the end)
				long += pts[q].distance_to(pts[q - 1])
				var left := pts[q].distance_to(pts[q - 1]) / 1.2 + 1.5
				while left > 0.0:
					var d := goal - player.global_position
					if Vector2(d.x, d.z).length() < by:
						break
					player.set_look(atan2(-d.x, -d.z), 0.0)
					player.auto_move = Vector2(0, -1.0)
					await get_tree().physics_frame
					left -= 1.0 / 60.0
				player.auto_move = Vector2.ZERO
				var off := player.global_position.y - goal.y
				if left <= 0.0:
					stuck += 1
					if InteriorBuilder._inside_other(occ, pts[q], -1) or InteriorBuilder._inside_other(occ, pts[q - 1], -1):
						stuck -= 1                   # the map leads this one through a building
					else:
						print("  %s stuck on the way to %s, %.1f m to go, boards %.2f, feet %.2f, ground %.2f, %s wide, %s" % [k, pts[q], Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length(),
							goal.y, player.global_position.y, world.height_at(world.to_world(goal)), l.half * 2.0, _ahead(goal)])
					await _stand(goal + Vector3.UP * 0.15, goal + Vector3.FORWARD)
				elif off < -0.45:
					fell += 1
					print("  %s %.2f m below the boards at %s, from %s, %.1f m above the ground there" % [k, -off, pts[q], pts[q - 1], goal.y - world.height_at(world.to_world(goal))])
					await _stand(goal + Vector3.UP * 0.15, goal + Vector3.FORWARD)
	_failed += stuck + fell
	print("AUTOTEST wilds: %d trails, %.0f m walked, stuck %d times, fell %d times" % [done, long, stuck, fell])


## Are there wooden trails lying partly over others, too low to walk under and too high to step up?
func _over(only: String) -> void:
	var sums := {"tiles": 0, "long": 0.0, "bad": 0}
	for k: Vector2i in _tiles():
		if only != "" and only != "%d_%d" % [k.x, k.y]:
			continue
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		_planned(t)
		if not t.has("walks"):
			continue
		sums.tiles += 1
		var lines: Array = t.walks.lines
		for a in lines.size():
			var la: Dictionary = lines[a]
			if only != "":
				print("  line %d%s%s %.1f wide: " % [a, " own" if la.own else "", " stairs" if la.stairs else "", la.half * 2.0], range(la.pts.size()).map(func(q): return "%.1f,%.1f %.2f" % [la.pts[q].x, la.pts[q].y, la.z[q]]))
			if not la.own:
				continue
			var told := false
			for q in la.pts.size():
				if q > 0:
					sums.long += la.pts[q].distance_to(la.pts[q - 1])
				for b in lines.size():
					var lb: Dictionary = lines[b]
					if a == b or not (lb.box as Rect2).grow(lb.half + 0.3).has_point(la.pts[q]):
						continue
					var on := BridgeEnds._nearest(lb.pts, la.pts[q])
					var dz: float = lerpf(lb.z[on.q], lb.z[on.q + 1], on.f) - la.z[q]
					if on.d < lb.half + 0.2 and dz > 0.25 and dz < 2.1:
						sums.bad += 1
						if not told or only != "":
							told = true
							print("  %s line %d at %s, %.2f high, %.1f wide%s: line %d, %.1f wide%s, is %.2f m higher, %.1f m aside" % [k, a, la.pts[q], la.z[q], la.half * 2.0, ", stairs" if la.stairs else "", b, lb.half * 2.0, ", stairs" if lb.stairs else "", dz, on.d])
	_failed += int(sums.bad)
	print("AUTOTEST wilds: %d tiles with wooden trails, %.0f m, %d points under another trail" % [sums.tiles, sums.long, sums.bad])


# ------------------------------------------------------------------ all over

func _time(most: int) -> void:
	var ms := []
	for k: Vector2i in _tiles():
		if ms.size() >= most:
			break
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		var from := Time.get_ticks_usec()
		MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		ms.append((Time.get_ticks_usec() - from) / 1000.0)
	var sum := 0.0
	for x: float in ms:
		sum += x
	ms.sort()
	print("AUTOTEST wilds: %d tiles, %.0f ms each, middle %.0f, slowest %.0f" % [ms.size(), sum / ms.size(), ms[ms.size() / 2], ms[-1]])


func _scan_wilds(most: int) -> void:
	var tally := {}
	var sums := {"tiles": 0, "woods": 0, "stones": 0, "most": 0, "bad": 0, "plan": 0.0, "build": 0.0, "worst": 0.0}
	for k: Vector2i in _tiles():
		if sums.tiles >= most:
			break
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		Campgrounds.plan(t, true)
		BridgeEnds.prepare(t)
		var before: int = t.get("camps", {}).get("items", []).size()
		var from := Time.get_ticks_usec()
		Wilds.plan(t, true)
		var mid := Time.get_ticks_usec()
		Wilds.build(t)
		var end := Time.get_ticks_usec()
		sums.tiles += 1
		sums.woods += int((t.lc as PackedByteArray).count(GroundPaint.TREE) > (t.lc as PackedByteArray).size() * 0.4)
		sums.plan += (mid - from) / 1000.0
		sums.build += (end - mid) / 1000.0
		sums.worst = maxf(sums.worst, (end - from) / 1000.0)
		sums.stones += t.wilds.stones.size()
		sums.most = maxi(sums.most, t.wilds.stones.size())
		var lines := _lines(t)
		var occ := InteriorBuilder.building_grid(t.vec.get("buildings", []))
		for it: Campgrounds.Item in t.get("camps", {}).get("items", []).slice(before):
			tally[it.name] = tally.get(it.name, 0) + 1
			var p := Vector2(it.at.origin.x, it.at.origin.z)
			var foot := Campgrounds._corners(p, Vector2(it.at.basis.z.x, it.at.basis.z.z).normalized(), CampModels.of(it.name).box)
			for c in foot:
				if _road(lines, c) < 0.3 or InteriorBuilder._inside_other(occ, c, -1) or Campgrounds._wet(t, c):
					sums.bad += 1
					print("  %s %s stands in something" % [k, it.name])
				if it.name in Wilds.CABINS:
					var h := MapTileBuilder.height_at(t, c.x, c.y) - it.at.origin.y
					if h > 0.12 or h < -0.9:
						sums.bad += 1
						print("  %s %s: ground %.2f m off at a corner" % [k, it.name, h])
		for s: Array in t.wilds.stones:
			var p := Vector2(s[0].origin.x, s[0].origin.z)
			if _road(lines, p) < float(s[1]) * 0.9 or InteriorBuilder._inside_other(occ, p, -1):
				sums.bad += 1
				print("  %s boulder %.1f m on a road or in a building at %s" % [k, s[1], p])
	_failed += int(sums.bad)
	print("AUTOTEST wilds: %d tiles (%d wooded), %d boulders (most %d), %s, %d in the way, plan %.1f ms, build %.1f ms a tile, worst %.1f" % [sums.tiles, sums.woods, sums.stones, sums.most, tally, sums.bad, sums.plan / maxi(1, sums.tiles), sums.build / maxi(1, sums.tiles), sums.worst])
