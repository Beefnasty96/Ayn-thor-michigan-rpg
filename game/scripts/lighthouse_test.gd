class_name LighthouseTest
extends Node
## Automated check of the lighthouses.
##   godot --headless -- --radius=0 --far=0 --lighthouse=scan [--only=NAME] [--part=0/3]
##       builds every light and finds out with the player's own capsule where somebody can get in it: up all stairs and ladders, on
##       every floor, to the gallery round the lantern. Needs no map.
##   ... --lighthouse=place [--part=0/3]      builds their tiles: does it stand on level ground, on a road, in the water, in a building?
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --lighthouse=walk --only=NAME
##       the player opens the door, walks up, climbs the ladder into the lantern, goes out on the gallery and comes down again
##   ... --lighthouse=pier --only=NAME        walks from the shore over the pier to the light
##   ... --lighthouse=arrive --only=NAME      types its name into the address search and goes there
##   ... --lighthouse=views --only=NAME[,NAME] --look=out,far,air,pier,stairs,lantern,gallery,rooms --shot=x.png [--alone=1]
##       --alone=1 shows the models without the map: all of them in a few minutes

const STEP := 0.1

var main: Node3D
var player: Player
var world: WorldStreamer
var _failed := 0
var _camera: Camera3D                    ## for the pictures without the map


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	RenderingServer.render_loop_enabled = false          # (drawn only for the pictures)
	main.hud.visible = not args.has("path")
	player.set_flying(true)
	await _wait(0.2)
	Lighthouses.load_list()
	var part: String = args.get("part", "0/1")
	var some := []
	for n in Lighthouses.all.size():
		var name: String = Lighthouses.all[n].n
		if args.has("only") and not String(args.only).split(",").has(name) and not (String(args.only).split(",") as Array).any(func(o): return not o.begins_with("=") and name.to_lower().begins_with(o.to_lower())):
			continue
		some.append(n)
	some = range(some.size()).filter(func(q): return q % part.get_slice("/", 1).to_int() == part.get_slice("/", 0).to_int()).map(func(q): return some[q])
	match args.lighthouse:
		"scan": await _scan(some)
		"place": _place(some)
		"walk":
			for n: int in some:
				await _climb(n)
		"pier":
			for n: int in some:
				await _pier_walk(n)
		"arrive":
			for n: int in some:
				await _arrival(n)
		"views":
			for n: int in some:
				await _views(n, args)
	if some.is_empty():
		_wrong("no lighthouse of that name")
	print("AUTOTEST lighthouse: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST lighthouse FAILED: ", what)


# ------------------------------------------------------------------ where can one get to?

