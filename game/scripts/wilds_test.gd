class_name WildsTest
extends CampgroundTest
## Automated check of what there is in the wild (Wilds). Needs the map there: packs in user://map4/packs.
##   godot --headless -- --radius=0 --far=0 --wilds=scan [--tiles=60]
##       plans tiles from all over the map that is there: how many cabins, finds and boulders, whether any stands on a road or in a
##       building, whether the cabins stand level, and what it takes
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --wilds=walk [--what=wild_stone]
##       goes to a cabin of each kind (or that one), opens its door, walks in, looks whether everything can be searched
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
	else:
		var wanted: Array = String(args.get("what", ",".join(Wilds.CABINS.keys()))).split(",")
		var places := _places(wanted)
		for name: String in wanted:
			if not places.has(name):
				_wrong("no %s on the map that is here" % name)
				continue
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


# ------------------------------------------------------------------ all over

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
