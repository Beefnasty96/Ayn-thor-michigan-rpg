class_name RoofTest
extends Node
## Automated check of the ladders to the roofs.
##   godot --headless -- --radius=0 --far=0 --roof=scan --at=LON,LAT [--tiles=9]
##       how many buildings nobody lives in have a way up, by kind, on tiles around there
##   godot --headless --fixed-fps 60 -- --roof=1 --at=LON,LAT [--count=40] [--kind=office|tower] [--inside=1] [--fallback=1]
##       goes up and down them with the buttons of the Thor
##   ... --roof=chains --chain=mcfatface|clownbitch|tacoshell|burgerqueen|allmart|weijer|speedball|vulvalean|weed_shops|gun_pawn|dealers [--count=8]
##       the same at the stores of a chain, spread over the map data on this machine
##   ... --roof=views --kind=KIND [--skip=N] [--inside=1] --shot=out.png       pictures

var main: Node3D
var player: Player
var world: WorldStreamer
var ladders: Ladders
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	ladders = main.ladders
	player.set_flying(true)
	await _wait(0.3)
	while world.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.roof == "scan":
		_scan(int(args.get("tiles", 1)))
	elif args.roof == "chains":
		await _chains(args)
	elif args.roof == "views":
		await _views(args)
	else:
		await _climb_all(args)
	print("AUTOTEST roof: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)


# ------------------------------------------------------------------ how many have one

func _scan(count: int) -> void:
	var c := world.tile_of(world.to_world(player.global_position))
	var tally := {}                       # kind -> [outside, inside, from a lower roof, none]
	var without := []
	var assets: Dictionary = world.assets.shared
	for n in count:
		var side := ceili(sqrt(count))
		var k := c + Vector2i(n % side - side / 2, n / side - side / 2)
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		var res := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, assets)
		var ways := {}
		for cell: Array in res.ladders.cells.values():
			for l: Dictionary in cell:
				ways[l.bi] = l
		var buildings: Array = t.vec.get("buildings", [])
		var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
		for bi in buildings.size():
			var b: Dictionary = buildings[bi]
			var plan: Dictionary = res.doors[bi]
			if not RoofAccess.is_public(b, plan, listings.get(bi, [])):
				continue
			var kind: String = plan.get("kind", "no inside: " + String(b.c))
			var way := 3
			if ways.has(bi):
				way = 0
			elif plan.has("roof"):
				var r := InteriorBuilder.build(b, t, plan)
				var l: Dictionary = r.get("ladder", {})
				way = 3 if l.is_empty() else 1 if l.hatch else 2
			var row: Array = tally.get(kind, [0, 0, 0, 0])
			row[way] += 1
			tally[kind] = row
			if way == 3:
				var m: Vector2 = InteriorBuilder._ring(b)[0]
				var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + m.x, (k.y + 1) * 1000.0 - m.y))
				without.append("%s %s %.5f,%.5f area %.0f high %.1f plan=%s" % [b.c, kind, ll.x, ll.y, absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))), float(b.t) - float(b.b), plan.has("roof")])
	var sum := [0, 0, 0, 0]
	for kind: String in tally:
		print("  %-32s outside %4d  inside %3d  instead %3d  none %3d" % ([kind] + tally[kind]))
		for q in 4:
			sum[q] += tally[kind][q]
	for w: String in without.slice(0, 60):
		print("  WITHOUT ", w)
	print("AUTOTEST roof scan: outside %d, inside %d, instead %d, none %d" % sum)


# ------------------------------------------------------------------ up and down

