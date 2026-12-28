class_name MallTest
extends Node
## Tests of the malls (see Mall) whose map data is on this machine. [--only=key,key] picks some by their "key" in data/malls.json.
## `--headless -- --radius=0 --far=0 --mall=scan [--part=0/4] [--furnish=1]` builds them without showing them and reports what is missing.
## `--headless --fixed-fps 60 -- --radius=0 --far=0 --mall=walk [--count=12]` walks in at the entrances, into stores, up the
## escalators and down to the basement.
## `--mall=inside|outside --shot=out.png [--look=court,hall,food,upper,store,anchor,base]` (with a display) takes pictures;
## --heavy=1 with --furnish=1 lists the designs with the most triangles;
## outside: gate, anchor, whole, roof, sign, door. --kinds=shoes,toys: stores of these kinds. --skip=N: other spots.
## A mall is fine with its doors, stores with something in them, and its basement.

const TILE := Mall.TILE


func run(main: Node, args: Dictionary) -> void:
	var list := Mall.all().filter(func(m): return not args.has("only") or m.key in String(args.only).split(","))
	match args.mall:
		"walk":
			await _walk(main, args, list)
		"inside", "outside":
			await _views(main, args, list)
		_:
			_scan(main, args, list)
	get_tree().quit()


# ------------------------------------------------------------------ without a picture

func _scan(main: Node, args: Dictionary, list: Array) -> void:
	var shared: Dictionary = WorldAssets.new().shared
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var bad := 0
	var done := 0
	for n in list.size():
		if n % int(part[1]) == int(part[0]):
			done += 1
			bad += int(not _check(main.streamer.catalog, list[n], shared, args).is_empty())
	var most := heavy.keys()
	most.sort_custom(func(a, b): return heavy[a][1] + heavy[a][2] > heavy[b][1] + heavy[b][2])
	for id: String in most.slice(0, 40):
		print("  %-16s %5d times, %6d triangles and %6d of details each" % [id, heavy[id][0], heavy[id][1] / heavy[id][0], heavy[id][2] / heavy[id][0]])
	print("MALLS done=%d bad=%d" % [done, bad])


static func _tris(mesh: Mesh) -> int:
	return 0 if mesh == null else mesh.surface_get_array_index_len(0) / 3


## Can an outline be cut into triangles, or will there be a hole?
static func _whole(part: Array, what: String, trouble: Array) -> void:
	var ring := Mall.points(part)
	var tri := McFatface._flat_roof(ring)
	var area := 0.0
	for q in range(0, tri.size(), 6):
		area += absf((tri[q + 2] - tri[q]) * (tri[q + 5] - tri[q + 1]) - (tri[q + 4] - tri[q]) * (tri[q + 3] - tri[q + 1])) * 0.5
	var full := absf(InteriorBuilder._signed_area(ring))
	if absf(area - full) > 0.02 + full * 0.001:
		trouble.append("%s: %.1f of %.1f m2" % [what, area, full])


var heavy := {}                  ## design -> [how many, triangles, triangles of the details]


