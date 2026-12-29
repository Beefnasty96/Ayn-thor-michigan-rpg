class_name YardsTest
extends Node
## Automated check of front yards (FrontYards, YardKit), and pictures of them.
##   godot --headless --fixed-fps 60 -- --yards=1 --radius=0 --far=0 [--at=LON,LAT] [--count=12]
##       counts what the tile has, checks that nothing stands in a wall, on a driveway or before a door, and walks from streets to
##       front doors
##   godot -- --yards=views --shot=PREFIX --radius=0 --far=0 [--at=LON,LAT] [--what=home,air,top,drive:3,close:2,walk:1,bed:4,plants:4,thing:9,way:12] [--count=3] [--skip=0]
##       pictures of the nearest homes: any, from above, with a driveway (close: right before it) or a walk of a kind (FrontYards.SLABS...), with plants of a
##       kind (plants: right before them), or of a thing (YardKit), or one walk by its number (as in "stuck"). PREFIX_home0.png ...
##   godot -- --yards=kit --shot=FILE.png     all things there are, side by side
##   godot -- --yards=plants --shot=PREFIX    all kinds of garden plants, wild plants and crops, close
##   godot -- --yards=drives --shot=PREFIX    all kinds of driveways, side by side

var main: Node3D
var player: Player
var world: WorldStreamer
var k: Vector2i
var node: Node3D
var data: Dictionary
var homes: Array
## What hangs on trailers or lies on their roofs.
const ON_HOMES := [TrailerKit.DISH, TrailerKit.ROOF_TIRE, TrailerKit.VENT, TrailerKit.AWNING, TrailerKit.WIN_AWNING]

