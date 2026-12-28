class_name FarmTest
extends Node
## Automated check of the farms.
##   godot --headless -- --radius=0 --far=0 --farm=scan --at=LON,LAT [--tiles=9] [--skip=0] [--type=gambrel] [--look=in]
##       which there are on the tiles around there, what building them takes, and where to stand for a picture of each barn (or of its inside)
##   godot --headless -- --radius=0 --far=0 --farm=cost --at=LON,LAT [--tiles=9]
##       milliseconds to build the tiles around there, near and far ones
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --farm=1 --at=LON,LAT [--count=20] [--skip=0] [--type=gambrel]
##       walks into every barn of that tile through all its doors, up and down the ladders, and looks whether everything can be searched

var main: Node3D
var player: Player
var world: WorldStreamer
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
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
	if args.farm == "cost":
		_build_cost(int(args.get("tiles", 9)))
	elif args.farm == "scan":
		_scan(int(args.get("tiles", 1)), int(args.get("skip", 0)), args.get("type", ""), args.get("look", "") == "in")
	else:
		await _visit(int(args.get("skip", 0)), int(args.get("count", 20)), args.get("type", ""))
	print("AUTOTEST farm: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST farm FAILED: ", what)


static func triangles(mesh: Mesh) -> int:
	return 0 if mesh == null else (mesh as ArrayMesh).surface_get_array_index_len(0) / 3


## The nth tile in rings around one.
static func ring(c: Vector2i, n: int) -> Vector2i:
	if n == 0:
		return c
	var r := ceili((sqrt(n + 1.0) - 1.0) * 0.5)
	var on := n - (2 * r - 1) * (2 * r - 1)
	var side := on / (2 * r)
	var o := on % (2 * r) - r
	return c + ([Vector2i(o, -r), Vector2i(r, o), Vector2i(-o, r), Vector2i(-r, -o)][side] as Vector2i)


func _build_cost(count: int) -> void:
	var c := world.tile_of(world.to_world(player.global_position))
	for lod: int in [MapTileBuilder.LOD_NEAR, MapTileBuilder.LOD_FAR]:
		var took := []
		for n in count + 1:
			var t := WorldStreamer._source(world.catalog, ring(c, maxi(n - 1, 0)))
			if t.is_empty():
				continue
			var us := Time.get_ticks_usec()
			MapTileBuilder.build(t, lod, world.assets.shared)
			if n > 0:                                    # the first one loads what they all share
				took.append((Time.get_ticks_usec() - us) / 1000.0)
		took.sort()
		print("AUTOTEST farm cost: %s tiles, middle %.0f ms, slowest %.0f ms, mean %.0f ms" % ["near" if lod == MapTileBuilder.LOD_NEAR else "far", took[took.size() / 2], took[-1], took.reduce(func(a, b): return a + b, 0.0) / took.size()])


func _scan(count: int, skip: int, only: String, inside: bool) -> void:
	var c := world.tile_of(world.to_world(player.global_position))
	var tally := {}
	var silos := {}
	var tiles := 0
	var farms := 0
	var slow := 0
	var worst := 0.0
	for n in range(skip, skip + count):
		var k := ring(c, n)
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		tiles += 1
		var res := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		var list: Array = t.get("farms", [])
		if list.is_empty():
			continue
		var us := Time.get_ticks_usec()
		Farmyards.prepare(t, {}, res.occ)
		var plan := Time.get_ticks_usec() - us
		us = Time.get_ticks_usec()
		var parts := FarmMachines.shells(t.farms, t, false)
		var draw := Time.get_ticks_usec() - us
		slow = maxi(slow, plan + draw)
		print("tile %d_%d: %d farms, plan %.1f ms, draw %.1f ms, triangles %d + %d" % [k.x, k.y, list.size(), plan / 1000.0, draw / 1000.0,
			parts.each.reduce(func(a, e): return a + triangles(e.near), 0), parts.each.reduce(func(a, e): return a + triangles(e.fine), 0)])
		for f: Dictionary in list:
			farms += 1
			for s: Dictionary in f.silos:
				silos[s.type] = silos.get(s.type, 0) + 1
			for b: Dictionary in f.barns:
				tally[b.type] = tally.get(b.type, 0) + 1
				if only != "" and b.type != only:
					continue
				us = Time.get_ticks_usec()
				var room := BarnInside.build(b, t)
				var ms := (Time.get_ticks_usec() - us) / 1000.0
				worst = maxf(worst, ms)
				# From in front of the door, a little to the side.
				var r: Dictionary = b.parts[0]
				var out: Vector2 = Farmyards.sides(r)[r["in"]][0]
				var eye: Vector2 = (r.c as Vector2) + out.rotated(0.55) * (float(r.hl) * 1.3 + 15.0)
				var lift := 2.4
				if inside:
					eye = (r.c as Vector2) + out * (float(Farmyards.sides(r)[r["in"]][2]) - 0.6) + out.orthogonal() * 0.6
					lift = b.floor + 1.7 - MapTileBuilder.height_at(t, eye.x, eye.y)
				var to := ((r.c as Vector2) - eye).normalized()
				print("  %s_%s %.1f %.1f %d -3 %.1f   # %s %.0f x %.0f, %d parts, floor %.1f over the ground, old %.2f, silos %d; inside %.1f ms, %d + %d triangles, %d to search, %d ladders" % [b.type, b.id, k.x * 1000 + eye.x, (k.y + 1) * 1000 - eye.y,
					roundi(fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)), lift, b.type, r.hl * 2.0, r.hw * 2.0, b.parts.size(), b.floor - b.low, b.old, f.silos.size(),
					ms, triangles(room.main), triangles(room.fine), room.containers.size(), room.ways.size()])
	print("AUTOTEST farm scan: %d tiles, %d farms, barns %s, silos %s, slowest %.1f ms, slowest inside %.1f ms" % [tiles, farms, tally, silos, slow / 1000.0, worst])