func _check(catalog: MapCatalog, m: Dictionary, shared: Dictionary, args: Dictionary) -> Array:
	var k := Mall.tile_of(m)
	var t: Dictionary = WorldStreamer._source(catalog, k)
	if t.is_empty():
		print("  %s: no map" % m.key)
		return ["no map"]
	var trouble := []
	var before := Time.get_ticks_msec()
	var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
	var tile_ms := Time.get_ticks_msec() - before
	var bi := -1
	for n in t.vec.buildings.size():
		if t.vec.buildings[n].has("mall") and t.vec.buildings[n].mall.key == m.key:
			bi = n
	if bi < 0:
		trouble.append("not on the map")
	elif tile.doors[bi].is_empty():
		trouble.append("no way in")
	if not trouble.is_empty():
		print("  %s: %s" % [m.key, ", ".join(trouble)])
		return trouble
	var b: Dictionary = t.vec.buildings[bi]
	var plan: Dictionary = tile.doors[bi]
	var doors := InteriorBuilder.all_doors(plan)
	for d: Dictionary in doors:
		if absf(float(d.floor) - float(d.ground)) > 0.6:
			trouble.append("door %.2f m over the ground" % (float(d.floor) - float(d.ground)))
	for q in m.ring.size():
		if int(m.ent[q]) >= 0 and not doors.any(func(d): return int(d.q) == q):
			var a := Mall.local(m, Mall.tile_of(m), [m.ring[q], m.ring[(q + 1) % m.ring.size()]])
			# (Somerset's opens into the parking deck that stands against the mall.)
			var out := (a[1] - a[0]).orthogonal().normalized() * 1.3
			var deck := false
			for n in t.vec.buildings.size():
				var o := InteriorBuilder._ring(t.vec.buildings[n])
				if n != bi and o.size() > 2 and absf(InteriorBuilder._signed_area(o)) > 1500.0:
					deck = deck or [out, -out].any(func(p): return Geometry2D.is_point_in_polygon((a[0] + a[1]) * 0.5 + p, o))
			if not deck:
				trouble.append("entrance %d has no door (%.1f m wide)" % [q, a[0].distance_to(a[1])])
	if doors.size() < 4:
		trouble.append("only %d doors" % doors.size())
	before = Time.get_ticks_msec()
	var r := InteriorBuilder.build(b, t, plan)
	var ms := Time.get_ticks_msec() - before
	for what: String in ["low", "up"]:
		for part_: Array in m.get(what, []):
			_whole(part_, what + " roof", trouble)
	for room: Dictionary in m.rooms:
		for what: String in ["floor", "inlay", "ceil"]:
			for part_: Array in room.get(what, []):
				_whole(part_, "%s of %s" % [what, room.k], trouble)
		if not room.has("floor"):
			_whole(room.r, room.k, trouble)
	if m.has("base") and not r.has("cellar"):
		trouble.append("no basement")
	var uses := {}
	var pieces := 0
	var containers := 0
	var empty := []
	var slow := 0
	var most := 0
	for e: Dictionary in r.homes:
		uses[e.use] = int(uses.get(e.use, 0)) + 1
		if args.has("furnish"):
			before = Time.get_ticks_msec()
			var made := HomeFurnish.build([e])
			slow = maxi(slow, Time.get_ticks_msec() - before)
			var inner: Dictionary = made.get("below", made)
			containers += inner.get("containers", []).size()
			var list: Array = HomeFurnish.furnisher(e).furnish(e)
			pieces += list.size()
			if args.has("heavy"):
				for p: Dictionary in list:
					var maker := MilitaryMaker.new()
					maker.make(p.d, p.s, p.l, Transform3D.IDENTITY, int(p.seed))
					if not heavy.has(p.d.id):
						heavy[p.d.id] = [0, 0, 0]
					heavy[p.d.id][0] += 1
					heavy[p.d.id][1] += maker.main.idx.size() / 3
					heavy[p.d.id][2] += maker.fine.idx.size() / 3
			for part: String in ["main", "fine", "mesh"]:
				if inner.get(part) is Mesh:
					most = maxi(most, _tris(inner[part]))
			if list.is_empty() and e.use in ["ml_store", "ml_under", "ml_restroom", "ml_service", "ml_seats"]:
				empty.append("%s %s" % [e.use, e.get("kind", "")])
	if not empty.is_empty():
		trouble.append("nothing in " + ", ".join(empty.slice(0, 6)))
	print("  %s: %d doors, tile %d ms, outside %d triangles, inside %d ms, %d triangles, names %d, over %d, %s%s%s" % [m.key, doors.size(), tile_ms, _tris(tile.mall.get("near")) + _tris(tile.mall.get("tall")), ms, _tris(r.mesh), _tris(r.logos), _tris(r.over), uses,
		", %d pieces, %d containers, slowest %d ms, most %d triangles" % [pieces, containers, slow, most] if args.has("furnish") else "", "" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble)])
	return trouble


# ------------------------------------------------------------------ in the world

## Bring a mall and its tile up around the player: the number of its building, or -1.
func _go(main: Node, m: Dictionary) -> int:
	var world: WorldStreamer = main.streamer
	var k := Mall.tile_of(m)
	main.player.set_flying(true)
	main.player.velocity = Vector3.ZERO
	main.player.global_position = world.to_scene(Vector2(m.at[0], m.at[1]), float(m.z) + 120.0)
	for _f in 5:
		await get_tree().process_frame             # (the world's origin moves along)
	var there := {k: true}
	for p: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		there[Vector2i((((m.box as Rect2).position + (m.box as Rect2).size * p) / TILE).floor())] = true
	for tile: Vector2i in there:
		world.load_now(Vector2(tile) * TILE + Vector2.ONE * 500.0, 0)
	for bi in world._loaded[k].data.vec.buildings.size():
		var b: Dictionary = world._loaded[k].data.vec.buildings[bi]
		if b.has("mall") and b.mall.key == m.key:
			return bi
	return -1