var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	k = world.tile_of(world.to_world(player.global_position))
	RenderingServer.render_loop_enabled = args.yards == "1"          # nobody looks while it loads
	var until := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < until and (not world._loaded.has(k) or world._loaded[k].ride.is_empty() or world.pending_count() > 0):
		player.velocity = Vector3.ZERO
		await get_tree().process_frame
		OS.delay_msec(3)
	node = world._loaded[k].node
	data = world._loaded[k].data
	homes = data.get("front_homes", [])
	if args.yards == "kit":
		await _kit(args)
	elif args.yards == "plants":
		await _plants(args)
	elif args.yards == "drives":
		await _drives(args)
	elif args.yards == "views":
		await _views(args)
	else:
		_count()
		await _walk(int(args.get("count", 12)))
		print("AUTOTEST yards: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _say(what: String, ok: bool) -> void:
	print("YARDS %s %s" % ["ok:" if ok else "FAILED:", what])
	if not ok:
		_failed += 1


func _count() -> void:
	var drives := {}
	var walks := {}
	var beds := {}
	for h: Dictionary in homes:
		drives[h.drive] = drives.get(h.drive, 0) + 1
		walks[h.walk] = walks.get(h.walk, 0) + 1
		beds[h.bed] = beds.get(h.bed, 0) + 1
	print("YARDS tile %s: %d homes; driveways by kind %s, walks %s, beds %s, %d trees planted" % [k, homes.size(), drives, walks, beds, data.get("planted", []).size()])
	var kinds := {}
	var bad := {}
	var occ: Dictionary = world._loaded[k].occ
	for mi: Node in node.get_children():
		if not mi is MultiMeshInstance3D or not mi.is_in_group("yards"):
			continue
		var kind: int = YardKit.meshes().find(mi.multimesh.mesh)
		kinds[kind] = kinds.get(kind, 0) + mi.multimesh.instance_count
		var b: PackedFloat32Array = mi.multimesh.buffer
		for q in range(0, b.size(), 16):
			var p := Vector2(b[q + 3], b[q + 11])
			if InteriorBuilder._inside_other(occ, p, -1) and kind != YardKit.FLAG and not kind in ON_HOMES:
				bad[kind] = bad.get(kind, 0) + 1
			elif kind < YardKit.EDGE and kind != YardKit.FLAG and not FrontYards.on_drive(data.yard_keep, p, FrontYards.STOOP) and FrontYards.crowded(data.yard_keep, p, 0.0, FrontYards.THING) and FrontYards.on_drive(data.yard_keep, p):
				bad[-kind - 1] = bad.get(-kind - 1, 0) + 1
	print("YARDS things by kind: %s" % kinds)
	_say("nothing in walls (or on driveways: -1 - kind, without what stands on porches, and weeds): %s" % bad, bad.is_empty())
	_say("there are walks, beds and driveways", homes.is_empty() or walks.size() > 1 and beds.size() > 1 and drives.size() > 1)


## From the sidewalk to the door.
func _walk(count: int) -> void:
	var ways: Array = data.get("front_ways", []).filter(func(w): return not w.has("h0"))
	var there := 0
	var tried := 0
	for n in range(0, ways.size(), maxi(1, ways.size() / maxi(1, count))):
		var pts: PackedVector2Array = ways[n].pts
		tried += 1
		player.global_position = _to3(pts[-1], MapTileBuilder.height_at(data, pts[-1].x, pts[-1].y) + 0.4)
		player.velocity = Vector3.ZERO
		await _wait(0.3)
		var q := pts.size() - 2
		var left := 0.0
		while q >= 0 and left < 14.0:
			var d := pts[q] - _here()
			if d.length() < 0.5:
				q -= 1
				continue
			d = d.normalized()
			player.set_look(atan2(-d.x, -d.y), 0.0)
			player.auto_move = Vector2(0, -1)
			var gate: Dictionary = main.gates.target
			if not gate.is_empty() and not main.gates.opened.has(gate.id):
				main.gates.toggle(gate)
				player.auto_move = Vector2.ZERO
				await _wait(0.6)
			await _wait(0.05)
			left += 0.05
		player.auto_move = Vector2.ZERO
		if q < 0:
			there += 1
		else:
			var at := []
			for c in player.get_slide_collision_count():
				var hit := player.get_slide_collision(c)
				at.append("%s %s" % [hit.get_collider().name, hit.get_normal().snappedf(0.1)])
			print("  stuck %.1f m before the door at %s, walk %d, against %s" % [_here().distance_to(pts[0]), world.catalog.world_to_lonlat(world.to_world(player.global_position)), n, at])
	_say("walked to %d of %d doors" % [there, tried], there >= tried - tried / 10)


func _wait(seconds: float) -> void:
	for _f in maxi(1, roundi(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _here() -> Vector2:
	var p := node.to_local(player.global_position)
	return Vector2(p.x, p.z)


func _to3(p: Vector2, y: float) -> Vector3:
	return node.to_global(Vector3(p.x, y, p.y))


# ------------------------------------------------------------------ pictures

func _look(from: Vector3, to: Vector3, file: String) -> void:
	RenderingServer.render_loop_enabled = false
	var d := (to - from).normalized()
	player.global_position = from - Vector3.UP * (player.camera.global_position.y - player.global_position.y)
	player.set_look(atan2(-d.x, -d.z), asin(d.y))
	var w := world.to_world(player.global_position)
	if world.has_surface(w):                             # as TreeTest takes it
		print("VIEW %s %.1f %.1f %.1f %.1f %.1f" % [file.get_file().get_basename(), w.x, w.y, -rad_to_deg(atan2(-d.x, -d.z)), rad_to_deg(asin(d.y)), player.global_position.y - world.height_at(w)])
	for _f in 2:
		await get_tree().process_frame
	while world.pending_count() > 0:
		await get_tree().process_frame
	main.cover.grow_now()
	world.trees.grow_now()
	RenderingServer.render_loop_enabled = true
	for _f in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if file.ends_with(".jpg"):
		img.save_jpg(file, 0.92)
	else:
		img.save_png(file)
	print("Saved %s  %s  %d triangles, %d draw calls" % [file, world.catalog.world_to_lonlat(world.to_world(from)), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _views(args: Dictionary) -> void:
	player.set_flying(true)
	player.set_process(false)
	player.set_physics_process(false)
	main.set_physics_process(false)
	main.hud.visible = false
	main.crosshair.visible = false
	var prefix: String = args.get("path", "yards")
	var here := _here()
	var count := int(args.get("count", 3))
	var skip := int(args.get("skip", 0))
	homes.sort_custom(func(a, b): return a.mid.distance_to(here) < b.mid.distance_to(here))
	for what in String(args.get("what", "home,air")).split(","):
		var a := what.split(":")
		var which := int(a[1]) if a.size() > 1 else -9
		var places := []                         # [what to look at, from where, how high]
		if a[0] == "way":
			var pts: PackedVector2Array = data.front_ways.filter(func(w): return not w.has("h0"))[which].pts
			var mid := pts[0].lerp(pts[-1], 0.5)
			places.append([_local3(mid), mid + (pts[-1] - pts[0]).normalized() * 0.5, maxf(8.0, pts[0].distance_to(pts[-1]) * 1.1)])
		elif a[0] == "thing":
			for p: Vector3 in _things_of(which):
				places.append([p + Vector3(0, 0.4, 0), Vector2(p.x, p.z) + Vector2(2.2, 2.6), 1.5])
		else:
			for h: Dictionary in homes.filter(func(h): return h.room > 4.0 and (a.size() < 2 or h[{"close": "drive", "plants": "bed"}.get(a[0], a[0])] == which)):
				var x := Vector2(h.f.y, -h.f.x)
				var g: Vector2 = h.mid + h.f * h.wall
				var y := MapTileBuilder.height_at(data, g.x, g.y)
				if a[0] == "close":
					var on: Vector2 = g + x * h.side
					places.append([_local3(on + h.f * (h.room - 4.2)), on + h.f * (h.room - 0.2) + x * 0.5, 1.75])
				elif a[0] == "plants":
					var near: Vector2 = h.mid + h.f * h.wall - x * 2.0
					places.append([_local3(near) + Vector3(0, 0.55, 0), near + h.f * 3.4 + x * 1.6, 1.6])
				elif a[0] == "top":
					places.append([Vector3(g.x, y, g.y) + Vector3(h.f.x, 0, h.f.y) * h.room * 0.7, g + h.f * h.room * 0.72, 13.0])
				elif a[0] == "air":
					places.append([Vector3(g.x, y, g.y) + Vector3(h.f.x, 0, h.f.y) * 3.0, g + h.f * 19.0 + x * 13.0, 15.0])
				else:
					var side := x * (1.0 if h.side >= 0.0 else -1.0)
					places.append([Vector3(g.x, y + 0.4, g.y) + Vector3(h.f.x, 0, h.f.y) * h.room * 0.42 + Vector3(side.x, 0, side.y) * 1.5, g + h.f * (h.room + 6.0) + side * 6.0, 2.3])
		for n in range(skip, mini(skip + count, places.size())):
			var p: Vector2 = places[n][1]
			await _look(_to3(p, MapTileBuilder.height_at(data, p.x, p.y) + places[n][2]), node.to_global(places[n][0]), "%s_%s%d.jpg" % [prefix, what.replace(":", ""), n])
		if places.size() <= skip:
			print("none ", what)


func _local3(p: Vector2) -> Vector3:
	return Vector3(p.x, MapTileBuilder.height_at(data, p.x, p.y), p.y)


func _things_of(kind: int) -> Array:
	var out := []
	for mi: Node in node.get_children():
		if mi is MultiMeshInstance3D and mi.is_in_group("yards") and mi.multimesh.mesh == YardKit.meshes()[kind]:
			var b: PackedFloat32Array = mi.multimesh.buffer
			for q in range(0, b.size(), 16):
				out.append(Vector3(b[q + 3], b[q + 7], b[q + 11]))
	return out


## All things on a table in the sky.
func _kit(args: Dictionary) -> void:
	var at := _table(40.0)
	var tints := {YardKit.MAILBOX: FrontYards.MAILBOXES[0], YardKit.BRICK_MAILBOX: FrontYards.BRICK[0], YardKit.CART: FrontYards.CARTS[0], YardKit.BIN: Color(0.16, 0.32, 0.58), YardKit.HYDRANT: FrontYards.HYDRANTS[0],
		YardKit.LAMP: Color(0.1, 0.1, 0.11), YardKit.BENCH: Color(0.52, 0.36, 0.23), YardKit.CHAIR: FrontYards.CHAIRS[2], YardKit.BUSH: FrontYards.GREEN[0], YardKit.BOX: FrontYards.GREEN[1], YardKit.CONE: FrontYards.GREEN[3],
		YardKit.HOSTA: FrontYards.HOSTAS[0], YardKit.FLOWERS: FrontYards.PETALS[0], YardKit.POT: FrontYards.PETALS[1], YardKit.TALL_GRASS: FrontYards.GRASSES[0], YardKit.BOULDER: FrontYards.STONES[0], YardKit.STONE: FrontYards.STONES[1],
		YardKit.WELL: FrontYards.STONES[2], YardKit.EDGE: FrontYards.BORDERS[2], YardKit.WHEEL: Color(0.46, 0.35, 0.25)}
	var parts := YardKit.Parts.new()
	for kind in YardKit.KINDS:
		var c := kind % 10
		var r := kind / 10
		parts.put(kind, Vector3(500.0 + (c - 4.5) * 1.9, 0, 500.0 + r * 2.6), Vector2(0.35, 1.0).normalized(), tints.get(kind, Color(0.7, 0.2, 0.18)))
	var holder := Node3D.new()
	main.add_child(holder)
	holder.global_position = at - Vector3(500, 0, 500)
	YardKit.show(holder, parts.done())
	await _look(at + Vector3(0, 5.2, 14.0), at + Vector3(0, 0.6, 3.2), args.get("path", "kit.png"))
	await _look(at + Vector3(-5.0, 2.6, 7.6), at + Vector3(-4.6, 0.6, 0.0), String(args.get("path", "kit.png")).get_basename() + "_a.jpg")
	await _look(at + Vector3(5.0, 2.6, 7.6), at + Vector3(4.6, 0.6, 0.0), String(args.get("path", "kit.png")).get_basename() + "_b.jpg")
	await _look(at + Vector3(-5.0, 2.6, 12.8), at + Vector3(-4.6, 0.6, 5.6), String(args.get("path", "kit.png")).get_basename() + "_c.jpg")
	await _look(at + Vector3(5.0, 2.6, 12.8), at + Vector3(4.6, 0.6, 5.6), String(args.get("path", "kit.png")).get_basename() + "_d.jpg")


## Plants on a table in the sky: a row of each garden kind with all its choices, indoor plants, wild plants and crops.
func _plants(args: Dictionary) -> void:
	var at := _table(80.0)
	var prefix: String = String(args.get("path", "plants")).get_basename()
	var parts := YardKit.Parts.new()
	var rows := [[YardKit.BUSH, PlantKit.SHRUBS, 1.3, FrontYards.GREEN], [YardKit.BOX, 5, 0.85, [FrontYards.GREEN[1]]], [YardKit.CONE, 2, 1.4, [FrontYards.GREEN[3]]],
		[YardKit.TALL_GRASS, PlantKit.GRASSES, 1.4, FrontYards.GRASSES], [YardKit.HOSTA, 3, 1.0, FrontYards.HOSTAS], [YardKit.FLOWERS, PlantKit.FLOWERS, 0.8, FrontYards.PETALS],
		[YardKit.POT, PlantKit.FLOWERS, 0.8, FrontYards.PETALS], [YardKit.WEED, 3, 0.5, FrontYards.WEEDS], [YardKit.DANDELION, 1, 0.5, FrontYards.WEEDS]]
	var x := 500.0
	var spots := []
	for r: Array in rows:
		var x0 := x
		for k: int in r[1]:
			parts.put(r[0], Vector3(x, 0, 500.0), Vector2(0.0, 1.0) if r[0] == YardKit.BOX else Vector2.from_angle(k * 1.3), r[3][k % r[3].size()], 1.0, 1.0, 1.0, (k + 0.5) / r[1] if r[0] != YardKit.BOX else 0.5)
			x += r[2]
		spots.append([(x0 + x - r[2]) * 0.5, x - x0])
		x += 1.2
	var holder := Node3D.new()
	main.add_child(holder)
	holder.global_position = at - Vector3(500.0 + (x - 500.0) * 0.5, 0, 500)
	YardKit.show(holder, parts.done())
	var hedge := MultiMeshInstance3D.new()
	hedge.multimesh = MultiMesh.new()
	hedge.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	hedge.multimesh.use_colors = true
	hedge.multimesh.use_custom_data = true
	hedge.multimesh.mesh = FenceKit.meshes()[FenceKit.HEDGE]
	hedge.multimesh.instance_count = 3
	for k in 3:
		hedge.multimesh.set_instance_transform(k, Transform3D(Vector3(2, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 0, 1), Vector3(500.0 + k * 2.0, 0, 495.0)))
		hedge.multimesh.set_instance_color(k, YardFences.tint(FenceKit.HEDGE, 3))
		hedge.multimesh.set_instance_custom_data(k, Color(2.0, 1.4, k * 2.0, 1.0 if k == 2 else 0.0))
	holder.add_child(hedge)
	var wild := GroundCover.show_all(holder, Vector3(500, 0, 508))
	var shots := {}
	# Indoors: big ones, small ones, cut flowers.
	var pots := StorageMaker.new()
	for q in 2:
		var kinds: Array = [IndoorPlants.BIG, IndoorPlants.SMALL][q]
		var size: float = [0.9, 0.36][q]
		for k in kinds.size():
			var p := Vector3(500.0 + (k - (kinds.size() - 1) * 0.5) * size, size * 0.2, 488.0 - q * 4.0)
			pots.turned(p.x, p.z, [Vector2(size * 0.15, 0), Vector2(size * 0.2, p.y), Vector2(0, p.y)], 12, Color(0.80, 0.74, 0.66, Skins.PLASTIC / 255.0))
			IndoorPlants.grow(pots, pots.rng, kinds[k], p, size * 0.42, size * [1.3, 0.8][q])
		shots["indoor%d" % q] = [Vector3(500, size * 0.4, 488.0 - q * 4.0), kinds.size() * size * 0.42]
	for k in 5:
		pots.at = Transform3D(Basis.IDENTITY, Vector3(499.2 + k * 0.4, 0, 480.0))
		pots._vase(Vector3.ZERO)
	pots.at = Transform3D.IDENTITY
	shots["indoor2"] = [Vector3(500, 0, 480), 0.8]
	FurnitureTest.add_meshes(pots, holder)
	for q in rows.size():
		shots["garden%d" % q] = [Vector3(spots[q][0], 0, 500), maxf(spots[q][1] * 0.40, 0.7)]
	shots["hedge"] = [Vector3(503, 0.4, 495), 2.8]
	for w: Array in wild:
		shots[w[0]] = [w[1], w[2] * 0.6]
	for name_: String in shots:
		if args.has("what") and not Array(String(args.what).split(",")).any(func(e): return name_.begins_with(e)):
			continue
		var c: Vector3 = holder.global_position + shots[name_][0] + Vector3(0, 0.25, 0)
		var far: float = shots[name_][1]
		await _look(c + Vector3(-far * 0.15, far * 0.55, far * 1.0), c, "%s_%s.png" % [prefix, name_])


func _table(wide: float) -> Vector3:
	player.set_flying(true)
	player.set_process(false)
	player.set_physics_process(false)
	main.set_physics_process(false)
	main.hud.visible = false
	main.crosshair.visible = false
	var at := player.global_position + Vector3(0, 60, 0)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(wide, wide)
	floor_.mesh = plane
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.24, 0.32, 0.14)
	green.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	floor_.material_override = green
	main.add_child(floor_)
	floor_.global_position = at
	return at


## Blacktop, gravel and concrete in all shapes, each 11 m long, with their weeds.
func _drives(args: Dictionary) -> void:
	var at := _table(190.0)
	var prefix: String = args.get("path", "drives")
	var acc := MapTileBuilder.Acc.new()
	var parts := YardKit.Parts.new()
	var kinds := [FrontYards.BLACKTOP, FrontYards.GRAVEL, FrontYards.SLABS, FrontYards.STRIPS, FrontYards.DIRT, FrontYards.BRICKS]
	for row in kinds.size():
		for c in 8:
			var style := c / 2
			var what: int = 2 if kinds[row] == FrontYards.DIRT else FrontYards.GRAVELS[c * 3 % 8][1] if kinds[row] == FrontYards.GRAVEL else 0
			var dw := {"kind": kinds[row], "look": c * 3, "age": 0.15 + 0.2 * style + 0.1 * (c % 2), "half": 1.6, "number": style + 4 * what + 16 * (c + row)}
			var x := 500.0 + (c - 3.5) * 4.0
			var y := 500.0 + row * 13.0
			var tex := FrontYards._surface(dw, 1.6, 4.0)
			var i0 := acc.v.size()
			for e: Vector2 in [Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(-1.6, 11), Vector2(1.6, 11)]:
				acc.add(Vector3(x - e.x, 0.02, y + e.y), Vector3.UP, tex[0], e, tex[1])
			acc.idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
			for w: Array in FrontYards._weeds(dw, PackedVector2Array([Vector2(x, y), Vector2(x, y + 11.0)]), 0.0, 11.0):
				parts.put(w[0], Vector3(w[1].x, 0.02, w[1].y), w[2], w[3], w[4])
	var holder := Node3D.new()
	main.add_child(holder)
	holder.global_position = at - Vector3(500, 0, 500)
	var flat := MeshInstance3D.new()
	flat.mesh = acc.mesh()
	flat.material_override = main.streamer.assets.yard_material
	holder.add_child(flat)
	YardKit.show(holder, parts.done())
	for row in kinds.size():
		if args.has("what") and not str(row) in String(args.what).split(","):
			continue
		for half in 2:
			var x := (half - 0.5) * 16.0
			await _look(at + Vector3(x, 4.2, row * 13.0 + 14.0), at + Vector3(x, 0.0, row * 13.0 + 5.6), "%s_%d%s.jpg" % [prefix, row, "ab"[half]])