func _scan(some: Array) -> void:
	var sums := {"lights": 0, "triangles": 0, "far": 0, "doors": 0, "ladders": 0, "containers": 0, "ms": 0.0}
	for n: int in some:
		var l: Dictionary = Lighthouses.all[n]
		var from := Time.get_ticks_usec()
		var m := Lighthouses.model(n)
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var shape := CollisionShape3D.new()
		shape.shape = m.shape
		body.add_child(shape)
		if not l.has("base") or l.base.has("land"):
			var ground := CollisionShape3D.new()
			var flat := BoxShape3D.new()
			flat.size = Vector3(120, 2, 120)
			ground.shape = flat
			ground.position.y = -1.0 - (float(l.base.h) if l.has("base") else 0.0)
			body.add_child(ground)
		body.position = Vector3(0.0, 3000.0, 0.0)
		add_child(body)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var got := _reach(m, body.position)
		var bad := []
		for q in m.ladders.size():
			if not got.ladders.has(q):
				bad.append("ladder %d at height %.1f to %.1f" % [q, m.ladders[q].low, m.ladders[q].top])
		if l.has("house") and not l.house.has("ruin"):
			for q in int(l.house.f):
				var some_ := 0
				for c: Vector3 in got.cells.values():
					if absf(c.y - LighthouseKit.FLOOR - q * LighthouseHomes.STORY) < 0.12 and c.x > l.house.box[0] and c.x < l.house.box[1] and c.z > l.house.box[2] and c.z < l.house.box[3]:
						some_ += 1
				if some_ * STEP * STEP < 4.0:
					bad.append("floor %d of the house (%.1f m² of it)" % [q, some_ * STEP * STEP])
		var out_ := 0
		for c: Vector3 in got.cells.values():
			if c.y > m.deck - 0.1 and c.y < m.deck + 0.3:
				out_ += 1
		if out_ < 40:
			bad.append("the gallery (%d places)" % out_)
		if not bad.is_empty():
			_wrong("%s: can't reach %s" % [l.n, ", ".join(bad)])
		var tris := m.main.get_faces().size() / 3 + (m.room.get_faces().size() / 3 if m.room != null else 0)
		sums.lights += 1
		sums.triangles += tris
		sums.far += m.far.idx.size() / 3
		sums.doors += m.doors.size()
		sums.ladders += m.ladders.size()
		sums.containers += m.containers.size()
		sums.ms += ms
		print("  %s: %d triangles, %d from afar, %d doors, %d ladders, %d to search, %.0f m² to walk on, %d on the gallery, %.0f ms" % [l.n, tris, m.far.idx.size() / 3, m.doors.size(), m.ladders.size(), m.containers.size(), got.cells.size() * STEP * STEP, out_, ms])
		body.queue_free()
	print("AUTOTEST lighthouse scan: ", sums)


