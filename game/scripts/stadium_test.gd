class_name StadiumTest
extends Node
## Tests of the stadiums, arenas and ballparks (see Stadium) whose map data is on this machine. [--only=key,key] picks some.
## `--headless -- --radius=0 --far=0 --stadium=scan [--part=0/4] [--furnish=1] [--heavy=1]` builds them without showing them
## and reports what is missing or slow.
## `--headless --fixed-fps 60 -- --radius=0 --far=0 --stadium=walk [--part=0/4] [--count=6]` walks in at the doors, up the
## aisles, into rooms, up and down stairs and into press boxes.
## `--stadium=views --shot=out.png [--look=air,gate,seats,field,hall,press,under,locker,...]` (with a display) takes pictures;
## any kind of room can be looked at, --skip=N: other spots.

const TILE := Stadium.TILE


func run(main: Node, args: Dictionary) -> void:
	var list := Stadium.all().filter(func(v): return not args.has("only") or v.key in String(args.only).split(","))
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	list = range(list.size()).filter(func(n): return n % int(part[1]) == int(part[0])).map(func(n): return list[n])
	match args.stadium:
		"walk":
			await _walk(main, args, list)
		"views":
			await _views(main, args, list)
		_:
			_scan(main, args, list)
	get_tree().quit()


# ------------------------------------------------------------------ without a picture

var heavy := {}                  ## design -> [how many, triangles, triangles of the details]


func _scan(main: Node, args: Dictionary, list: Array) -> void:
	var shared: Dictionary = WorldAssets.new().shared
	var bad := 0
	for v: Dictionary in list:
		bad += int(not _check(main.streamer.catalog, v, shared, args).is_empty())
	var most := heavy.keys()
	most.sort_custom(func(a, b): return heavy[a][1] + heavy[a][2] > heavy[b][1] + heavy[b][2])
	for id: String in most.slice(0, 40):
		print("  %-16s %5d times, %6d triangles and %6d of details each" % [id, heavy[id][0], heavy[id][1] / heavy[id][0], heavy[id][2] / heavy[id][0]])
	print("STADIUMS done=%d bad=%d" % [list.size(), bad])


static func _tris(what: Variant) -> int:
	if what is Mesh:
		var n := 0
		for s in what.get_surface_count():
			n += maxi(what.surface_get_array_index_len(s), 0) / 3
		return n
	if what is Array:
		return what.reduce(func(sum, e): return sum + _tris(e), 0)
	if what is Dictionary:
		return what.values().reduce(func(sum, e): return sum + _tris(e), 0)
	return 0


## What else of the map stands where a place is.
func _in_the_way(v: Dictionary, k: Vector2i, t: Dictionary) -> Array:
	var out := []
	var o := Stadium.shift(v, k)
	var rings := (v.stands as Array).map(func(s): return Stadium.outline(s, o))
	if v.has("hall"):
		rings = [Stadium.local(v, k, v.hall.ring)]
	for bi: int in t.vec.buildings.size():
		var b: Dictionary = t.vec.buildings[bi]
		if b.has("stadium") or b.has("sky"):
			continue
		var over := 0.0
		for ring: PackedVector2Array in rings:
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ring, InteriorBuilder._ring(b)):
				over += absf(InteriorBuilder._signed_area(part))
		if over > 7.0:
			out.append("building %d (%s, %.0f to %.0f m) stands in it with %.0f m2" % [bi, b.get("c", ""), b.b, b.t, over])
	return out