## All ladders of the loaded tiles, nearest first: [distance, tile, building, ladder or {} if inside]
func _all(kind: String, inside: bool, beyond := false) -> Array:
	var w := world.to_world(player.global_position)
	var out := []
	for k: Vector2i in world._loaded:
		var tile: Dictionary = world._loaded[k]
		if tile.lod != MapTileBuilder.LOD_NEAR:
			continue
		var here := world._local(k, w)
		if inside:
			for bi in tile.doors.size():
				var plan: Dictionary = tile.doors[bi]
				if plan.has("roof") and (kind == "" or plan.kind == kind):
					out.append([here.distance_to(plan.c), k, bi, {}])
		else:
			for cell: Array in tile.ladders.values():
				for l: Dictionary in cell:
					if l.bi < 0:         # (a gun tower, see JusticeExterior)
						if kind in ["", "tower"]:
							out.append([here.distance_to(l.body), k, l.bi, l])
						continue
					var b: Dictionary = tile.data.vec.buildings[l.bi]
					var chain: String = "mcf" if b.has("mcf") else "amt" if b.has("amt") else "vv" if b.has("vv") else ""
					if kind == "" or tile.doors[l.bi].get("kind", b.c) == kind or (chain != "" and (kind == "chain" or kind == chain)):
						out.append([here.distance_to(l.body), k, l.bi, l])
	# (On the next tile, which isn't there, one would hover.)
	out = out.filter(func(e): return beyond or e[3].is_empty() or Rect2(3, 3, 994, 994).has_point(e[3].body))
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func _world_of(e: Array) -> Vector2:
	return Vector2(e[1].x * 1000.0 + e[3].body.x, (e[1].y + 1) * 1000.0 - e[3].body.y)


func _inside_of(k: Vector2i, bi: int) -> Dictionary:
	var d := world.door_of(k, bi)
	player.set_flying(true)
	player.global_position = world.to_scene(Vector2(k.x * 1000.0 + d.c.x - d.in.x * 2.0, (k.y + 1) * 1000.0 - d.c.y + d.in.y * 2.0), float(d.floor) + 1.0)
	world.update_interiors_now()
	for _q in 3000:
		await get_tree().process_frame
		OS.delay_msec(3)
		var it: Dictionary = world._interiors.get(Openings.key_of(k, bi), {})
		if it.has("windows") and world.interiors_pending() == 0 and (it.get("homes", []).is_empty() or it.has("furniture") or it.has("containers")):
			return it
	return {}


func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet
	player.velocity = Vector3.ZERO
	var d := at - (feet + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.0, 0.3))
	await _wait(0.2)


## "" or what went wrong.
func _up_and_down(k: Vector2i, l: Dictionary) -> String:
	var node: Node3D = world._loaded[k].node
	var i := Vector3(l["in"].x, 0, l["in"].y)
	var start := node.to_global(Vector3(l.body.x, float(l.low) + 0.25, l.body.y)) - i * 0.45
	if not player.fits(start):
		start += i * 0.45
		if not player.fits(start):
			return "no room at the bottom"
	await _stand(start, node.to_global(Vector3(l.p.x, float(l.low) + 1.5, l.p.y)))
	if ladders.prompt(true) == "":
		return "not offered at the bottom"
	await _press(JOY_BUTTON_X)
	if not ladders.on:
		return "doesn't take hold"
	var high := float(l.top) - float(l.low)
	player.auto_move = Vector2(0, -1)
	var left := high / Ladders.SPEED + 3.0
	while ladders.on and left > 0.0:
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.5)
	var feet := node.to_local(player.global_position)
	if ladders.on or feet.distance_to(l.land) > 0.9 or not player.is_on_floor():
		return "not on the roof: %s from where it should be, on floor %s" % [feet - l.land, player.is_on_floor()]
	if not player.fits(player.global_position + Vector3.UP * 0.05):
		return "stuck on the roof"
	await _stand(player.global_position, node.to_global(Vector3(l.p.x, float(l.rail) + 0.5, l.p.y)))
	if ladders.prompt(true) == "":
		return "not offered on the roof"
	await _press(JOY_BUTTON_X)
	if not ladders.on:
		return "doesn't take hold on the roof"
	player.auto_move = Vector2(0, 1)
	left = high / Ladders.SPEED + 4.0
	while ladders.on and left > 0.0:
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.4)
	feet = node.to_local(player.global_position)
	if ladders.on or absf(feet.y - float(l.low)) > 0.9 or not player.is_on_floor():
		return "not down again: %.2f over the bottom, on floor %s" % [feet.y - float(l.low), player.is_on_floor()]
	return ""