## Every place somebody gets to on foot and by the ladders: {"cells", "ladders"}. Doors count as open.
func _reach(m: LighthouseKit.Light, origin: Vector3) -> Dictionary:
	var space := player.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = Player.TALL
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var ground := func(p: Vector3, up: float, down: float) -> float:
		var r := PhysicsRayQueryParameters3D.create(origin + p + Vector3.UP * up, origin + p - Vector3.UP * down, 1, [player.get_rid()])
		r.hit_back_faces = true
		var hit := space.intersect_ray(r)
		return NAN if hit.is_empty() else hit.position.y - origin.y
	var fits := func(p: Vector3) -> bool:
		# (On a slope it stands a little higher.)
		for lift: float in [0.05, 0.16]:
			q.transform = Transform3D(Basis.IDENTITY, origin + p + Vector3.UP * (Player.TALL * 0.5 + lift))
			if space.intersect_shape(q, 1).is_empty():
				return true
		return false
	var cells := {}
	var used := {}
	var todo: Array[Vector3] = []
	var key := func(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x / STEP), roundi(p.y / 0.7), roundi(p.z / STEP))
	var push := func(p: Vector3, up: float, down: float) -> void:
		var s := Vector3(roundf(p.x / STEP) * STEP, p.y, roundf(p.z / STEP) * STEP)
		var y: float = ground.call(s, up, down)
		if is_nan(y):
			return
		s.y = y
		if cells.has(key.call(s)) or not fits.call(s):
			return
		cells[key.call(s)] = s
		todo.append(s)
	for w: Vector2 in m.walks:
		push.call(Vector3(w.x, 0.3, w.y), 0.5, 3.0)
	var i := 0
	var tried := false
	while i < todo.size() or not tried:
		if i >= todo.size():
			# From the water, up the ladders of a crib.
			tried = true
			for n in m.ladders.size():
				if m.ladders[n].low < -0.9 and not used.has(n):
					used[n] = true
					push.call(m.ladders[n].land, 0.5, 0.6)
			continue
		var p := todo[i]
		i += 1
		if p.x > m.box.end.x + 1.6 or p.x < m.box.position.x - 1.6 or p.z > m.box.end.z + 1.6 or p.z < m.box.position.z - 1.6:
			continue
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			push.call(p + Vector3(d.x, 0.0, d.y) * STEP, 0.2, 0.2)
		for n in m.ladders.size():
			var l: Dictionary = m.ladders[n]
			if used.has(n) and used[n]:
				continue
			if absf(p.y - float(l.low)) < 0.5 and Vector2(p.x, p.z).distance_to(l.body) < 1.1:
				used[n] = true
				var before := todo.size()
				push.call(l.land, 0.4, 0.5)
				if todo.size() == before and not cells.has(key.call(l.land)):
					used.erase(n)
	if OS.get_cmdline_user_args().has("--why=1"):
		for n in m.ladders.size():
			print("    ladder ", n, " ", m.ladders[n], " " if used.has(n) else " NOT USED")
		for o in OS.get_cmdline_user_args():
			if o.begins_with("--at="):
				var f := o.get_slice("=", 1).split_floats(",")
				q.transform = Transform3D(Basis.IDENTITY, origin + Vector3(f[0], f[1] + Player.TALL * 0.5 + 0.1, f[2]))
				print("    at ", f, ", floor ", ground.call(Vector3(f[0], f[1], f[2]), 0.6, 1.0), ", hits ", (space.collide_shape(q, 12) as Array).map(func(h): return h - origin))
			if o.begins_with("--map="):
				# A floor from above: . reached, o free but not reached, # in the way.
				var y := o.get_slice("=", 1).to_float()
				for z in range(floori(m.box.position.z / STEP), ceili(m.box.end.z / STEP), 2):
					var row := "%6.1f " % (z * STEP)
					for x in range(floori(m.box.position.x / STEP), ceili(m.box.end.x / STEP)):
						var p := Vector3(x * STEP, y, z * STEP)
						row += "." if cells.has(key.call(p)) else "o" if fits.call(p) else "#"
					print(row)
		# Where it ends: the highest places, and what is in the way next to them.
		var high: Array = cells.values()
		high.sort_custom(func(a, b): return a.y > b.y)
		var under: Array = Array(OS.get_cmdline_user_args()).filter(func(o): return o.begins_with("--under="))
		if not under.is_empty():
			high = high.filter(func(o): return o.y < under[0].get_slice("=", 1).to_float())
		for p: Vector3 in high.slice(0, 3 if under.is_empty() else 24):
			print("    up to ", p)
			for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var s := p + Vector3(d.x, 0.0, d.y) * STEP
				var y: float = ground.call(s, 0.26, 0.26)
				if is_nan(y):
					print("      ", d, " no floor (it is at ", ground.call(s, 1.5, 3.0), ")")
				elif not cells.has(key.call(Vector3(s.x, y, s.z))):
					q.transform = Transform3D(Basis.IDENTITY, origin + Vector3(s.x, y + Player.TALL * 0.5 + 0.12, s.z))
					print("      ", d, " floor ", y, " hits ", (space.collide_shape(q, 4) as Array).map(func(o): return o - origin))
	return {"cells": cells, "ladders": used}


# ------------------------------------------------------------------ their places on the map