func _check(catalog: MapCatalog, v: Dictionary, shared: Dictionary, args: Dictionary) -> Array:
	var k := Stadium.tile_of(v)
	var t: Dictionary = WorldStreamer._source(catalog, k)
	if t.is_empty():
		print("  %s: no map" % v.key)
		return ["no map"]
	var trouble := []
	var before := Time.get_ticks_msec()
	var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
	var tile_ms := Time.get_ticks_msec() - before
	if _tris(tile.stadium) == 0:
		trouble.append("nothing outside")
	trouble.append_array(_in_the_way(v, k, t))
	var parts := 0
	var rooms := 0
	var inside := 0
	var slow := 0
	var pieces := 0
	var containers := 0
	var fill := 0
	var most := 0
	var empty := {}
	for bi in t.vec.buildings.size():
		var b: Dictionary = t.vec.buildings[bi]
		if not b.has("stadium") or b.stadium.key != v.key:
			continue
		if tile.doors[bi].is_empty():
			trouble.append("no way in")
			continue
		parts += 1
		for d: Dictionary in InteriorBuilder.all_doors(tile.doors[bi]):
			if absf(float(d.floor) - float(d.ground)) > 0.6:
				trouble.append("door %.2f m over the ground" % (float(d.floor) - float(d.ground)))
		before = Time.get_ticks_msec()
		var r := InteriorBuilder.build(b, t, tile.doors[bi])
		slow = maxi(slow, Time.get_ticks_msec() - before)
		if r.is_empty():
			trouble.append("nothing inside of %s" % ("a stand" if b.has("stand") else "a box" if b.has("box") else "the hall"))
			continue
		inside += _tris(r.mesh) + _tris(r.stadium) + _tris(r.over)
		for e: Dictionary in r.homes:
			rooms += int(not e.use in ["st_front", "st_entry", "st_press"])
			if not args.has("furnish"):
				continue
			before = Time.get_ticks_msec()
			var made := HomeFurnish.build([e])
			fill = maxi(fill, Time.get_ticks_msec() - before)
			var inner: Dictionary = made.get("below", made)
			containers += inner.get("containers", []).size()
			var put: Array = HomeFurnish.furnisher(e).furnish(e)
			pieces += put.size()
			most = maxi(most, _tris(inner.get("main")) + _tris(inner.get("mesh")))
			if args.has("heavy"):
				for p: Dictionary in put:
					var maker := StadiumMaker.new()
					maker.make(p.d, p.s, p.l, Transform3D.IDENTITY, int(p.seed))
					var h: Array = heavy.get_or_add(p.d.id, [0, 0, 0])
					h[0] += 1
					h[1] += maker.main.idx.size() / 3
					h[2] += maker.fine.idx.size() / 3
			if put.size() < (3 if not e.use in ["st_front", "st_entry"] else 1):
				var h: Array = empty.get_or_add(e.use, [0, 0])
				h[int(put.is_empty())] += 1
	# (Some stands have no way along their rooms: only those beside a gate have a door.)
	var want: int = v.rooms.size() if not v.stands.any(func(s): return not s.get("gates", []).is_empty() and float(s.get("walk", 0.0)) <= 0.0) else 1
	if rooms < want:
		trouble.append("%d of %d rooms" % [rooms, want])
	if v.has("hall") and parts == 0:
		trouble.append("no building")
	if parts < v.boxes.size() + int(v.has("hall")):
		trouble.append("only %d parts" % parts)
	for use: String in empty:
		if not use in ["st_front", "st_press"]:
			trouble.append("little in %d and nothing in %d %s" % [empty[use][0], empty[use][1], use])
	print("  %s: tile %d ms, outside %d triangles, %d parts, slowest %d ms, inside %d triangles, %d rooms%s%s" % [v.key, tile_ms, _tris(tile.stadium), parts, slow, inside, rooms,
		", %d pieces, %d containers, slowest %d ms, most %d triangles" % [pieces, containers, fill, most] if args.has("furnish") else "", "" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble)])
	return trouble


# ------------------------------------------------------------------ in the world

static func _at(v: Dictionary, p: Vector2) -> Vector2:
	return Vector2(float(v.at[0]) + p.x, float(v.at[1]) + p.y)