# ------------------------------------------------------------------ on foot

## Whoever goes away until the tile is gone and comes back finds the inside again.
func _come_back(k: Vector2i, list: Array) -> void:
	if list.is_empty():
		return
	var id: String = list[0].id
	var at := Vector3(list[0].parts[0].c.x, float(list[0].floor) + 30.0, list[0].parts[0].c.y)
	player.set_flying(true)
	for there: Vector3 in [at, at + Vector3(5000, 0, 0), at]:
		player.global_position = world.to_scene(Vector2(k.x * 1000.0 + there.x, (k.y + 1) * 1000.0 - there.z), there.y)
		await _wait(0.2)
		for _q in 3:
			while world.pending_count() > 0 or world.farms.pending() > 0:
				OS.delay_msec(2)
				await get_tree().process_frame
			world.update_interiors_now()
			await _wait(0.1)
		if there != at and world.is_loaded(k):
			_wrong("the tile is still there from 5 km away")
		if there == at and not world.farms.near().has(id):
			_wrong("%s has no inside, or none when one comes back" % id)

func _visit(skip: int, count: int, only: String) -> void:
	var k := world.tile_of(world.to_world(player.global_position))
	if not world._loaded.has(k):
		_wrong("no tile")
		return
	var list := []
	for f: Dictionary in world._loaded[k].data.get("farms", []):
		for b: Dictionary in f.barns:
			if only == "" or b.type == only:
				list.append(b)
	var doors := 0
	var ladders := 0
	var things := 0
	for b: Dictionary in list.slice(skip, skip + count):
		var node: Node3D = world._loaded[k].node
		player.set_flying(true)
		player.global_position = node.to_global(Vector3(b.parts[0].c.x, float(b.floor) + 30.0, b.parts[0].c.y))
		for _q in 200:
			world.update_interiors_now()
			await get_tree().physics_frame
			while world.farms.pending() > 0:
				OS.delay_msec(2)
				await get_tree().process_frame
			if world.farms._barns.has(b.id) and world.farms._barns[b.id].node != null:
				break
		if not world.farms.near().has(b.id):
			_wrong("%s has no inside: %s, %s pending, player at %s, tiles %s" % [b.id, world.farms._barns.keys(), world.farms.pending(), world.to_tile(k, player.global_position), world._loaded.keys()])
			continue
		await _wait(0.1)
		var it: Dictionary = world.farms._barns[b.id]
		for n in b.shapes.size():
			var s: Dictionary = b.shapes[n]
			var space := Farmyards.space(s.r, b.floor)
			for q in 4:
				for o: Dictionary in s.walls[q].holes:
					if not o.kind in ["slide", "roll", "walk", "swing", "way"]:
						continue
					doors += 1
					var side: Array = Farmyards.sides(s.r)[q]
					var out: Vector2 = side[0]
					var mid: Vector2 = (s.r.c as Vector2) + out * float(side[2]) + Vector2(-out.y, out.x) * -(float(o.t0) + float(o.t1)) * 0.5
					await _through(node, b, mid, out, "%s, part %d, side %d, %s %.1f x %.1f open %.2f" % [b.id, n, q, o.kind, o.t1 - o.t0, o.y1, o.open])
		for l: Dictionary in it.ways:
			ladders += 1
			var wrong := await _up_and_down(node, l)
			if wrong != "":
				_wrong("%s: ladder %s" % [b.id, wrong])
		for c: Dictionary in it.containers:
			things += 1
			var box: AABB = c.box
			var there: Transform3D = node.global_transform * (c.at as Transform3D)
			var found := false
			for far: float in [0.55, 0.85, 0.4]:
				for side: float in [0.0, -0.5, 0.5]:
					for back: float in [1.0, -1.0]:
						var local := Vector3(box.get_center().x + side, 0.05, (box.end.z + far) if back > 0.0 else box.position.z - far)
						found = found or player.fits(there * local) or player.fits(there * (local + Vector3(0, -0.5, 0)))
			if not found:
				print("  %s: %s can only be reached from the side" % [b.id, c.name])
	await _come_back(k, list)
	print("AUTOTEST farm visited: %d barns, %d doors, %d ladders, %d things to search" % [mini(list.size() - skip, count), doors, ladders, things])


func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet
	player.velocity = Vector3.ZERO
	var d := at - (feet + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 0.5))
	await _wait(0.2)