func _place(some: Array) -> void:
	for n: int in some:
		var l: Dictionary = Lighthouses.all[n]
		var w := Vector2(l.at[0], l.at[1])
		var k := world.tile_of(w)
		var st := world.catalog.status(k)
		if st == MapCatalog.NONE:
			_wrong("%s: not on the map" % l.n)
			continue
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			print("  %s: its map isn't here" % l.n)
			continue
		var before: int = t.vec.get("buildings", []).size()
		var old := MapTileBuilder.height_at(t, w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y)
		var from := Time.get_ticks_usec()
		var res := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		var it: Dictionary = {}
		for e: Dictionary in t.get("lighthouses", []):
			if e.n == n:
				it = e
		if it.is_empty():
			_wrong("%s: not planned" % l.n)
			continue
		var wet: bool = l.has("base") and not l.base.has("land")
		var off := 0.0
		var road := INF
		var lines := CampgroundTest._lines(t)
		var edge := false
		for ring: PackedVector2Array in it.rings:
			for p in ring:
				edge = edge or p.x < 0.0 or p.y < 0.0 or p.x > 1000.0 or p.y > 1000.0
				off = maxf(off, absf(MapTileBuilder.height_at(t, p.x, p.y) - it.at.origin.y + float(l.get("base", {}).get("h", 0.0))))
				road = minf(road, CampgroundTest._road(lines, p, true))
		var hit := 0
		for b: Dictionary in t.vec.get("buildings", []):
			for ring: PackedVector2Array in it.rings:
				if InteriorBuilder._ring(b).size() > 2 and not Geometry2D.intersect_polygons(InteriorBuilder._ring(b), ring).is_empty():
					hit += 1
		if not wet and off > 0.3:
			_wrong("%s: the ground under it is up to %.1f m off" % [l.n, off])
		if road < 0.0:
			for ring: PackedVector2Array in it.rings:
				for p in ring:
					var best := INF
					var say := ""
					for i in 360:
						for d: float in [0.5, 1.0, 2.0, 3.0, 4.0, 6.0]:
							if d < best and CampgroundTest._road(lines, p + Vector2.from_angle(deg_to_rad(i)) * d, true) > 0.3:
								best = d
								say = "%.1f m to %d°" % [d, 90 + i]
					print("      corner ", p, " ", CampgroundTest._road(lines, p, true), ", free ", say)
			_wrong("%s: on a road" % l.n)
		if hit > 0:
			_wrong("%s: in %d buildings" % [l.n, hit])
		if edge:
			print("    %s reaches over the edge of its tile" % l.n)
		var water: Array = t.vec.get("water", []).map(func(o): return o.get("z"))
		print("  %s: %s, foot at %.1f (the ground was at %.1f, the water at %.1f, on the map %s), %d map buildings gone, %.0f m to a road, the tile takes %.0f ms" % [l.n, "in the water" if wet else "on land", it.at.origin.y, old, l.water, water.slice(0, 3), before - t.vec.get("buildings", []).size(), road, ms])
		if not res.get("piers", {}).is_empty():
			from = Time.get_ticks_usec()
			var pier := Piers.make_of(t, true)
			print("      its piers: %d triangles, %.0f ms; far away %d" % [pier.shape.get_faces().size() / 3, (Time.get_ticks_usec() - from) / 1000.0, Piers.make_of(t, false).far.surface_get_array_index_len(0) / 3])
		res.clear()


# ------------------------------------------------------------------ on foot

func _go(n: int) -> Dictionary:
	var l: Dictionary = Lighthouses.all[n]
	var at := Vector2(l.at[0], l.at[1])
	world.set_origin_near(at)
	world.load_now(at, 1)
	player.set_flying(true)
	player.global_position = world.to_scene(at, float(l.water) + 60.0)
	await _wait(0.4)
	var left := 4000
	while world.pending_count() > 0 and left > 0:
		left -= 1
		await get_tree().process_frame
		OS.delay_msec(3)
	var k := world.tile_of(at)
	if world._loaded.has(k):
		for e: Dictionary in world._loaded[k].lighthouses:
			if e.n == n:
				return {"e": e, "node": world._loaded[k].node, "there": (world._loaded[k].node as Node3D).global_transform * (e.at as Transform3D), "m": Lighthouses.model(n)}
	_wrong("%s: not there" % l.n)
	return {}


func _hits(g: Dictionary) -> String:
	var hits := []
	for q in player.get_slide_collision_count():
		var c := player.get_slide_collision(q)
		hits.append([g.there.affine_inverse() * c.get_position(), g.there.basis.inverse() * c.get_normal(), c.get_collider().name])
	return "at %s, in the way: %s" % [g.there.affine_inverse() * player.global_position, hits]


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)


func _look(at: Vector3) -> void:
	var d := at - (player.global_position + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3))


func _walk(goal: Vector3, time := 4.0, near_ := 0.18) -> bool:
	while time > 0.0:
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < near_:
			break
		player.set_look(atan2(-d.x, -d.z), 0.0)
		player.auto_move = Vector2(0, -0.6)
		await get_tree().physics_frame
		time -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	return time > 0.0