## Wait for the inside, and for what stands round the player.
func _settle(world: WorldStreamer, key: String, frames := 40) -> bool:
	var since := Time.get_ticks_msec()
	var calm := 0
	while Time.get_ticks_msec() - since < 60000:
		await get_tree().process_frame
		var it: Dictionary = world._interiors.get(key, {})
		calm = calm + 1 if it.get("node") != null and world.furniture._tasks.is_empty() and world.digs.pending() == 0 and not it.get("mart", {}).values().has("asked") else 0
		if calm > frames:
			return true
		OS.delay_msec(2)
	return false


## Places to try: [what, from, way to walk, seconds, how much higher it should end, height to start at].
func _paths(m: Dictionary, count: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var o := Vector2(m.o[0], m.o[1])
	var ring := Mall.points(m.ring)
	var at := func(p: Array) -> Vector2: return o + Vector2(p[0], p[1])
	var area := InteriorBuilder._signed_area(ring)
	for q in ring.size():
		if int(m.ent[q]) >= 0:
			var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
			var e := (ring[(q + 1) % ring.size()] - ring[q]) / seg
			var n: Array = Facade.bays(Facade.SHOP, Facade.NONE, seg)
			var x := Facade.MARGIN + ((int(n[0]) - 1) / 2 + 0.5) * float(n[1])
			var into := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
			out.append(["gate %d" % q, o + ring[q] + e * x - into * 2.2, into, 1.6, 0.0, 0.0])
	var some := []
	for r: Dictionary in m.rooms:
		if not r.k in ["store", "anchor", "restroom", "service"]:
			continue
		var poly := Mall.points(r.r)
		var way := InteriorBuilder._signed_area(poly)
		for w: Array in r.o:
			if w[5] == "out" or int(w[6]) < 0 or m.rooms[int(w[6])].k != "hall":
				continue
			var a := poly[int(w[0])]
			var e := (poly[(int(w[0]) + 1) % poly.size()] - a).normalized()
			var into := Vector2(-e.y, e.x) if way > 0.0 else Vector2(e.y, -e.x)
			# (Glass fronts have their way in at one of three places.)
			var food: bool = r.has("b") and Mall.brands[int(r.b)][1] == "food"
			var spots := ([0.09, 0.91, 0.12, 0.88] if food else [0.5, 0.3, 0.7]).map(func(f): return o + a + e * lerpf(w[1], w[2], f) - into * 1.4)
			some.append(["%s %s" % [r.k, Mall.brands[int(r.b)][0] if r.has("b") else ""], spots[0], into, 1.5, 0.0, float(r.l) * Mall.STOREY, spots])
			break
	for _n in mini(count, some.size()):
		out.append(some.pop_at(rng.randi() % some.size()))
	var lifts: Array = (m.esc as Array).duplicate()
	for a: Dictionary in m.anchors:
		lifts.append_array(a.esc)
	for s: Dictionary in lifts:
		var d := Vector2(s.d[0], s.d[1])
		out.append(["escalator", at.call(s.p) - d * 1.0 + d.orthogonal() * float(s.w) * 0.27, d, 6.5, Mall.STOREY, float(s.l) * Mall.STOREY])
	if m.has("base"):
		for s: Dictionary in m.base.stairs:
			var d := Vector2(s.d[0], s.d[1])
			out.append(["stairs down", at.call(s.p) - d * 0.7, d, 4.6, -Mall.BASE, 0.0])
			out.append(["stairs up", at.call(s.p) + d * (float(s.l) + 0.9), -d, 5.0, Mall.BASE, -Mall.BASE])
	return out


func _walk(main: Node, args: Dictionary, list: Array) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	for _f in 10:
		await get_tree().process_frame
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	for n in list.size():
		if n % int(part[1]) != int(part[0]):
			continue
		var m: Dictionary = list[n]
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + int(args.get("skip", "0"))
		var bi: int = await _go(main, m)
		if bi < 0:
			print("WALK %s: not on the map" % m.key)
			continue
		var k := Mall.tile_of(m)
		var key := "%d_%d_%d" % [k.x, k.y, bi]
		var ok := 0
		var tried := 0
		for e: Array in _paths(m, int(args.get("count", "12")), rng):
			if args.has("way") and not String(e[0]).begins_with(args.way):
				continue
			var from := Vector2.ZERO
			var best := 0.0
			var y := 0.0
			var good := false
			var against := ""
			tried += 1
			for spot: Vector2 in (e[6] if e.size() > 6 else [e[1]]):
				from = spot
				var way: Vector2 = e[2]
				var z: float = float(m.z) + float(e[5])
				player.set_flying(true)
				player.velocity = Vector3.ZERO
				player.global_position = world.to_scene(from, z + 0.12)
				await _settle(world, key, 3)
				player.global_position = world.to_scene(from, z + 0.12)
				player.set_look(atan2(-way.x, way.y), 0.0)
				player.set_flying(false)
				player.velocity = Vector3.ZERO
				for _f in 12:
					await get_tree().physics_frame
				# (Doors have a lock and a handle, which is not what is tried here.)
				if String(e[0]).begins_with("gate"):
					for door in InteriorBuilder.all_doors(world.door_of(k, bi)).size():
						world.openings.set_locked(key, door, false)
						world.openings.set_door(key, door, true)
				player.auto_move = Vector2(0, -1)
				var frames := int(float(e[3]) * 60.0)
				best = 0.0
				for _f in frames:
					await get_tree().physics_frame
					best = maxf(best, (world.to_world(player.global_position) - from).dot(way))
				player.auto_move = Vector2.ZERO
				y = player.global_position.y - world.to_scene(from, z).y
				var far: float = 2.8 if String(e[0]).begins_with("gate") else 2.0
				var hit := player.get_last_slide_collision()
				against = "" if hit == null else "%s at %s" % [str(hit.get_collider().get_path()).right(60) + " shape %d normal %s" % [hit.get_collider_shape_index(), hit.get_normal()], world.to_world(hit.get_position()) - Vector2(m.o[0], m.o[1])]
				good = best > far and absf(y - float(e[4])) < 0.45
				if String(e[0]).begins_with("service") and best > far and y < -0.5:
					good = true                   # already on the way down to the basement
				if good:
					break
			if good:
				ok += 1
			else:
				print("  %s stuck: %s at %s, %.2f m, %.2f up instead of %.1f %s" % [m.key, e[0], (from - Vector2(m.o[0], m.o[1])).snappedf(0.1), best, y, e[4], against])
				if args.has("why"):
					var land: Dictionary = world._loaded[k].data
					print("    tile %s, side %s, heights outwards %s" % [k, land.s, range(-3, 12).map(func(f): return snappedf(MapTileBuilder.height_at(land, from.x - k.x * 1000.0 - e[2].x * f, (k.y + 1) * 1000.0 - from.y + e[2].y * f) - float(m.z), 0.01))])
					for d: Dictionary in InteriorBuilder.all_doors(world.door_of(k, bi)):
						var p := Vector2(k.x * 1000.0 + d.c.x, (k.y + 1) * 1000.0 - d.c.y)
						if p.distance_to(from) < 8.0:
							print("    door at %s, floor %.2f, ground %.2f, q %d, %s" % [p - Vector2(m.o[0], m.o[1]), d.floor, d.ground, d.q, d["in"]])
					for i: int in range(((world._loaded[k].data as Dictionary).vec.buildings as Array).size()):
						for d: Dictionary in (InteriorBuilder.all_doors(world.door_of(k, i)) if i != bi and not world.door_of(k, i).is_empty() else []):
							if Vector2(k.x * 1000.0 + d.c.x, (k.y + 1) * 1000.0 - d.c.y).distance_to(from) < 5.0:
								print("    door of building %d" % i)
					var t: Dictionary = WorldStreamer._source(world.catalog, k)
					for i: int in range((t.vec.buildings as Array).size()):
						var ring: PackedVector2Array = InteriorBuilder._ring(t.vec.buildings[i])
						var p := Vector2(from.x - k.x * 1000.0, (k.y + 1) * 1000.0 - from.y)
						if ring.size() > 2 and (range(ring.size()).any(func(q): return Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()]).distance_to(p) < 4.0)):
							print("    building %d of %.0f m2 before it" % [i, absf(InteriorBuilder._signed_area(ring))])
		print("WALK %s: %d of %d" % [m.key, ok, tried])