## From outside through a door.
func _through(node: Node3D, b: Dictionary, mid: Vector2, out: Vector2, what: String) -> void:
	var t: Dictionary = world._loaded[world.tile_of(world.to_world(player.global_position))].data
	var from := mid
	var fits := false
	for far: float in [6.0, 4.0, 3.0, 2.0, 1.4]:
		from = mid + out * far
		var y := MapTileBuilder.height_at(t, clampf(from.x, 0.0, 999.0), clampf(from.y, 0.0, 999.0))
		var top := world.surface_at(world.to_world(node.to_global(Vector3(from.x, 0, from.y))), float(b.floor) + 1.5)
		if not top.is_empty():
			y = maxf(y, top[0])
		await _stand(node.to_global(Vector3(from.x, y + 0.15, from.y)), node.to_global(Vector3(mid.x, float(b.floor) + 1.5, mid.y)))
		# Nothing between here and the door: another building, a silo.
		var sight := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.0, node.to_global(Vector3(mid.x + out.x * 1.3, float(b.floor) + 1.0, mid.y + out.y * 1.3)), 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
		sight.hit_back_faces = true
		fits = player.fits(player.global_position + Vector3.UP * 0.06) and (far < 1.5 or player.get_world_3d().direct_space_state.intersect_ray(sight).is_empty())
		if fits:
			break
	if not fits:
		_wrong("no room before the door: " + what)
		return
	var goal := node.to_global(Vector3(mid.x - out.x * 1.3, b.floor, mid.y - out.y * 1.3))
	var left := 6.0
	var against := "nothing"
	while left > 0.0:
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < 0.2:
			break
		player.set_look(atan2(-d.x, -d.z), 0.0)
		player.auto_move = Vector2(0, -0.7)
		await get_tree().physics_frame
		left -= 1.0 / 60.0
		for q in player.get_slide_collision_count():
			var hit := player.get_slide_collision(q)
			if absf(hit.get_normal().y) < 0.6:
				against = "%s at %s, looking %s" % [hit.get_collider().name, Farmyards.space(b.parts[0], b.floor).affine_inverse() * node.to_local(hit.get_position()), hit.get_normal()]
	player.auto_move = Vector2.ZERO
	await _wait(0.2)
	var feet := node.to_local(player.global_position)
	if left <= 0.0 or absf(feet.y - float(b.floor)) > 0.12:
		_wrong("not through the door, %.1f m short, %.2f over the floor: %s" % [Vector2(feet.x, feet.z).distance_to(mid - out * 1.3), feet.y - float(b.floor), what])
		print("    against ", against)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)


func _up_and_down(node: Node3D, l: Dictionary) -> String:
	var ladders: Ladders = main.ladders
	var i := Vector3(l["in"].x, 0, l["in"].y)
	var start := node.to_global(Vector3(l.body.x, float(l.low) + 0.12, l.body.y)) - i * 0.35
	if not player.fits(start):
		return "has no room at the bottom"
	await _stand(start, node.to_global(Vector3(l.p.x, float(l.low) + 1.5, l.p.y)))
	if ladders.prompt(true) == "":
		return "is not offered at the bottom"
	await _press(JOY_BUTTON_X)
	if not ladders.on:
		return "can't be held"
	for up: float in [-1.0, 1.0]:
		player.auto_move = Vector2(0, up)
		var left := (float(l.top) - float(l.low)) / Ladders.SPEED + 4.0
		while ladders.on and left > 0.0:
			await get_tree().physics_frame
			left -= 1.0 / 60.0
		player.auto_move = Vector2.ZERO
		await _wait(0.4)
		var feet := node.to_local(player.global_position)
		if ladders.on:
			ladders.leave()
			return "doesn't end"
		if up < 0.0:
			if feet.distance_to(l.land) > 0.35 or not player.is_on_floor():
				return "doesn't lead up: %s from where it should be" % (feet - (l.land as Vector3))
			if not player.fits(player.global_position + Vector3.UP * 0.05):
				return "leads to where one is stuck"
			await _stand(player.global_position, node.to_global(Vector3(l.p.x, float(l.rail) + 0.2, l.p.y)))
			if ladders.prompt(true) == "":
				var eye := player.eyes()
				var q := PhysicsRayQueryParameters3D.create(eye, node.to_global(Vector3(l.p.x, float(l.rail) + 0.9, l.p.y)), 1, [player.get_rid()])
				q.hit_back_faces = true
				var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
				return "is not offered up there, behind %s; feet %s from the landing, search %s, entry %s" % ["nothing" if hit.is_empty() else "%s at %s" % [hit.collider.name, node.to_local(hit.position) - (l.land as Vector3)], node.to_local(player.global_position) - (l.land as Vector3), main.searcher.target.get("name", main.searcher.target.keys()), main.entry.target.keys()]
			await _press(JOY_BUTTON_X)
			if not ladders.on:
				return "can't be held up there"
		elif absf(feet.y - float(l.low)) > 0.3:
			return "doesn't lead down again: %.2f over the floor" % (feet.y - float(l.low))
	return ""