## Opens the door q of a light from where the player stands and goes through it.
func _through(g: Dictionary, q: int, inwards: bool) -> bool:
	var d: Dictionary = g.m.doors[q]
	var door: Transform3D = g.there * (d.at as Transform3D)
	var mid: Vector3 = door * Vector3(d.size.x * 0.5, 0.0, 0.0)
	var out := door.basis.z.normalized()
	if out.dot(player.global_position - mid) < 0.0:
		out = -out
	_look(mid + Vector3.UP * 1.1)
	await _wait(0.3)
	var prompt: String = main.gates.prompt(true)
	if prompt.contains("Open"):
		await _press(JOY_BUTTON_X)
		await _wait(1.4)
	elif not prompt.contains("Close"):
		_wrong("%s door %d: the prompt is '%s'" % [g.m.name, q, prompt])
		return false
	# (The gallery is narrow.)
	if not await _walk(mid - out * (0.75 if inwards else 0.45), 3.0):
		print("    ", _hits(g), " door ", g.there.affine_inverse() * mid)
		_wrong("%s door %d: can't get %s" % [g.m.name, q, "in" if inwards else "out"])
		return false
	return true


func _on_ladder(g: Dictionary, q: int, up: bool) -> bool:
	var l: Dictionary = g.m.ladders[q]
	_look(g.there * Vector3(l.p.x, (float(l.low) + 1.4) if up else float(l.rail) + 0.5, l.p.y))
	await _wait(0.3)
	var ladders: Ladders = main.ladders
	if not ladders.prompt(true).contains("Climb " + ("up" if up else "down")):
		_wrong("%s ladder %d: the prompt is '%s'" % [g.m.name, q, ladders.prompt(true)])
		return false
	await _press(JOY_BUTTON_X)
	var time := 40.0
	await _wait(0.5)
	while ladders.on and time > 0.0:
		player.auto_move = Vector2(0, -1.0 if up else 1.0)
		await get_tree().physics_frame
		time -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.3)
	var want: float = g.there.origin.y + (float(l.top) if up else float(l.low))
	if absf(player.global_position.y - want) > 0.6:
		_wrong("%s ladder %d: ends at %.1f, not %.1f" % [g.m.name, q, player.global_position.y - g.there.origin.y, want - g.there.origin.y])
		return false
	return true


## Into the tower, up to the lantern, out on the gallery and down again.
func _climb(n: int) -> void:
	var g := await _go(n)
	if g.is_empty():
		return
	var m: LighthouseKit.Light = g.m
	var start := _failed
	# The door of the tower is the one nearest to its middle.
	var tower := -1
	for q in m.doors.size():
		var p: Vector3 = (m.doors[q].at as Transform3D) * Vector3(m.doors[q].size.x * 0.5, 0.0, 0.0)
		if p.y < 1.0 and (tower < 0 or Vector2(p.x, p.z).length() < _off(m, tower)):
			tower = q
	var last := m.ladders.size() - 1
	if tower >= 0:
		var p: Vector3 = (m.doors[tower].at as Transform3D) * Vector3(m.doors[tower].size.x * 0.5, 0.0, 0.0)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		# (Out of the way of the door where there is room.)
		var room := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = Player.TALL
		room.shape = cap
		room.exclude = [player.get_rid()]
		for far: float in [1.45, 1.3, 1.15]:
			player.global_position = g.there * (p + out * far + Vector3.UP * 0.12)
			room.transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3.UP * Player.TALL * 0.5)
			if player.get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty():
				break
		player.set_flying(false)
		await _wait(0.4)
		if not await _through(g, tower, true):
			return
		for s in range(0, m.stairs.size(), 1):
			if not await _walk(g.there * m.stairs[s], 2.0, 0.3):
				print("    ", _hits(g), " on the way to ", m.stairs[s])
				_wrong("%s: stuck on the stairs at %.1f m, step %d of %d" % [m.name, player.global_position.y - g.there.origin.y, s, m.stairs.size()])
				return
	else:
		player.global_position = g.there * Vector3(0.0, 0.3, 1.0)
		player.set_flying(false)
		await _wait(0.5)
		if m.ladders.size() > 1 and m.ladders[last - 1].low > -0.5 and not await _on_ladder(g, last - 1, true):
			return
	if not await _on_ladder(g, last, true):
		return
	print("  %s: up at %.1f m" % [m.name, player.global_position.y - g.there.origin.y])
	# Out on the gallery.
	for q in m.doors.size():
		if ((m.doors[q].at as Transform3D).origin.y) > m.deck - 0.2:
			var p: Vector3 = (m.doors[q].at as Transform3D) * Vector3(m.doors[q].size.x * 0.5, 0.0, 0.0)
			var land: Vector3 = m.ladders[last].land
			var before := Vector3(p.x, 0, p.z).normalized() * (Vector2(land.x, land.z).length()) + Vector3.UP * m.deck
			await _walk(g.there * before, 3.0)
			if await _through(g, q, false):
				var r := Vector2(player.global_position.x - g.there.origin.x, player.global_position.z - g.there.origin.z).length()
				print("  %s: on the gallery, %.1f m from its middle" % [m.name, r])
				await _through(g, q, true)
	await _walk(g.there * (m.ladders[last].land as Vector3), 3.0)
	if await _on_ladder(g, last, false) and _failed == start:
		print("  %s: up and down again" % m.name)


