class_name CaveTest
extends WildsTest
## Automated check of the caves (Caves). Needs the map there: packs in user://map4/packs.
##   godot --headless -- --radius=0 --far=0 --cave=scan [--tiles=2000]
##       how many tiles have one, of which kind, whether they fit into the ground, and what they take to build
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --cave=walk [--what=den,cave,mine] [--count=1] [--id=cave_I_J]
##       walks into one of each kind, to every room and back out, searches what is there, scares the bats
##   ... --cave=list       where they are
##   godot -- --radius=0 --far=0 --cave=views --what=cave --shot=DIR [--count=1]       pictures of it from outside and of every room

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
	if args.cave == "scan":
		_scan_caves(int(args.get("tiles", 3000)))
	elif args.cave == "list":
		for e: Array in _caves(["den", "cave", "mine"], 1000, ""):
			print("  %s %s %s, %d rooms, %.1f m deep, %s" % [e[1].id, e[1].kind, e[0], e[1].spots.filter(func(s): return s.r > 0.0).size(), float(e[1].z) - (e[1].bb as AABB).position.y, e[2]])
	else:
		for e: Array in _caves(String(args.get("what", "den,cave,mine")).split(","), int(args.get("count", 1)), args.get("id", "")):
			print("  %s %s at %s, %s" % [e[1].kind, e[1].id, e[0], e[2]])
			await _go_to(e[0])
			await _settle()
			if args.cave == "walk":
				await _explore(e[1])
			else:
				await _pictures(e[1], args.path, String(args.get("only", "")))
	print("AUTOTEST cave: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _settle() -> void:
	for _n in 3000:
		await get_tree().process_frame
		if world.pending_count() == 0 and world.interiors_pending() == 0 and _n > 20:
			break
		OS.delay_msec(2)


## [[EPSG:3078 meters, cave, "lon,lat"], ...]
func _caves(kinds: Array, count: int, id: String) -> Array:
	var out := []
	var had := {}
	for k: Vector2i in _tiles():
		var name := "cave_%d_%d" % [k.x, k.y]
		if (id != "" and name != id) or not Caves.maybe(name):
			continue
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			continue
		_planned(t)
		if t.has("cave") and (id != "" or (t.cave.kind in kinds and had.get(t.cave.kind, 0) < count)):
			had[t.cave.kind] = had.get(t.cave.kind, 0) + 1
			var w := Vector2(k.x * 1000.0 + t.cave.p.x, (k.y + 1) * 1000.0 - t.cave.p.y)
			var ll: Vector2 = main._world_to_lonlat(w)
			out.append([w, t.cave, "%.5f,%.5f" % [ll.x, ll.y]])
			if out.size() >= count * kinds.size():
				break
	return out


func _scan_caves(most: int) -> void:
	var tiles := _tiles().slice(0, most)
	var lock := Mutex.new()
	var sums := {"tiles": 0, "woods": 0, "luck": 0, "plan": 0.0, "worst": 0.0, "inside": 0.0, "slow": 0.0, "outside": 0.0, "tris": 0, "kinds": {}, "rooms": [], "deep": 0.0, "models": {}, "bad": []}
	for name: String in _models():
		CampModels.of(name)
	var job := WorkerThreadPool.add_group_task(func(n: int) -> void:
		var k: Vector2i = tiles[n]
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty() or t.get("open_water", false):
			return
		var woods := (t.lc as PackedByteArray).count(GroundPaint.TREE) / float((t.lc as PackedByteArray).size())
		var luck := Caves.maybe("cave_%d_%d" % [k.x, k.y])
		var from := Time.get_ticks_usec()
		var made := {}
		var over := {}
		var took := 0.0
		if luck and woods > 0.22:
			_planned(t)
			took = (Time.get_ticks_usec() - from) / 1000.0
		var t1 := Time.get_ticks_usec()
		var t2 := t1
		if t.has("cave"):
			over = CaveKit.outside(t, t.cave)
			t2 = Time.get_ticks_usec()
			made = CaveKit.inside(t, t.cave)
		var t3 := Time.get_ticks_usec()
		var bad := _faults(t) if t.has("cave") else []
		lock.lock()
		sums.tiles += 1
		sums.woods += int(woods > 0.4)
		sums.luck += int(luck and woods > 0.4)
		if t.has("cave"):
			var c: Dictionary = t.cave
			sums.kinds[c.kind] = sums.kinds.get(c.kind, 0) + 1
			sums.rooms.append(c.spots.filter(func(s): return s.r > 0.0).size())
			sums.deep = maxf(sums.deep, float(c.z) - (c.bb as AABB).position.y)
			sums.plan += took
			sums.worst = maxf(sums.worst, took)
			sums.outside += (t2 - t1) / 1000.0
			sums.inside += (t3 - t2) / 1000.0
			sums.slow = maxf(sums.slow, (t3 - t2) / 1000.0)
			sums.tris += int(made.tris)
			for e: Array in c.items:
				sums.models[e[0]] = sums.models.get(e[0], 0) + 1
			for b: String in bad:
				sums.bad.append("%s (%s): %s" % [c.id, c.kind, b])
		lock.unlock(), tiles.size())
	while not WorkerThreadPool.is_group_task_completed(job):
		RenderingServer.force_sync()
		OS.delay_msec(4)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var n: int = maxi(sums.rooms.size(), 1)
	for b: String in (sums.bad as Array).slice(0, 25):
		print("  ", b)
	_failed += sums.bad.size()
	print("  things: ", sums.models)
	print("AUTOTEST cave: %d tiles, %d wooded, of these %d drawn, caves %s, rooms %s, deepest %.1f m, plan %.0f ms (worst %.0f), outside %.0f ms, inside %.0f ms (worst %.0f), %d triangles each, %d faults" % [sums.tiles, sums.woods, sums.luck,
		sums.kinds, sums.rooms, sums.deep, sums.plan / n, sums.worst, sums.outside / n, sums.inside / n, sums.slow, sums.tris / n, sums.bad.size()])


static func _models() -> Array:
	return (CampCaves as Script).get_script_method_list().map(func(m): return String(m.name)).filter(func(m: String) -> bool: return m.begins_with("_c_cave_")).map(func(m: String) -> String: return m.substr(3))


## What is wrong with the cave of a tile.
static func _faults(t: Dictionary) -> Array:
	var c: Dictionary = t.cave
	var out := []
	for a: Caves.Part in c.parts:
		for q in 9:
			var f := q / 8.0
			var p := a.a.lerp(a.b, f)
			var y := Caves.floor_under(c, p, lerpf(a.za, a.zb, f) + 0.5)
			if a.room and q > 0:
				continue
			if Vector2(p - c.p).dot(c.dir) < Caves.CUT + 0.3:
				continue
			if y == -INF:
				out.append("no floor at %s" % p)
				continue
			for up: float in [0.5, 1.0, 1.85]:
				if Caves.hollow(c, Vector3(p.x, y + up, p.y)) > -0.12:
					out.append("no room %.1f m over the floor at %s" % [up, p])
					break
			var ground := MapTileBuilder.height_at(t, p.x, p.y)
			var top := Caves.roof_at(c, p)
			if (p - c.p).dot(c.dir) > 14.0 and top > ground - 0.8:
				out.append("only %.1f m of rock at %s" % [ground - top, p])
	for e: Array in c.items:
		if e[1].y > MapTileBuilder.height_at(t, e[1].x, e[1].z) and e[0] != "cave_portal" and (Vector2(e[1].x, e[1].z) - c.p).dot(c.dir) > 5.0:
			out.append("%s is in the open" % e[0])
	return out.slice(0, 3)


# ------------------------------------------------------------------ on foot

func _to(c: Dictionary, p: Vector3) -> Vector3:
	return (world._loaded[_tile(c)].node as Node3D).to_global(p)


static func _tile(c: Dictionary) -> Vector2i:
	var a := String(c.id).split("_")
	return Vector2i(int(a[1]), int(a[2]))


func _explore(c: Dictionary) -> void:
	if not world.under.caves.is_built(c.id):
		_wrong("%s wasn't built" % c.id)
		return
	var mouth: Vector2 = c.p - c.dir * 5.0
	var t: Dictionary = world._loaded[_tile(c)].data
	var start := _to(c, Vector3(mouth.x, MapTileBuilder.height_at(t, mouth.x, mouth.y) + 0.3, mouth.y))
	await _stand(start, _to(c, Vector3(c.p.x, float(c.z) + 1.0, c.p.y)))
	print("    light outside %.2f" % world.daylight_at(player.eyes()))
	# To every room in turn, always along the ways, and back to the open at the end.
	var at := 0
	var been := 0
	for q in range(1, c.spots.size()):
		if c.spots[q].r == 0.0:
			continue
		if not await _along(c, at, q):
			return
		at = q
		been += 1
		var s: Caves.Spot = c.spots[q]
		print("    %s (%.1f m, %.1f high): %.1f m from the mouth, light %.2f, %.1f m under the ground, on %s" % [s.use if s.use != "" else "chamber", s.r, s.high, world.under.caves.from_mouth, world.daylight_at(player.eyes()),
			world.height_at(world.to_world(player.global_position)) - player.global_position.y, player.footing.under_feet()])
		if not world.under.inside or world.under.caves.inside.is_empty():
			_wrong("standing in %s, but the game doesn't think so" % s.use)
		if q == int(c.bats):
			await _wait(0.5)
			var bats: CaveBats = world.under.caves._made[c.id].bats
			if not bats.away:
				_wrong("the bats don't mind")
	await _search(c)
	if at > 0:
		var last: Caves.Spot = c.spots[at]
		await _stand(_to(c, Vector3(last.p.x, last.z + 0.4, last.p.y)), _to(c, Vector3(c.p.x, c.z, c.p.y)))
	if await _along(c, at, 0):
		if not await _walk(start, 6.0):
			_wrong("can't get out, %s" % _ahead(start))
		await _wait(0.4)
		if world.under.inside:
			_wrong("outside, but the game thinks it is in there")
		print("    %d rooms and out again" % been)


## From one spot to another over the one both ways share.
func _along(c: Dictionary, from: int, to: int) -> bool:
	var up := []
	var q := from
	while q >= 0:
		up.append(q)
		q = c.spots[q].from
	var down := []
	q = to
	while not q in up:
		down.push_front(q)
		q = c.spots[q].from
	var way: Array = up.slice(1, up.find(q) + 1) + down
	for n: int in way:
		var s: Caves.Spot = c.spots[n]
		var goal := _to(c, Vector3(s.p.x, s.z, s.p.y))
		var near := 0.5 if s.r == 0.0 else 1.6
		var left := 30.0
		while left > 0.0:
			var d := goal - player.global_position
			if Vector2(d.x, d.z).length() < near:
				break
			player.set_look(atan2(-d.x, -d.z), 0.0)
			player.auto_move = Vector2(0, -1.0)
			await get_tree().physics_frame
			left -= 1.0 / 60.0
		player.auto_move = Vector2.ZERO
		if left <= 0.0 or absf(player.global_position.y - goal.y) > 0.9:
			var here := world.to_tile(_tile(c), player.global_position)
			for e: Array in c.items:
				if Vector2(e[1].x - here.x, e[1].z - here.z).length() < 2.2:
					print("      beside %s at %s" % [e[0], e[1]])
			for f in 7:
				print("      spot %d at %s %.2f" % [f, c.spots[mini(f, c.spots.size() - 1)].p, c.spots[mini(f, c.spots.size() - 1)].z])
			for f in 6:
				var o := Vector2(here.x, here.z).move_toward(s.p, f * 0.25)
				print("      %.2f m on: floor %.2f, hollow to %.2f" % [f * 0.25, Caves.floor_under(c, o, here.y + 1.5), Caves.hollow(c, Vector3(o.x, here.y + 0.4, o.y))])
			_wrong("%s: stuck between spots %d and %d at %s, %.1f m to go, %.2f m too high, %s" % [c.id, from, n, world.to_tile(_tile(c), player.global_position), Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length(), player.global_position.y - goal.y, _ahead(goal)])
			return false
	return true


func _search(c: Dictionary) -> void:
	var node: Node3D = world.under.caves._made[c.id].node
	var tried := 0
	var found := {}
	for cell: Array in world.under.caves._made[c.id].cells.values():
		for e: Dictionary in cell:
			var it: Campgrounds.Item = e.item
			var there := node.global_transform * it.at
			for con: Dictionary in CampModels.of(it.name).containers:
				tried += 1
				if not await _can_search(it, there, con, _spots(c, node.to_local(there * ((con.at as Transform3D) * (con.box as AABB).get_center())))):
					_wrong("%s: %s can't be searched" % [it.name, con.name])
				else:
					var key := "camp/%d_%d/%s/%d" % [_tile(c).x, _tile(c).y, it.id, int(con.id)]
					for o: Array in world.containers_near(there.origin, 3.0):
						if o[0].get("key", "") == key:
							found["%s in %s" % [con.name, it.name]] = _loot(o[0])
	print("    %d places to search: %s" % [tried, found])


## Where somebody can stand around a place in the cave.
func _spots(c: Dictionary, p: Vector3) -> Array:
	var out := []
	for q in 24:
		for r: float in [0.8, 1.2, 1.6, 2.0]:
			var o := Vector2(p.x, p.z) + Vector2.from_angle(TAU * q / 24.0) * r
			var y := Caves.floor_under(c, o, p.y + 0.4)
			if y > -INF and player.fits(_to(c, Vector3(o.x, y + 0.15, o.y))):
				out.append(_to(c, Vector3(o.x, y + 0.1, o.y)))
	return out


func _loot(o: Dictionary) -> Array:
	return (main.get_node("Stash") as Stash).of(o).map(func(e): return e.get("n", e.get("id", "?")))


# ------------------------------------------------------------------ pictures

func _pictures(c: Dictionary, path: String, only: String) -> void:
	main.cover.grow_now()
	world.trees.grow_now()
	var t: Dictionary = world._loaded[_tile(c)].data
	var side: Vector2 = (c.dir as Vector2).orthogonal()
	var eye := func(along: float, across: float, up: float) -> Vector3:
		var p: Vector2 = c.p + c.dir * along + side * across
		return _to(c, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y) + up, p.y))
	var mouth := _to(c, Vector3(c.p.x, float(c.z) + 1.3, c.p.y))
	if only == "" or only.contains("out"):
		await _view(eye.call(-16.0, 5.0, 1.7), mouth, "%s/%s_out1.png" % [path, c.kind])
		await _view(eye.call(-6.5, -2.0, 1.7), mouth, "%s/%s_out2.png" % [path, c.kind])
		await _view(eye.call(10.0, 12.0, 5.0), mouth, "%s/%s_out3.png" % [path, c.kind])
	if only == "" or only.contains("way"):
		await _view(_to(c, Vector3(c.p.x, float(c.z) + 1.65, c.p.y)), _spot_at(c, 2, 1.2), "%s/%s_way.png" % [path, c.kind])
		await _view(_spot_at(c, 2, 1.65), mouth, "%s/%s_back.png" % [path, c.kind])
	if only == "" or only.contains("room"):
		for q in c.spots.size():
			var s: Caves.Spot = c.spots[q]
			if s.r == 0.0 or (only.contains("room:") and not only.contains("room:" + s.use)):
				continue
			var from: Caves.Spot = c.spots[s.from]
			var into := s.p + (from.p - s.p).normalized() * s.r * 0.75
			main.player.lamp.visible = true
			await _view(_to(c, Vector3(into.x, s.z + 1.65, into.y)), _to(c, Vector3(s.p.x, s.z + 0.9, s.p.y)), "%s/%s_room%d_%s.png" % [path, c.kind, q, s.use])


func _spot_at(c: Dictionary, q: int, up: float) -> Vector3:
	var s: Caves.Spot = c.spots[mini(q, c.spots.size() - 1)]
	return _to(c, Vector3(s.p.x, s.z + up, s.p.y))