## A takes hold as well, and on the way up lets go.
func _let_go(k: Vector2i, l: Dictionary) -> String:
	var node: Node3D = world._loaded[k].node
	var i := Vector3(l["in"].x, 0, l["in"].y)
	await _stand(node.to_global(Vector3(l.body.x, float(l.low) + 0.25, l.body.y)) - i * 0.3, node.to_global(Vector3(l.p.x, float(l.low) + 1.5, l.p.y)))
	await _press(JOY_BUTTON_A)
	if not ladders.on:
		return "A doesn't take hold"
	player.auto_move = Vector2(0, -1)
	await _wait(0.35 if l.hatch else 0.9)
	player.auto_move = Vector2.ZERO
	var high := node.to_local(player.global_position).y - float(l.low)
	await _press(JOY_BUTTON_A)
	if ladders.on or high < 0.3:
		return "A doesn't let go, %.2f m up" % high
	await _wait(0.8)
	if not player.is_on_floor() or node.to_local(player.global_position).y - float(l.low) > 0.4:
		return "didn't fall"
	return ""


func _climb_all(args: Dictionary) -> void:
	var inside := args.has("inside")
	var list := _all(args.get("kind", ""), inside)
	var count := mini(int(args.get("count", 40)), list.size())
	var ok := 0
	var step := maxi(1, list.size() / maxi(count, 1))
	for n in count:
		var e: Array = list[n * step]
		var l: Dictionary = e[3]
		if inside:
			var it: Dictionary = await _inside_of(e[1], e[2])
			l = it.get("ladder", {})
			if l.is_empty():
				_failed += 1
				print("AUTOTEST roof FAILED: no ladder in %s %d" % [e[1], e[2]])
				continue
		else:
			player.set_flying(true)
			player.global_position = world._loaded[e[1]].node.to_global(Vector3(l.body.x, float(l.low) + 1.0, l.body.y))
			await _wait(0.1)
		var wrong: String = await _up_and_down(e[1], l)
		if wrong == "" and n == 0:
			wrong = await _let_go(e[1], l)
		if wrong == "":
			ok += 1
		else:
			_failed += 1
			var ll: Vector2 = main._world_to_lonlat(Vector2(e[1].x * 1000.0 + l.p.x, (e[1].y + 1) * 1000.0 - l.p.y))
			print("AUTOTEST roof FAILED: %s: %s building %d at %.5f,%.5f, %s, %.1f m high, hatch %s" % [wrong, e[1], e[2], ll.x, ll.y,
				"tower" if e[2] < 0 else world._loaded[e[1]].doors[e[2]].get("kind", world._loaded[e[1]].data.vec.buildings[e[2]].c), float(l.top) - float(l.low), l.hatch])
		if ladders.on:
			ladders.leave()
	print("AUTOTEST roof climbed: %d of %d (there are %d)" % [ok, count, list.size()])


## A store may share its building with others that take the roof hatch.
func _chains(args: Dictionary) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % args.chain))
	var here := []
	for s: Variant in data.get("stores", data.get("shops", [])):
		var w := Vector2(s[0], s[1])
		if world.catalog.status(world.tile_of(w)) == MapCatalog.TILE:
			here.append(w)
	var count := mini(int(args.get("count", 8)), here.size())
	var ok := 0
	for n in count:
		var w: Vector2 = here[n * here.size() / count]
		player.set_flying(true)
		world.set_origin_near(w)
		player.global_position = world.to_scene(w, 400.0)
		world.load_now(w, 0)
		await _wait(0.1)
		player.global_position = world.to_scene(w, world.height_at(w) + 1.0)
		var near := _all("chain", false, true).filter(func(e): return e[0] < 260.0)
		if not near.is_empty() and world.tile_of(_world_of(near[0])) != near[0][1]:
			world.load_now(_world_of(near[0]), 0)          # it stands on the next tile
			await _wait(0.1)
		var wrong := "no ladder"
		if not near.is_empty():
			wrong = await _up_and_down(near[0][1], near[0][3])
		else:
			var k := world.tile_of(w)
			var bs: Array = world._loaded[k].data.vec.buildings
			var shared := _all("", true).filter(func(e): return e[0] < 130.0 and (bs[e[2]].has("mcf") or bs[e[2]].has("vv")))
			if not shared.is_empty():
				var l: Dictionary = (await _inside_of(k, shared[0][2])).get("ladder", {})
				wrong = "no ladder inside" if l.is_empty() else await _up_and_down(k, l)
		if ladders.on:
			ladders.leave()
		if wrong == "":
			ok += 1
		else:
			_failed += 1
			var ll: Vector2 = main._world_to_lonlat(w)
			print("AUTOTEST roof FAILED: %s: %s at %.5f,%.5f %s" % [wrong, args.chain, ll.x, ll.y, "" if near.is_empty() else "off %.2f" % near[0][3].off])
			if near.is_empty():
				for b: Dictionary in world._loaded[world.tile_of(w)].data.vec.buildings:
					if b.has("amt") or b.has("mcf") or b.has("vv"):
						print("    building at ", InteriorBuilder._ring(b), " store at ", world._local(world.tile_of(w), w), " high ", b.t - b.b)
	print("AUTOTEST roof %s: %d of %d (%d here)" % [args.chain, ok, count, here.size()])