## Along the pier, from the shore to the light.
func _pier_walk(n: int) -> void:
	var l: Dictionary = Lighthouses.all[n]
	Piers.load_list()
	var way: Array = Piers.ways.get(l.n, [])
	if way.is_empty() or l.base.has("land"):
		return
	var many := way.size() / 2
	var end := Vector2(way[-2], way[-1])
	player.set_flying(true)
	world.set_origin_near(end)
	var g := await _go_near(end)
	if not g:
		_wrong("%s: the shore isn't there" % l.n)
		return
	var top := world.surface_at(end, float(l.water) + float(l.base.h) + 1.2)
	player.global_position = world.to_scene(end, float(top[0]) + 0.15 if not top.is_empty() else world.height_at(end) + 0.15)
	player.set_flying(false)
	await _wait(0.5)
	var low := INF
	var foot: float = l.base.r
	if l.has("house"):
		foot = maxf(foot, -float(l.house.box[2]) + 0.6)
	var from := player.global_position.y - world.to_scene(end, 0.0).y - float(l.water)
	for q in range(many - 1, -1, -1):
		var goal := Vector2(way[q * 2], way[q * 2 + 1])
		var before := world.to_world(player.global_position)
		var parts := maxi(1, ceili(before.distance_to(goal) / 40.0))
		for e in parts:
			var spot := before.lerp(goal, float(e + 1) / parts)
			var there := world.to_scene(spot, 0.0)
			# (Up to the foot of the tower.)
			if spot.distance_to(Vector2(l.at[0], l.at[1])) < foot:
				var back := world.to_world(player.global_position) - Vector2(l.at[0], l.at[1])
				if back.length() < foot + 0.2:
					break
				spot = Vector2(l.at[0], l.at[1]) + back.normalized() * (foot - 0.2)
				there = world.to_scene(spot, 0.0)
			var aside := 0.0
			var last_ := Vector3.INF
			var time := 8.0 + player.global_position.distance_to(Vector3(there.x, player.global_position.y, there.z)) / 1.2
			while time > 0.0:
				there = world.to_scene(spot, 0.0)
				var d := there - player.global_position
				if Vector2(d.x, d.z).length() < 0.5:
					break
				player.set_look(atan2(-d.x, -d.z), 0.0)
				# (Round the posts of a catwalk.)
				if fmod(time, 1.0) > 0.984:
					aside = signf(-aside + 0.1) if player.global_position.distance_to(last_) < 0.5 else 0.0
					last_ = player.global_position
				player.auto_move = Vector2(aside * 0.5, 0.1 if aside != 0.0 else -1.0)
				await get_tree().physics_frame
				low = minf(low, player.global_position.y - there.y - float(l.water))
				time -= 1.0 / 60.0
			player.auto_move = Vector2.ZERO
			if time <= 0.0:
				var hits := []
				for c in player.get_slide_collision_count():
					hits.append([player.get_slide_collision(c).get_collider().name, player.get_slide_collision(c).get_normal()])
				_wrong("%s: stuck %.0f m from the light, %.1f m over the water %s" % [l.n, world.to_world(player.global_position).distance_to(Vector2(l.at[0], l.at[1])), player.global_position.y - world.to_scene(spot, 0.0).y - float(l.water), hits])
				return
	var high := player.global_position.y - world.to_scene(end, 0.0).y - float(l.water)
	print("  %s: from the shore (%.1f m over the water) to the light (%.1f m), never under %.1f m" % [l.n, from, high, low])
	if absf(high - float(l.base.h)) > 0.25 or low < 0.4:
		_wrong("%s: not up on its foot" % l.n)