# ------------------------------------------------------------------ pictures

## [name, eye, its height, what to look at, height] of everything worth a look, in EPSG:3078.
func _spots(m: Dictionary, args: Dictionary) -> Array:
	var out := []
	var o := Vector2(m.o[0], m.o[1])
	var z: float = m.z
	var skip := int(args.get("skip", "0"))
	var ring := Mall.points(m.ring)
	var area := InteriorBuilder._signed_area(ring)
	var c := (m.box as Rect2).get_center()
	var gates := []
	var fronts := []
	for q in ring.size():
		if int(m.ent[q]) < 0:
			continue
		var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
		(gates if int(m.ent[q]) == 0 else fronts).append([o + (ring[q] + ring[(q + 1) % ring.size()]) * 0.5, Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)])
	if args.has("gate"):
		var q := int(args.gate)
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var e := (b - a).normalized()
		gates = [[o + (a + b) * 0.5, Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)]]
	if not gates.is_empty():
		var g: Array = gates[skip % gates.size()]
		out.append(["gate", g[0] + (g[1] as Vector2).rotated(0.45) * 26.0, z + 2.2, g[0], z + 3.6])
		out.append(["door", g[0] + g[1] * 7.0, z + 1.65, g[0], z + 2.2])
		out.append(["whole", c + (g[1] as Vector2).rotated(0.5) * (m.box as Rect2).size.length() * 0.62, z + 110.0, c, z])
		out.append(["roof", g[0] + (g[1] as Vector2).rotated(0.3) * 45.0, z + 42.0, g[0] - g[1] * 55.0, z + 5.0])
	if not fronts.is_empty():
		var g: Array = fronts[skip % fronts.size()]
		out.append(["anchor", g[0] + (g[1] as Vector2).rotated(-0.5) * 40.0, z + 2.4, g[0], z + 5.0])
	var halls := (m.rooms as Array).filter(func(r): return r.k == "hall")
	var things := func(what: Array) -> Array: return (m.things as Array).filter(func(t): return t[0] in what)
	var court: Array = things.call(["fountain", "carousel", "santa", "fountain_s", "planter_big"])
	if not court.is_empty():
		var t: Array = court[skip % court.size()]
		var p := Vector2(t[1], t[2])
		var from := _in_hall(m, p, 9.5, int(t[4]), skip)
		out.append(["court", o + from, z + float(t[4]) * Mall.STOREY + 1.7, o + p, z + float(t[4]) * Mall.STOREY + 2.0])
	var benches: Array = things.call(["bench", "planter"])
	if not benches.is_empty():
		var t: Array = benches[(skip * 7 + 3) % benches.size()]
		var p := Vector2(t[1], t[2])
		out.append(["hall", o + _in_hall(m, p, 16.0, int(t[4]), skip), z + float(t[4]) * Mall.STOREY + 1.7, o + p, z + float(t[4]) * Mall.STOREY + 1.7])
	var high: Array = benches.filter(func(t): return int(t[4]) > 0)
	if not high.is_empty():
		var t: Array = high[(skip * 5 + 2) % high.size()]
		var p := Vector2(t[1], t[2])
		out.append(["upper", o + _in_hall(m, p, 12.0, int(t[4]), skip), z + float(t[4]) * Mall.STOREY + 1.7, o + p, z + float(t[4]) * Mall.STOREY + 1.0])
	if m.food is Array:
		var p := Vector2(m.food[0], m.food[1])
		out.append(["food", o + _in_hall(m, p, 11.0, int(m.food[2]), skip), z + float(m.food[2]) * Mall.STOREY + 1.7, o + p, z + float(m.food[2]) * Mall.STOREY + 1.8])
	var kinds: PackedStringArray = args.get("kinds", "").split(",", false)
	var count := 0
	for r: Dictionary in m.rooms:
		if not r.k in ["store", "anchor", "vacant"] or not r.has("b") and not kinds.has("vacant"):
			continue
		var kind: String = Mall.brands[int(r.b)][1] if r.has("b") else "vacant"
		var what := "anchor_in" if r.k == "anchor" else "store"
		if kinds.is_empty():
			if what == "store" and count != skip * 3 or what == "anchor_in" and int(r.a) != skip:
				count += int(what == "store")
				continue
		elif not kind in kinds:
			continue
		else:
			kinds.remove_at(kinds.find(kind))
		count += 1
		var poly := Mall.points(r.r)
		var way := InteriorBuilder._signed_area(poly)
		for w: Array in r.o:
			if w[5] == "out" or int(w[6]) < 0 or m.rooms[int(w[6])].k != "hall":
				continue
			var a := poly[int(w[0])]
			var e := (poly[(int(w[0]) + 1) % poly.size()] - a).normalized()
			var into := Vector2(-e.y, e.x) if way > 0.0 else Vector2(e.y, -e.x)
			var p := a + e * (float(w[1]) + float(w[2])) * 0.5
			var y := z + float(r.l) * Mall.STOREY
			out.append([what, o + p + into * 0.6, y + 1.7, o + p + into * 9.0 + e * 1.4, y + 1.0, kind])
			out.append(["front", o + p - into * 5.6 + e * 1.8, y + 1.7, o + p, y + 2.0, kind])
			break
	if m.has("base"):
		var b: Dictionary = m.base
		var x := Vector2(b.x[0], b.x[1])
		var bo := o + Vector2(b.o[0], b.o[1])
		var mid := lerpf(b.len[0], b.len[1], 0.3 + 0.13 * (skip % 5))
		out.append(["base", bo + x * mid, z - Mall.BASE + 1.7, bo + x * (mid + 12.0), z - Mall.BASE + 1.4])
		var room: Array = b.rooms[skip % b.rooms.size()]
		var side := Vector2(-x.y, x.x)
		# (rooms: [from, to] along the tunnel, [from, to] north of it, kind, door, its width)
		var deep := (float(room[2]) + float(room[3])) * 0.5
		var near: float = room[2] if absf(room[2]) < absf(room[3]) else room[3]
		out.append(["under", bo + x * float(room[5]) + side * (near + signf(deep) * 0.5), z - Mall.BASE + 1.65, bo + x * (float(room[0]) + float(room[1])) * 0.5 + side * deep * 1.15, z - Mall.BASE + 0.9, room[4]])
	return out