# ------------------------------------------------------------------ pictures

func _views(args: Dictionary) -> void:
	var path: String = args.path
	var list := _all(args.get("kind", ""), args.has("inside"))
	if list.is_empty():
		print("none")
		return
	var e: Array = list[int(args.get("skip", 0)) % list.size()]
	var l: Dictionary = e[3]
	if args.has("inside"):
		l = (await _inside_of(e[1], e[2])).get("ladder", {})
	else:
		player.global_position = world._loaded[e[1]].node.to_global(Vector3(l.body.x, float(l.low) + 1.0, l.body.y))
		await _wait(0.5)
		while world.pending_count() > 0:
			await get_tree().process_frame
		await _inside_wait()
	var node: Node3D = world._loaded[e[1]].node
	var i := Vector3(l["in"].x, 0, l["in"].y)
	var side := i.cross(Vector3.UP)
	var foot := node.to_global(Vector3(l.body.x, float(l.low), l.body.y))
	var up := float(l.top) - float(l.low)
	print("view of %s %s: %.1f m, hatch %s" % [e[1], e[2], up, l.hatch])
	player.set_flying(true)
	if not l.hatch:
		await _shoot(foot - i * (up * 0.9 + 4.0) + side * (up * 0.5 + 2.0), foot + Vector3.UP * up * 0.5, path, "_far")
	else:
		await _shoot(foot - i * 0.9 + side * 0.4 - Vector3.UP * 0.1, foot + Vector3.UP * 1.7 + i * 0.4, path, "_room")
		var land := node.to_global(l.land)
		var from := land + (land - foot) * Vector3(1, 0, 1) * 1.6 - Vector3.UP * 0.1
		await _shoot(from, node.to_global(Vector3(l.p.x, float(l.rail), l.p.y)), path, "_hatch")
	player.set_flying(false)
	player.set_third_person(true)
	await _stand(foot + Vector3.UP * 0.1 - i * 0.2, foot + i * 2.0 + Vector3.UP * 1.6)
	await _press(JOY_BUTTON_X)
	player.auto_move = Vector2(0, -1)
	await _wait(minf(1.2, up / Ladders.SPEED * 0.5))
	player.auto_move = Vector2.ZERO
	player.set_look(player.rotation.y + 0.9, -0.05)
	await _wait(0.4)
	await main._save_view(path.replace(".png", "_climb.png"))
	player.set_third_person(false)
	player.set_look(atan2(-i.x, -i.z), 0.5)
	await _wait(0.2)
	await main._save_view(path.replace(".png", "_look.png"))
	player.auto_move = Vector2(0, -1)
	while ladders.on:
		await get_tree().physics_frame
	player.auto_move = Vector2.ZERO
	await _wait(0.6)
	var to := node.to_global(Vector3(l.p.x, float(l.rail) + 0.3, l.p.y)) - player.global_position
	player.global_position -= Vector3(to.x, 0, to.z).normalized() * 1.2
	player.set_look(atan2(-to.x, -to.z), -0.35)
	await _wait(0.3)
	await main._save_view(path.replace(".png", "_roof.png"))


func _inside_wait() -> void:
	world.update_interiors_now()
	for _q in 2000:
		await get_tree().process_frame
		if world.interiors_pending() == 0:
			break


## A picture from a place, looking at another.
func _shoot(eye: Vector3, at: Vector3, path: String, name_: String) -> void:
	player.global_position = eye
	var d := at - (eye + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.3)
	await main._save_view(path.replace(".png", name_ + ".png"))