func _go_near(w: Vector2) -> bool:
	world.load_now(w, 1)
	player.global_position = world.to_scene(w, 260.0)
	await _wait(0.4)
	var left := 4000
	while world.pending_count() > 0 and left > 0:
		left -= 1
		await get_tree().process_frame
		OS.delay_msec(3)
	return world._loaded.has(world.tile_of(w))


## The search finds it by its name, and one stands on firm ground looking at it.
func _arrival(n: int) -> void:
	var l: Dictionary = Lighthouses.all[n]
	var found := AddressBook.find(String(l.n).replace("(", "").replace(")", ""), Vector2(l.at[0], l.at[1]))
	var place: Array = found.filter(func(p): return p.get("lighthouse", -1) == n)
	if place.is_empty():
		_wrong("%s: the search doesn't find it" % l.n)
		return
	main.go_to_address(place[0])
	var left := 60.0
	while not main._going.is_empty() and left > 0.0:
		left -= 0.05
		OS.delay_msec(2)
		await _wait(0.05)
	await _wait(1.0)
	var there := world.to_scene(Vector2(l.at[0], l.at[1]), 0.0)
	var far := Vector2(player.global_position.x - there.x, player.global_position.z - there.z).length()
	print("  %s: found as number %d, %.1f m from it, %s, %.1f m over the water" % [l.n, found.find(place[0]) + 1, far, "standing" if player.is_on_floor() else "NOT standing", player.global_position.y - float(l.water)])
	if left <= 0.0 or not player.is_on_floor() or far > 30.0 or player.global_position.y < float(l.water) - 0.3:
		_wrong("%s: arrives badly" % l.n)


func _off(m: LighthouseKit.Light, q: int) -> float:
	var p: Vector3 = (m.doors[q].at as Transform3D) * Vector3(m.doors[q].size.x * 0.5, 0.0, 0.0)
	return Vector2(p.x, p.z).length()


# ------------------------------------------------------------------ pictures