## A point of the concourse about `far` meters from p.
static func _in_hall(m: Dictionary, p: Vector2, far: float, level: int, skip: int) -> Vector2:
	for d: float in [far, far * 0.7, far * 0.45, 2.5]:
		for q in 24:
			var s := p + Vector2.from_angle(TAU * (q + skip * 5) / 24.0) * d
			for r: Dictionary in m.rooms:
				if r.k == "hall" and int(r.l) == level and Geometry2D.is_point_in_polygon(s, Mall.points(r.r)) and Mall.away(s, Mall.points(r.r)) == 0.0:
					var ok := (r.get("wells", []) as Array).all(func(w): return not Geometry2D.is_point_in_polygon(s, Mall.points(w)))
					var ring := Mall.points(r.r)
					for i in ring.size():
						ok = ok and Geometry2D.get_closest_point_to_segment(s, ring[i], ring[(i + 1) % ring.size()]).distance_to(s) > 1.0
					for t: Array in m.things:
						ok = ok and (int(t[4]) != level or Vector2(t[1], t[2]).distance_to(s) > 1.6)
					if ok:
						return s
	return p + Vector2(2, 0)


func _views(main: Node, args: Dictionary, list: Array) -> void:
	RenderingServer.render_loop_enabled = false
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "74"))
	cam.near = 0.05
	cam.far = 4000.0
	add_child(cam)
	main.hud.visible = false
	var looks: PackedStringArray = args.get("look", "court,hall,upper,food,store,front,anchor_in,base,under" if args.mall == "inside" else "gate,door,anchor,roof,whole").split(",")
	for _f in 5:
		await get_tree().process_frame
	for m: Dictionary in list:
		var bi: int = await _go(main, m)
		if bi < 0:
			print("%s is not on the map" % m.key)
			continue
		var k := Mall.tile_of(m)
		var key := "%d_%d_%d" % [k.x, k.y, bi]
		for s: Array in _spots(m, args):
			if not s[0] in looks:
				continue
			player.global_position = world.to_scene(s[1], float(s[2]) - 1.6)
			player.velocity = Vector3.ZERO
			if not s[0] in ["whole", "roof"] and not await _settle(world, key):
				print("  %s: the inside did not come" % s[0])
			cam.current = true
			cam.global_position = world.to_scene(s[1], s[2])
			cam.look_at(world.to_scene(s[3], s[4]))
			player.visible = false
			RenderingServer.render_loop_enabled = true
			for _f in 3:
				await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var file := "%s_%s_%s%s.jpg" % [String(args.path).replace(".png", ""), m.key, s[0], "_" + String(s[5]) if s.size() > 5 else ""]
			get_viewport().get_texture().get_image().save_jpg(file, 0.92)
			print("Saved ", file, "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