static func _p(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## Bring a place and its tiles up around the player: the numbers of its buildings.
func _go(main: Node, v: Dictionary) -> Array:
	var world: WorldStreamer = main.streamer
	var k := Stadium.tile_of(v)
	main.player.set_flying(true)
	main.player.velocity = Vector3.ZERO
	main.player.global_position = world.to_scene(_at(v, Vector2.ZERO), Stadium.low(v) + 120.0)
	for _f in 5:
		await get_tree().process_frame             # (the world's origin moves along)
	var there := {k: true}
	for p: Vector2 in [Vector2(-90, -90), Vector2(90, -90), Vector2(-90, 90), Vector2(90, 90)]:
		there[Vector2i((_at(v, p) / TILE).floor())] = true
	for tile: Vector2i in there:
		world.load_now(Vector2(tile) * TILE + Vector2.ONE * 500.0, 0)
	var out := []
	if world._loaded.has(k):
		for bi in world._loaded[k].data.vec.buildings.size():
			var b: Dictionary = world._loaded[k].data.vec.buildings[bi]
			if b.has("stadium") and b.stadium.key == v.key:
				out.append(bi)
	return out


## Wait for the insides, and for what stands round the player. (Those of where the game begins may never come.)
func _settle(world: WorldStreamer, frames := 20) -> bool:
	var since := Time.get_ticks_msec()
	var calm := 0
	world.update_interiors_now()
	while Time.get_ticks_msec() - since < 25000:
		await get_tree().process_frame
		var here := world.tile_of(world.to_world(world.target.global_position))
		var busy := world.interiors_pending() > 0 or not world.furniture._tasks.is_empty()
		for key: String in world._interiors:
			var it: Dictionary = world._interiors[key]
			if absi(it.k.x - here.x) < 2 and absi(it.k.y - here.y) < 2:
				busy = busy or it.get("node") == null or it.get("mart", {}).values().has("asked")
		calm = 0 if busy else calm + 1
		if calm > frames:
			return true
		OS.delay_msec(1)
	return false


## Places to try: {"what", "from", "way", "z", "sec", "far": how far to get, "up": how much higher it ends}.
func _paths(v: Dictionary, count: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var mid := func(s: Dictionary, i: int, t: float) -> Vector2: return Vector2(lerpf(s.p[i][0], s.p[i][2], t), lerpf(s.p[i][1], s.p[i][3], t))
	if v.has("hall"):
		var ring := PackedVector2Array((v.hall.ring as Array).map(func(p): return _p(p)))
		var area := InteriorBuilder._signed_area(ring)
		for d: Array in v.hall.doors:
			var a := ring[int(d[0])]
			var e := (ring[(int(d[0]) + 1) % ring.size()] - a).normalized()
			var into := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
			var c := a + e * (float(d[1]) + InteriorBuilder.DOOR_W * 0.5 + 0.22)
			out.append({"what": "door", "from": c - into * 2.2, "way": into, "z": v.hall.street, "sec": 1.8, "far": 3.0, "up": 0.0})
	# Up the aisles.
	for n in v.stands.size():
		var s: Dictionary = v.stands[n]
		var stations := range(1, s.p.size() - 1) if not s.closed else range(s.p.size())
		stations = stations.filter(func(i): return not s.gaps.any(func(g): return int(g[0]) == i))
		for _q in mini(2, stations.size()):
			var i: int = stations.pop_at(rng.randi() % stations.size())
			var a: Vector2 = mid.call(s, i, 0.0)
			var b: Vector2 = mid.call(s, i, 1.0)
			var l := a.distance_to(b)
			var go := minf(l - 2.4, 14.0)
			# (Some press boxes stand over the last rows.)
			for box: Dictionary in v.boxes:
				var ring := PackedVector2Array((box.p as Array).map(func(p): return _p(p)))
				while go > 0.0 and Geometry2D.is_point_in_polygon(a.lerp(b, (go + 2.9) / l), Geometry2D.offset_polygon(ring, 0.6)[0]):
					go -= 0.3
			if go < 1.0:
				continue
			var t0 := 1.3 / l
			var z0 := StadiumBuilder.seat_z(s, i, t0)
			out.append({"what": "aisle of stand %d at %d" % [n, i], "from": a.lerp(b, t0), "way": (b - a) / l, "z": z0 + 0.25, "base": z0, "sec": go / 3.0 + 1.5, "far": go, "up": StadiumBuilder.seat_z(s, i, t0 + go / l) - z0, "loose": 0.7, "stop": go})
		for g: Array in s.get("gates", []):
			var i := int(g[0])
			var a: Vector2 = mid.call(s, i, 1.0)
			var into: Vector2 = (mid.call(s, i, 0.0) - a).normalized()
			out.append({"what": "gate of stand %d" % n, "from": a - into * 1.8, "way": into, "z": s.floor, "sec": 1.3, "far": 2.3, "up": 0.0, "loose": 0.6})
		# In through the ways between the seats.
		var gaps: Array = (s.gaps as Array).duplicate()
		for _q in mini(2, gaps.size()):
			var g: Array = gaps.pop_at(rng.randi() % gaps.size())
			var a: Vector2 = mid.call(s, int(g[0]), 1.0)
			var into: Vector2 = (mid.call(s, int(g[0]), 0.0) - a).normalized()
			if s.has("floor") and absf(float(g[3]) - float(s.floor)) < 0.3:
				out.append({"what": "way %d into stand %d" % [int(g[0]), n], "from": a + into * 0.8, "way": into, "z": g[3], "sec": 2.4, "far": 4.0, "up": 0.0, "loose": 1.5})
	# Rooms.
	var rooms: Array = (v.rooms as Array).duplicate()
	for _q in mini(count, rooms.size()):
		var r: Dictionary = rooms.pop_at(rng.randi() % rooms.size())
		var c := (_p(r.p[0]) + _p(r.p[1])) * 0.5
		var into := (_p(r.p[1]) - _p(r.p[0])).orthogonal().normalized()
		into = into if into.dot(_p(r.p[2]) - c) > 0.0 else -into
		if r.k in ["concession", "tickets"]:
			continue                                 # (a counter is in the way, as it should be)
		var turned := false                          # (some have their door at the side, see StadiumBuilder._under_stand)
		for s: Dictionary in v.stands:
			turned = turned or s.has("gates") and not (s.gates as Array).is_empty() and float(s.get("walk", 0.0)) <= 0.0
		if not turned:
			out.append({"what": "room " + r.k, "from": c - into * 1.0, "way": into, "z": r.z, "sec": 1.2, "far": 1.9, "up": 0.0})
	# Stairs.
	for f: Dictionary in v.flights:
		var a := _p(f.a)
		var b := _p(f.b)
		var d := (b - a).normalized()
		var l := a.distance_to(b)
		var side := Vector2.ZERO
		out.append({"what": "stairs up", "from": a - d * 0.7 + side, "way": d, "z": f.z0, "sec": l / 2.2 + 2.0, "far": l + 1.0, "up": float(f.z1) - float(f.z0), "loose": 0.7, "stop": l + 1.3})
		out.append({"what": "stairs down", "from": b + d * 0.8 + side, "way": -d, "z": f.z1, "sec": l / 2.2 + 2.0, "far": l + 1.0, "up": float(f.z0) - float(f.z1), "loose": 0.7, "stop": l + 1.3})
	# Press boxes.
	for n in v.boxes.size():
		var door := StadiumBuilder.box_door(v, n)
		if door.is_empty():
			continue
		var p: Array = v.boxes[n].p
		var e := (_p(p[1]) - _p(p[0])).normalized()
		var into := (_p(p[3]) - _p(p[0])).normalized()
		var c := _p(p[0]) + e * float(door.at)
		out.append({"what": "press box %d" % n, "from": c - into * (float(door.far) + 0.4 if float(door.far) > 1.5 else 1.6), "way": into, "z": v.boxes[n].z, "sec": 1.6 + float(door.far) / 3.0, "far": maxf(float(door.far) + 0.4, 1.6) + 1.2, "up": 0.0, "loose": 1.3})
	# They play on something.
	for f: Dictionary in v.fields:
		out.append({"what": "field", "from": _p(f.c) + _p(f.d) * 4.0, "way": _p(f.d), "z": f.z, "sec": 1.6, "far": 2.5, "up": 0.0})
	return out


func _walk(main: Node, args: Dictionary, list: Array) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	for _f in 10:
		await get_tree().process_frame
	var all_ok := 0
	var all_tried := 0
	for v: Dictionary in list:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + int(args.get("skip", "0"))
		var its: Array = await _go(main, v)
		var k := Stadium.tile_of(v)
		if not world._loaded.has(k):
			print("WALK %s: no map" % v.key)
			continue
		var ok := 0
		var tried := 0
		for e: Dictionary in _paths(v, int(args.get("count", "6")), rng):
			if args.has("way") and not String(e.what).begins_with(args.way):
				continue
			tried += 1
			var from := _at(v, e.from)
			var way: Vector2 = e.way
			var z: float = e.z
			player.set_flying(true)
			player.velocity = Vector3.ZERO
			player.global_position = world.to_scene(from, z + 0.12)
			await _settle(world, 2)
			if String(e.what) == "door":
				for bi: int in its:
					var plan := world.door_of(k, bi)
					for door in (InteriorBuilder.all_doors(plan).size() if not plan.is_empty() else 0):
						world.openings.set_locked("%d_%d_%d" % [k.x, k.y, bi], door, false)
						world.openings.set_door("%d_%d_%d" % [k.x, k.y, bi], door, true)
			player.global_position = world.to_scene(from, z + 0.12)
			player.set_look(atan2(-way.x, way.y), 0.0)
			player.set_flying(false)
			player.velocity = Vector3.ZERO
			for _f in 12:
				await get_tree().physics_frame
			player.auto_move = Vector2(0, -1)
			var best := 0.0
			var y := 0.0
			for _f in int(float(e.sec) * 60.0):
				await get_tree().physics_frame
				best = (world.to_world(player.global_position) - from).dot(way)
				if e.has("stop") and best >= float(e.stop):
					break
			player.auto_move = Vector2.ZERO
			y = player.global_position.y - world.to_scene(from, e.get("base", z)).y
			if best >= float(e.far) - 0.05 and absf(y - float(e.up)) < float(e.get("loose", 0.45)):
				ok += 1
				continue
			var hit := player.get_last_slide_collision()
			var at := world.to_world(player.global_position) - _at(v, Vector2.ZERO)
			var ahead := []
			for high: float in [0.05, 0.2, 0.5, 1.0, 1.6, 2.1]:
				var p := player.global_position + Vector3(0, high, 0)
				var ray := PhysicsRayQueryParameters3D.create(p, p + Vector3(way.x, 0, -way.y) * 3.0, player.collision_mask, [player.get_rid()])
				var there := player.get_world_3d().direct_space_state.intersect_ray(ray)
				ahead.append(snappedf(p.distance_to(there.position), 0.01) if not there.is_empty() else INF)
			print("    ahead at 0.05, 0.2, 0.5, 1.0, 1.6, 2.1 m: ", ahead)
			print("  %s stuck: %s at %s, %.2f of %.2f m, %.2f up instead of %.2f, now %s%s" % [v.key, e.what, (e.from as Vector2).snappedf(0.1), best, e.far, y, e.up, at.snappedf(0.1),
				"" if hit == null else ", against %s normal %s" % [str(hit.get_collider().get_path()).right(48), hit.get_normal().snappedf(0.01)]])
		all_ok += ok
		all_tried += tried
		print("WALK %s: %d of %d" % [v.key, ok, tried])
	print("WALKED %d of %d" % [all_ok, all_tried])


# ------------------------------------------------------------------ pictures

## [name, eye, its height, what to look at, height] of everything worth a look, from the place's middle.
func _spots(v: Dictionary, looks: PackedStringArray, skip: int) -> Array:
	var out := []
	var low := Stadium.low(v)
	var f: Dictionary = v.fields[0] if not v.fields.is_empty() else {"c": [0, 0], "d": [1, 0], "l": 60.0, "w": 40.0, "z": low, "k": "track"}
	var c := _p(f.c)
	var d := _p(f.d).normalized()
	var n := d.orthogonal()
	if f.k in ["baseball", "softball"]:
		c += (d + Vector2.ZERO) * 26.0
	var reach := 60.0
	var high := low
	for s: Dictionary in v.stands:
		for p: Array in s.p:
			reach = maxf(reach, (Vector2(p[2], p[3]) - c).length())
			high = maxf(high, float(p[8]))
	for look: String in looks:
		match look:
			"air":
				var w := Vector2.from_angle(0.7 + skip * 1.3)
				out.append([look, c + w * reach * 1.7, low + reach * 1.05, c, low])
			"far":
				var w := Vector2.from_angle(0.7 + skip * 1.3)
				out.append([look, c + w * reach * 5.0, low + 40.0, c, low + 10.0])
			"field":
				out.append([look, c - d * float(f.l) * 0.32 + n * 2.0, low + 1.7, c + d * 20.0, low + 4.0])
			"side":
				out.append([look, c - n * float(f.w) * 0.30, low + 1.7, c + n * 30.0, low + 5.0])
			"seats", "top", "row":
				var s: Dictionary = v.stands[skip % v.stands.size()]
				var i: int = (s.p.size() / 2 + skip) % s.p.size()
				var t: float = {"seats": 0.62, "top": 0.97, "row": 0.2}[look]
				var p := Vector2(lerpf(s.p[i][0], s.p[i][2], t), lerpf(s.p[i][1], s.p[i][3], t))
				var z := StadiumBuilder.seat_z(s, i, t)
				var to := c
				if look == "row":
					var j: int = (i + 3) % s.p.size()
					to = Vector2(lerpf(s.p[j][0], s.p[j][2], 0.4), lerpf(s.p[j][1], s.p[j][3], 0.4))
				out.append([look, p, z + 1.65, to, low + (0.0 if look != "row" else z - low + 0.8)])
			"back":
				var s: Dictionary = v.stands[skip % v.stands.size()]
				var i: int = s.p.size() / 2
				var b := Vector2(s.p[i][2], s.p[i][3])
				var w := (b - Vector2(s.p[i][0], s.p[i][1])).normalized()
				var g: float = s.ground if s.has("ground") and not s.ground is Array else float(s.get("floor", low))
				out.append([look, b + w.rotated(0.4) * 26.0, NAN, b, g + 5.0])
			"gate":
				if v.has("hall"):
					var ring: Array = v.hall.ring
					var e: Array = v.hall.doors[skip % v.hall.doors.size()]
					var a := _p(ring[int(e[0])])
					var u := (_p(ring[(int(e[0]) + 1) % ring.size()]) - a).normalized()
					var area := InteriorBuilder._signed_area(PackedVector2Array(ring.map(func(p): return _p(p))))
					var o := Vector2(u.y, -u.x) if area > 0.0 else Vector2(-u.y, u.x)
					var p := a + u * float(e[1])
					out.append([look, p + o.rotated(0.4) * 24.0, float(v.hall.street) + 1.8, p, float(v.hall.street) + 4.5])
					out.append(["door", p + o * 6.0 - u * 1.0, float(v.hall.street) + 1.7, p, float(v.hall.street) + 1.5])
					out.append(["entry", p - o * 9.0 + u * 2.0, float(v.hall.street) + 1.7, p, float(v.hall.street) + 1.7])
				else:
					for s: Dictionary in v.stands:
						if (s.get("gates", []) as Array).is_empty():
							continue
						var i := int(s.gates[skip % s.gates.size()][0])
						var b := Vector2(s.p[i][2], s.p[i][3])
						var w := (b - Vector2(s.p[i][0], s.p[i][1])).normalized()
						out.append([look, b + w.rotated(0.5) * 14.0, float(s.floor) + 1.8, b, float(s.floor) + 2.6])
						break
			"under":
				for s: Dictionary in v.stands:
					if (s.get("gates", []) as Array).is_empty():
						continue
					var i := int(s.gates[skip % s.gates.size()][0])
					var b := Vector2(lerpf(s.p[i][0], s.p[i][2], 0.93), lerpf(s.p[i][1], s.p[i][3], 0.93))
					var j := i + 2 if i + 2 < s.p.size() else i - 2
					j = clampi(j, 0, s.p.size() - 1)
					var e := Vector2(lerpf(s.p[j][0], s.p[j][2], 0.80), lerpf(s.p[j][1], s.p[j][3], 0.80))
					out.append([look, b, float(s.floor) + 1.65, e, float(s.floor) + 1.4])
					break
			"stairs":
				if not v.flights.is_empty():
					var way: Dictionary = v.flights[skip % v.flights.size()]
					var foot := _p(way.a)
					var up := (_p(way.b) - foot).normalized()
					out.append([look, foot - up.rotated(0.5) * 13.0, float(way.z0) + 1.8, foot + up * 3.0, float(way.z0) + 3.5])
			"press", "press_out":
				if not v.boxes.is_empty():
					var b: Dictionary = v.boxes[skip % v.boxes.size()]
					var a := _p(b.p[0])
					var e := _p(b.p[1]) - a
					var into := (_p(b.p[3]) - a).normalized()
					if look == "press":
						out.append([look, a + e * 0.12 + into * ((_p(b.p[3]) - a).length() * 0.5), float(b.z) + 1.65, a + e * 0.8 + into * 1.0, float(b.z) + 1.0])
					else:
						out.append([look, a + e * 0.3 - into * 26.0, float(b.z) + 2.0, a + e * 0.5, float(b.z) + 1.5])
			"hall":
				var r: Dictionary = v.rooms.filter(func(q): return q.k == "concession" or v.rooms.size() < 3)[skip] if not v.rooms.is_empty() else {}
				if not r.is_empty():
					var a := _p(r.p[0])
					var e := (_p(r.p[1]) - a)
					var into := (_p(r.p[2]) - _p(r.p[1])).normalized()
					out.append([look, a - e * 0.35 - into * 3.4, float(r.z) + 1.65, a + e * 0.75, float(r.z) + 1.6])
			_:
				var rooms: Array = v.rooms.filter(func(q): return q.k == look.trim_prefix("front_"))
				if rooms.is_empty():
					continue
				var r: Dictionary = rooms[skip % rooms.size()]
				var a := _p(r.p[0])
				var e := (_p(r.p[1]) - a)
				var into := (_p(r.p[2]) - _p(r.p[1])).normalized()
				var deep := _p(r.p[2]).distance_to(_p(r.p[1]))
				if look.begins_with("front_"):
					out.append([look, a + e * 0.1 - into * 3.2, float(r.z) + 1.65, a + e * 0.55, float(r.z) + 1.4])
				else:
					out.append([look, a + e * 0.5 + into * 0.35, float(r.z) + 1.65, a + e * 0.62 + into * deep, float(r.z) + 0.9])
	return out


func _views(main: Node, args: Dictionary, list: Array) -> void:
	RenderingServer.render_loop_enabled = false
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "74"))
	cam.near = 0.05
	cam.far = 6000.0
	add_child(cam)
	main.hud.visible = false
	var looks: PackedStringArray = args.get("look", "air,gate,seats,field,hall,under,press").split(",")
	for _f in 5:
		await get_tree().process_frame
	for v: Dictionary in list:
		await _go(main, v)
		if not world._loaded.has(Stadium.tile_of(v)):
			print("%s: no map" % v.key)
			continue
		for s: Array in _spots(v, looks, int(args.get("skip", "0"))):
			var eye := _at(v, s[1])
			var z: float = s[2]
			if is_nan(z):
				z = world.height_at(eye) + 1.8
			player.global_position = world.to_scene(eye, z - 1.6)
			player.velocity = Vector3.ZERO
			if not s[0] in ["air", "far"] and not await _settle(world):
				print("  %s: the inside did not come" % s[0])
			cam.current = true
			cam.global_position = world.to_scene(eye, z)
			cam.look_at(world.to_scene(_at(v, s[3]), s[4]))
			player.visible = false
			RenderingServer.render_loop_enabled = true
			for _f in 3:
				await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var file := "%s_%s_%s.jpg" % [String(args.path).replace(".png", ""), v.key, s[0]]
			get_viewport().get_texture().get_image().save_jpg(file, 0.92)
			print("Saved ", file, "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = true          # or it hangs while it quits
	for _f in 3:
		await get_tree().process_frame