func _views(n: int, args: Dictionary) -> void:
	var g := await _go(n) if not args.has("alone") else await _alone(n)
	if g.is_empty():
		return
	var l: Dictionary = Lighthouses.all[n]
	var m: LighthouseKit.Light = g.m
	var there: Transform3D = g.there
	var path := "%s_%s" % [String(args.path).replace(".png", "").replace(".jpg", ""), String(l.n).replace(" ", "_").replace("/", "").replace(".", "").replace("(", "").replace(")", "")]
	var high := m.box.end.y
	var wide := maxf(m.box.size.x, m.box.size.z)
	var mid := m.box.get_center()
	var turn := deg_to_rad(float(args.get("turn", "35")))
	for look: String in String(args.get("look", "out")).split(","):
		match look:
			"out", "far":
				var d := (maxf(high * 1.25, wide * 1.15) + 5.0) * (1.0 if look == "out" else 5.0)
				var eye := Vector3(mid.x + sin(turn) * d, 2.2, mid.z + cos(turn) * d)
				var w := there * eye
				var ground := world.height_at(world.to_world(w))
				if not is_nan(ground):
					w.y = maxf(ground, float(l.water)) + 2.0
				await _view(w, there * Vector3(mid.x * 0.6, high * 0.46, mid.z * 0.6), "%s_%s.png" % [path, look])
			"air":
				await _view(there * Vector3(mid.x + sin(turn) * (wide + high) * 0.8, high * 1.1, mid.z + cos(turn) * (wide + high) * 0.8), there * Vector3(mid.x, high * 0.35, mid.z), path + "_air.png")
			"pier":
				# The light and its pier from the lake, from above, and along the pier.
				var way: Array = Piers.ways.get(l.n, [])
				if way.size() > 3:
					var foot := there.origin
					var p := world.to_scene(Vector2(way[2], way[3]), foot.y)
					for q in range(2, way.size(), 2):
						p = world.to_scene(Vector2(way[q], way[q + 1]), foot.y)
						if p.distance_to(foot) > 45.0:
							break
					var d := (p - foot).normalized()
					var side_ := Vector3(-d.z, 0.0, d.x) * (1.0 if turn >= 0.0 else -1.0)
					await _view(foot + d * minf(p.distance_to(foot), 45.0) + Vector3.UP * 1.62, foot + Vector3.UP * high * 0.4, path + "_along.png")
					await _view(foot - d * 45.0 + side_ * 55.0 + Vector3.UP * 32.0, foot + d * 35.0, path + "_pier.png")
			"stairs":
				if m.stairs.size() > 14:
					var s: Vector3 = m.stairs[2]
					await _view(there * (s + Vector3.UP * 1.62), there * (m.stairs[9] + Vector3.UP * 2.0), path + "_stairs.png")
					s = m.stairs[-6]
					await _view(there * (s + Vector3.UP * 1.62), there * (m.stairs[-1] + Vector3.UP * 1.3), path + "_landing.png")
			"lantern":
				var land: Vector3 = m.ladders[-1].land
				await _view(there * (land * Vector3(1.15, 1, 1.15) + Vector3.UP * 1.62), there * Vector3(-land.x * 0.6, m.deck + 1.2, -land.z * 0.6), path + "_lantern.png")
			"gallery":
				var land: Vector3 = m.ladders[-1].land
				var o := Vector3(land.x, 0, land.z).normalized()
				await _view(there * (o * 4.5 + Vector3.UP * (m.deck + 2.4)), there * Vector3(0, m.deck + 1.0, 0), path + "_gallery.png")
			"rooms":
				if l.has("house"):
					var b: Array = l.house.box
					for q in int(l.house.f):
						var y := LighthouseKit.FLOOR + q * LighthouseHomes.STORY + 1.62
						await _view(there * Vector3(b[1] - 0.6, y, b[2] + 0.6), there * Vector3(b[0] + 1.5, y - 0.8, lerpf(b[2], b[3], 0.35)), "%s_room%d.png" % [path, q])
						await _view(there * Vector3(b[1] - 0.6, y, b[3] - 0.6), there * Vector3(b[0] + 1.5, y - 0.8, lerpf(b[2], b[3], 0.55)), "%s_front%d.png" % [path, q])


## Only the model, high over the map: much faster.
func _alone(n: int) -> Dictionary:
	for old in get_children():
		old.queue_free()
	_camera = Camera3D.new()
	_camera.fov = 65.0
	add_child(_camera)
	var node := Node3D.new()
	add_child(node)
	node.global_position = Vector3(0.0, 1500.0, 0.0)
	var t := {"lighthouses": [{"n": n, "at": Transform3D.IDENTITY, "rings": []}]}
	Lighthouses.show(node, Lighthouses.build(t, true, {}))
	await get_tree().process_frame
	return {"node": node, "there": node.global_transform, "m": Lighthouses.model(n)}


func _view(eye: Vector3, goal: Vector3, path: String) -> void:
	player.set_flying(true)
	if _camera != null:
		_camera.look_at_from_position(eye, goal)
		_camera.make_current()
	else:
		player.global_position = eye - Player.EYE
		_look(goal)
	await _wait(0.5 if _camera == null else 0.05)
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)
