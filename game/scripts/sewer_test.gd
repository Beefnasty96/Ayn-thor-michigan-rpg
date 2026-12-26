class_name SewerTest
extends Node
## Checks of the sewers, manholes and bunkers.
##   --sewer=scan --at=LON,LAT [--count=4] [--out=DIR]    (headless) plans the tiles around there and checks them
##   --sewer=1 --at=LON,LAT [--count=3] [--skip=N]        (headless, --fixed-fps 60) with the buttons of the Thor: pries manholes
##       open, climbs down, walks to the next chamber and up into basements
##   --sewer=bunkers --at=LON,LAT [--count=3] [--skip=N]  (headless, --fixed-fps 60) ... finds hatches, climbs down, goes into every room
##   --sewer=bunker --at=LON,LAT --shot=out.png [--kind=army] [--skip=N]     pictures of a bunker
##   --sewer=basement --at=LON,LAT --shot=out.png [--skip=N]     pictures of a drain in a basement, from above and from below
##   --sewer=bar --at=LON,LAT --shot=out.png              pictures of the pry bar in the hands
##       (pictures: --lamp=1 with the flashlight, --only=NAME,NAME some of them)
##   --sewer=views --at=LON,LAT --shot=out.png [--skip=N] [--only=street,chamber]     pictures of a manhole and what is below it

var main: Node3D
var player: Player
var world: WorldStreamer
var _bad := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	player.set_flying(true)
	for _f in 10:
		await get_tree().physics_frame
	match String(args.sewer):
		"scan":
			_scan(args)
		"views":
			await _views(args)
		"bunker":
			await _bunker_views(args)
		"basement":
			await _basement_views(args)
		"bar":
			await _bar_views(args)
		"bunkers":
			await _bunkers(args)
		_:
			await _play(args)
	print("AUTOTEST sewer %s: %s" % [args.sewer, "FAILED, %d problems" % _bad if _bad > 0 else "all ok"])
	get_tree().quit(1 if _bad > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print("SEWER %s: %s" % ["ok" if ok else "PROBLEM", what])


func _scan(args: Dictionary) -> void:
	var count := int(args.get("count", 1))
	var c := world.tile_of(world.to_world(player.global_position))
	var ends := {}
	for n in count:
		var side := ceili(sqrt(count))
		var k := c + Vector2i(n % side - side / 2, n / side - side / 2)
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		AllMart.level(t)
		Hospital.level(t)
		Mall.level(t)
		var buildings: Array = t.vec.get("buildings", [])
		var occ := InteriorBuilder.building_grid(buildings)
		var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
		var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
		var plans := []
		for bi in buildings.size():
			plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
		var t0 := Time.get_ticks_usec()
		var s := Sewers.plan(t, occ, plans)
		t["layers"] = GroundPaint.layers(t, 1)
		var bunkers := Bunkers.plan(t, occ, plans, s)
		var took := (Time.get_ticks_usec() - t0) / 1000.0
		var long := 0.0
		var steep := 0.0
		var shallow := INF
		var bad := []
		for e: Dictionary in s.edges:
			long += Sewers._length(e.pts)
			for q in e.pts.size():
				var top: float = MapTileBuilder.height_at(t, clampf(e.pts[q].x, 0, 1000), clampf(e.pts[q].y, 0, 1000)) - e.z[q]
				shallow = minf(shallow, top)
				if q > 0:
					steep = maxf(steep, absf(e.z[q] - e.z[q - 1]) / maxf(e.pts[q].distance_to(e.pts[q - 1]), 0.01))
					if e.pts[q].distance_to(e.pts[q - 1]) < 0.05 or (e.pts[q] - e.pts[q - 1]).dot(e.pts[mini(q + 1, e.pts.size() - 1)] - e.pts[q]) < 0.0:
						bad.append(e.pts[q].round())
		var chambers: int = s.nodes.filter(func(o): return not o.has("border") and not o.has("small")).size()
		print("SEWER tile %s: %.0f m, %d chambers, %d manholes, %d basements, %d over the border, %.0f ms, slope %.2f, least depth %.1f, bad points %s" % [k, long, chambers, s.covers.size(), s.links.size(), s.ends.size(), took, steep, shallow, bad])
		print("SEWER bunkers: %s, of %d basements" % [bunkers.map(func(b): return "%s %s %.0f m down at %s" % [b.id, b.kind, float(b.top) - float(b.z), main._world_to_lonlat(Vector2(k.x * 1000.0 + b.p.x, (k.y + 1) * 1000.0 - b.p.y))]), plans.filter(func(p): return p.has("cellar")).size()])
		_check(s.edges.is_empty() or (steep < 0.45 and shallow > 6.5 and bad.is_empty()), "slopes, depth and bends")
		for e: Dictionary in s.ends:
			var key := Vector2i(((e.p as Vector2) + Vector2(k.x, -k.y) * 1000.0).round())
			if ends.get(key) != null:
				if absf(float(ends[key]) - float(e.z)) > 0.02:
					_check(false, "heights differ at the border %s" % key)
				ends[key] = null
			else:
				ends[key] = e.z
		if args.has("out"):
			var f := FileAccess.open("%s/%d_%d.json" % [args.out, k.x, k.y], FileAccess.WRITE)
			f.store_string(JSON.stringify({"nodes": s.nodes.map(func(o): return [o.p.x, o.p.y, o.z, o.get("rc", 0.0), o.has("border"), o.has("ladder"), o.has("small")]),
				"edges": s.edges.map(func(e): return Array(e.pts).map(func(p): return [p.x, p.y])),
				"roads": t.vec.roads.filter(func(r): return r.c in Sewers.ROADS).map(func(r): return r.p),
				"links": s.links.map(func(l): return Array(occ.rings[l.bi]).map(func(p): return [p.x, p.y]))}))
	print("SEWER border crossings that match: %d, with nothing on the other side (or outside of this test): %d" % [ends.values().count(null), ends.size() - ends.values().count(null)])


# ------------------------------------------------------------------ helpers

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Until everything near the player is built.
func _settle() -> void:
	world.under._timer = 0.0
	world._update_interiors()
	RenderingServer.render_loop_enabled = false      # frames nobody saves needn't be drawn
	var until := Time.get_ticks_msec() + 45000        # (a tower takes that long)
	var frames := 0
	while Time.get_ticks_msec() < until:
		frames += 1
		await get_tree().process_frame
		if frames > 3 and world.interiors_pending() == 0 and world.pending_count() == 0:
			break
	for _q in 3:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true


## All of one kind of thing in the loaded tiles, nearest first: [[distance, tile, number], ...]
func _all(what: String) -> Array:
	var out := []
	for k: Vector2i in world._loaded:
		var tile: Dictionary = world._loaded[k]
		var list: Array = tile.bunkers if what == "bunkers" else tile.sewers.get(what, [])
		var here := world.to_tile(k, player.global_position)
		for n in list.size():
			out.append([Vector2(here.x, here.z).distance_to(list[n].p), k, n])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func _face(at: Vector3) -> void:
	var d := at - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


## A picture with the eyes at one place, looking at another.
func _shoot(eye: Vector3, at: Vector3, args: Dictionary, name_: String) -> void:
	if args.has("only") and not name_ in String(args.only).split(","):
		return
	player.set_flying(true)
	player.global_position = eye - Player.EYE
	_face(at)
	await _settle()
	player.lamp.visible = args.has("lamp") and world.daylight_at(eye) < 0.5       # (player.daylight is 1 while flying)
	await _save(args, name_)


func _save(args: Dictionary, name_: String) -> void:
	main.hud.visible = false
	for _f in 5:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(String(args.path).replace(".png", "_%s.png" % name_))


func _views(args: Dictionary) -> void:
	var list := _all("covers")
	if list.is_empty():
		_check(false, "no manhole here")
		return
	var e: Array = list[int(args.get("skip", 0))]
	var k: Vector2i = e[1]
	var s: Dictionary = world._loaded[k].sewers
	var c: Dictionary = s.covers[e[2]]
	var n: Dictionary = s.nodes[c.node]
	var node: Node3D = world._loaded[k].node
	var to := func(p: Vector2, z: float) -> Vector3: return node.to_global(Vector3(p.x, z, p.y))
	var o: Dictionary = world.under._covers[k].filter(func(x): return x.p == c.p)[0]
	var i: Vector2 = n.ladder["in"]
	var hole: Vector3 = to.call(c.p, c.z)
	print("view of %s %s at %s: %s" % [k, e[2], main._world_to_lonlat(world.to_world(hole)), n.name])
	await _shoot(to.call(c.p - i * 2.0, float(c.z) + 1.7), hole, args, "shut")
	world.under.turn(o, true)
	await _wait(1.2)
	await _shoot(to.call(c.p - i * 1.7, float(c.z) + 1.7), hole, args, "street")
	await _shoot(to.call(c.p - i * 0.75, float(c.z) + 1.5), hole - Vector3.UP * 3.0, args, "down")
	var z: float = n.z
	await _shoot(to.call(n.p - i * 2.2, z + 1.65), to.call(c.p, z + 1.5), args, "chamber")
	await _shoot(to.call(c.p - i * 0.35, z + 1.6), to.call(c.p, z + 8.0), args, "up")
	for w in n.ways.size():
		var way: Dictionary = n.ways[w]
		var d: Vector2 = way.dir
		var on: String = "pass%d" % w if way.has("pass") else "tunnel%d" % w
		await _shoot(to.call(n.p - d * 1.6, z + 1.65), to.call(n.p + d * 6.0, z + 1.3), args, on)
	for w: Dictionary in n.ways:
		if w.has("edge"):
			var edge: Dictionary = s.edges[w.edge]
			var q: int = edge.pts.size() / 2
			var side: Vector2 = edge.side[q] * 0.68
			await _shoot(to.call(edge.pts[q] + side, float(edge.z[q]) + 1.65), to.call(edge.pts[q + 1 if q + 1 < edge.pts.size() else q - 1] + side * 0.4, float(edge.z[q]) + 1.4), args, "inside")
			break


func _bunker_views(args: Dictionary) -> void:
	var list := _all("bunkers").filter(func(e): return world._loaded[e[1]].bunkers[e[2]].kind == args.get("kind", "army"))
	if list.is_empty():
		_check(false, "no such bunker here")
		return
	var e: Array = list[int(args.get("skip", 0))]
	var b: Dictionary = world._loaded[e[1]].bunkers[e[2]]
	var node: Node3D = world._loaded[e[1]].node
	var to := func(p: Vector2, z: float) -> Vector3: return node.to_global(Vector3(p.x, z, p.y))
	var i: Vector2 = b["in"]
	print("view of %s %s at %s" % [b.id, b.kind, main._world_to_lonlat(world.to_world(to.call(b.p, b.top)))])
	var top: Vector3 = to.call(b.p, b.top)
	if b.has("cellar"):
		player.set_flying(true)
		player.global_position = to.call(b.p - i * 1.4, float(b.top) + 0.1)
		await _settle()
	await _shoot(to.call(b.p - i * 1.5 + (b.side as Vector2) * 0.5, float(b.top) + 1.6), top, args, "hidden")
	if not b.has("cellar"):
		await _shoot(to.call(b.p - i * 7.0 + (b.side as Vector2) * 5.0, float(b.top) + 2.2), top + Vector3.UP * 0.4, args, "far")
	var o: Dictionary = world.under.cover(b.id)
	if o.is_empty():
		_check(false, "its hatch isn't there")
		return
	if o.kind == "trap":
		world.under.pull_rug(o)
		await _wait(1.2)
		await _shoot(to.call(b.p - i * 1.5 + (b.side as Vector2) * 0.5, float(b.top) + 1.6), top, args, "rug")
	world.under.turn(o, true)
	await _wait(1.2)
	await _shoot(to.call(b.p - i * 1.5 + (b.side as Vector2) * 0.5, float(b.top) + 1.6), top, args, "open")
	var fr := InteriorBuilder.Frame.new(b.ring)
	for r: Array in Bunkers.PLANS[b.kind].rooms:
		var box := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]) if r[4] != "bk_main" else Bunkers._main(b.kind)
		var a := 0 if box.size.x > box.size.y else 1
		var eye := box.position + Vector2(0.5, 0.5)
		var far := box.end - Vector2(0.9, 0.9)
		if r[4] == "bk_main":
			eye = Vector2(box.end.x - 0.5, box.position.y + (4.0 if b.kind == "army" else 0.6))
			far = Vector2(box.position.x + 0.8, box.end.y - 0.6)
		await _shoot(to.call(fr.to_uv(eye), float(b.z) + 1.75), to.call(fr.to_uv(far), float(b.z) + (0.9 if a == 0 else 0.8)), args, r[4])


func _basement_views(args: Dictionary) -> void:
	var e: Array = _all("links")[int(args.get("skip", 0))]
	var s: Dictionary = world._loaded[e[1]].sewers
	var node: Node3D = world._loaded[e[1]].node
	var l: Dictionary = s.links[e[2]]
	var end: Dictionary = s.nodes[l.end]
	var land: Vector3 = end.ladder.land
	var p := node.to_global(Vector3(l.p.x, land.y, l.p.y))
	var from := node.to_global(land) + (node.to_global(land) - p) * 0.9 + Vector3.UP * 1.65
	player.set_flying(true)
	player.global_position = from - Player.EYE
	await _settle()
	await _shoot(from, p, args, "grate")
	var o: Dictionary = world.under.cover("c_%d_%d_%d" % [e[1].x, e[1].y, l.bi])
	_check(not o.is_empty(), "has a hatch")
	if o.is_empty():
		return
	world.under.turn(o, true)
	await _wait(1.3)
	await _shoot(from, p, args, "lifted")
	var n: Dictionary = s.nodes[l.node]
	var d := Vector3(l.dir.x, 0, l.dir.y)
	var c := node.to_global(Vector3(n.p.x, n.z, n.p.y))
	await _shoot(c - d * 1.5 + Vector3.UP * 1.7, c + d * 8.0 + Vector3.UP * 1.2, args, "passage")


func _bar_views(args: Dictionary) -> void:
	var c: Array = _all("covers")[int(args.get("skip", 0))]
	var s: Dictionary = world._loaded[c[1]].sewers
	var hole: Dictionary = s.covers[c[2]]
	var i: Vector2 = s.nodes[hole.node].ladder["in"]
	var node: Node3D = world._loaded[c[1]].node
	var at := node.to_global(Vector3(hole.p.x, hole.z, hole.p.y))
	await _stand(at - Vector3(i.x, 0, i.y) * 1.2 + Vector3.UP * 0.2, at)
	await _settle()
	player.gun.put(false)
	var bar: PlayerPryBar = player.pry_bar
	bar.put(true)
	await _wait(1.0)
	bar._raise = 1.0
	await _save(args, "ready")
	for third: bool in [false, true]:
		player.set_third_person(third)
		if third:
			bar._far_hold.weight = 1.0
		for m: Array in [["shovel_dig", 0.35], ["shovel_dig", 0.75], ["axe_swing", 0.47]]:
			for h: HoldLayer in [bar._near_hold, bar._far_hold]:
				h.hold(m[0], 0.0, true)
				h._fade = 1.0
				h.time = h.length() * float(m[1])
				h.pause = 100.0
			bar._landed = true
			await _save(args, "%s%s_%d" % ["third_" if third else "", m[0], int(m[1] * 100)])


# ------------------------------------------------------------------ playing

func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		ev.pressed = down
		Input.parse_input_event(ev)
		for _f in 4:
			await get_tree().physics_frame


func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet
	player.velocity = Vector3.ZERO
	_face(at)
	for _f in 20:
		await get_tree().physics_frame
	_face(at)
	await _wait(0.25)


## Walk to a place at the same height. False if something is in the way.
func _walk(at: Vector3, near := 0.35) -> bool:
	var stuck := 0
	var last := INF
	for _f in 3000:
		var d := Vector2(at.x - player.global_position.x, at.z - player.global_position.z)
		if d.length() < near:
			player.auto_move = Vector2.ZERO
			return true
		player.set_look(atan2(-d.x, -d.y), -0.1)
		player.auto_move = Vector2(0, -1)
		await get_tree().physics_frame
		stuck = stuck + 1 if d.length() > last - 0.004 else 0
		last = minf(last, d.length())
		if stuck > 90:
			break
	player.auto_move = Vector2.ZERO
	return false


## Up (or down) the ladder one is on, to its end.
func _climb(up: bool) -> bool:
	player.auto_move = Vector2(0, -1 if up else 1)
	for _f in 1500:
		await get_tree().physics_frame
		if not main.ladders.on:
			break
	player.auto_move = Vector2.ZERO
	await _wait(0.3)
	return not main.ladders.on


func _take(what: String) -> void:
	for _q in 6:
		var now := "gun" if player.gun.out else "axe" if player.axe.out else "shovel" if player.shovel.out else "bar" if player.pry_bar.out else ""
		if now == what:
			break
		await _press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)


func _text() -> String:
	main._update_ride_hud()
	return main.prompt.text


func _play(args: Dictionary) -> void:
	var list := _all("covers").slice(int(args.get("skip", 0)))
	var linked := _all("links")
	print("SEWER %d manholes, %d basements with a way down" % [list.size(), linked.size()])
	var done := 0
	for e: Array in list:
		if done >= int(args.get("count", 3)):
			break
		var node: Node3D = world._loaded[e[1]].node
		var s: Dictionary = world._loaded[e[1]].sewers
		var c: Dictionary = s.covers[e[2]]
		var n: Dictionary = s.nodes[c.node]
		var at := node.to_global(Vector3(c.p.x, c.z, c.p.y))
		var i := Vector3(n.ladder["in"].x, 0, n.ladder["in"].y)
		player.set_flying(true)
		player.global_position = at - i * 1.2 + Vector3.UP
		await _settle()
		if not player.fits(at - i * 1.2 + Vector3.UP * 0.25):
			continue
		done += 1
		var what := "manhole %d of %s" % [e[2], e[1]]
		await _stand(at - i * 1.2 + Vector3.UP * 0.2, at)
		await _take("")
		_check("take out the pry bar" in _text(), "%s: asks for the pry bar: %s" % [what, _text()])
		await _press(JOY_BUTTON_X)
		await _wait(0.5)
		_check(world.under.open.is_empty() or done > 1, "%s: stays shut without it" % what)
		await _take("bar")
		_check("Pry" in _text(), "%s: %s" % [what, _text()])
		await _press(JOY_BUTTON_X)
		await _wait(3.0)
		await _settle()
		var id: String = "m_%d_%d_%d" % [e[1].x, e[1].y, c.node]
		_check(world.under.open.has(id), "%s: is open" % what)
		if done == 1:
			# One may just as well fall in.
			await _stand(at + Vector3.UP * 0.3, at - Vector3.UP * 5.0 - i * 0.2)
			await _wait(2.5)
			_check(absf(player.global_position.y - float(n.z)) < 0.4, "%s: falls in, to %.2f over the floor" % [what, player.global_position.y - float(n.z)])
			await _stand(at - i * 1.2 + Vector3.UP * 0.2, at)
		_face(at - Vector3.UP * 0.35 + i * 0.4)
		await _wait(0.3)
		_check("down the ladder" in _text(), "%s: %s" % [what, _text()])
		await _press(JOY_BUTTON_X)
		_check(main.ladders.on, "%s: on the ladder" % what)
		_check(await _climb(false), "%s: gets off at the bottom" % what)
		_check(world.under.inside and absf(player.global_position.y - float(n.z)) < 0.4, "%s: stands in the chamber, %.2f over its floor, light %.2f" % [what, player.global_position.y - float(n.z), player.daylight])
		# To the next chamber, along the walkway.
		for w: Dictionary in n.ways:
			if not w.has("edge") or done > 2:
				continue
			var edge: Dictionary = s.edges[w.edge]
			var back: bool = edge.b == c.node
			var other: Dictionary = s.nodes[edge.a if back else edge.b]
			var ok := true
			var many: int = edge.pts.size()
			var gone := 0.0
			await _walk(node.to_global(Vector3(n.p.x, 0, n.p.y) + Vector3(w.dir.x, 0, w.dir.y)), 0.5)      # not round the corner of another tunnel
			for q in range(1, many, 2):
				var m := many - 1 - q if back else q
				var p: Vector2 = edge.pts[m] + (edge.side[m] as Vector2) * 0.66
				if other.has("border") and q > many - 4:
					break
				if not await _walk(node.to_global(Vector3(p.x, 0, p.y)), 0.5):
					ok = false
					_check(false, "%s: stuck on the way to %s, %.2f over the floor" % [what, p, player.global_position.y - float(edge.z[m])])
					print("SEWER chamber at %s, %.1f m wide, ways %s, ladder at %s; stands at %s" % [n.p, n.rc, n.ways.map(func(x): return (x.dir as Vector2).snappedf(0.01)), n.ladder.p, world.to_tile(e[1], player.global_position)])
					break
				if absf(player.global_position.y - float(edge.z[m])) > 0.5:
					ok = false
					_check(false, "%s: at a wrong height in the tunnel, %.2f" % [what, player.global_position.y - float(edge.z[m])])
					break
				gone += 1.0
				if q % 8 == 1:
					await _settle()
			_check(ok, "%s: walks along %s, %d points" % [what, edge.name, int(gone)])
			break
	await _basements(args, linked)


func _basements(args: Dictionary, linked: Array) -> void:
	var done := 0
	var none := 0
	for e: Array in linked:
		if done >= int(args.get("count", 3)):
			break
		var s: Dictionary = world._loaded[e[1]].sewers
		var node: Node3D = world._loaded[e[1]].node
		var l: Dictionary = s.links[e[2]]
		var end: Dictionary = s.nodes[l.end]
		var id := "c_%d_%d_%d" % [e[1].x, e[1].y, l.bi]
		player.set_flying(true)
		player.global_position = node.to_global(Vector3(l.p.x, float(end.z) + 0.2, l.p.y))
		await _settle()
		if world.under.cover(id).is_empty():
			none += 1
			var key := id.substr(2)
			print("SEWER %s has no hatch, %.0f m away from its chamber; inside: %s" % [id, (l.p as Vector2).distance_to(s.nodes[l.node].p), world._interiors[key].keys() if world._interiors.has(key) else "not built"])
			continue
		done += 1
		var from: Dictionary = s.nodes[l.node]
		var start: Vector2 = from.p + (l.dir as Vector2) * 1.6
		await _stand(node.to_global(Vector3(start.x, float(end.z) + 0.1, start.y)), node.to_global(Vector3(l.p.x, float(end.z) + 1.5, l.p.y)))
		_check(await _walk(node.to_global(Vector3(l.p.x, 0, l.p.y)), 0.3), "%s: through the passage" % id)
		_face(node.to_global(Vector3(end.ladder.p.x, float(end.z) + 1.5, end.ladder.p.y)))
		await _wait(0.3)
		_check("up the ladder" in _text(), "%s: %s" % [id, _text()])
		await _press(JOY_BUTTON_X)
		player.auto_move = Vector2(0, -1)
		await _wait(8.0)
		player.auto_move = Vector2.ZERO
		_check(main.ladders.on and "Push" in _text(), "%s: held up by the grate: %s" % [id, _text()])
		await _press(JOY_BUTTON_X)
		await _wait(1.3)
		_check(await _climb(true), "%s: gets out" % id)
		await _wait(0.5)
		_check(absf(player.global_position.y - float(end.ladder.land.y)) < 0.25 and not world.under.inside, "%s: stands in the basement, %.2f over its floor" % [id, player.global_position.y - float(end.ladder.land.y)])
		_face(node.to_global(Vector3(l.p.x, end.ladder.land.y, l.p.y)))
		await _wait(0.3)
		_check("down the ladder" in _text() or "drain" in _text(), "%s: %s" % [id, _text()])
	print("SEWER %d basements had no room for the hatch, %d did" % [none, done])


func _bunkers(args: Dictionary) -> void:
	var list := _all("bunkers").slice(int(args.get("skip", 0)))
	print("SEWER %d bunkers near %s: %s" % [list.size(), world._loaded.keys(), list.map(func(e): return world._loaded[e[1]].bunkers[e[2]].id)])
	var done := 0
	var none := 0
	for e: Array in list:
		if done >= int(args.get("count", 3)):
			break
		var b: Dictionary = world._loaded[e[1]].bunkers[e[2]]
		if args.has("kind") and b.kind != args.kind:
			continue
		var node: Node3D = world._loaded[e[1]].node
		var i := Vector3(b["in"].x, 0, b["in"].y)
		var at := node.to_global(Vector3(b.p.x, b.top, b.p.y))
		player.set_flying(true)
		player.global_position = at - i * 1.1 + Vector3.UP * 0.1
		await _settle()
		if world.under.cover(b.id).is_empty():
			none += 1
			continue
		done += 1
		await _stand(at - i * 0.98 + Vector3.UP * 0.1, at)
		await _take("")
		if b.has("cellar"):
			_check("rug" in _text(), "%s: %s" % [b.id, _text()])
			await _press(JOY_BUTTON_X)
			await _wait(1.3)
		_check("Open the hatch" in _text(), "%s: %s" % [b.id, _text()])
		await _press(JOY_BUTTON_X)
		await _wait(1.5)
		await _settle()
		_face(at - Vector3.UP * 0.35 + i * 0.4)
		await _wait(0.3)
		_check("down the ladder" in _text(), "%s: %s" % [b.id, _text()])
		await _press(JOY_BUTTON_X)
		_check(main.ladders.on and await _climb(false), "%s: climbs down" % b.id)
		_check(world.under.inside and absf(player.global_position.y - float(b.z)) < 0.2, "%s: stands %.2f over the floor, light %.2f" % [b.id, player.global_position.y - float(b.z), player.daylight])
		await _settle()
		await _rooms(b, node)
		_face(node.to_global(Vector3(b.p.x, float(b.z) + 1.5, b.p.y) + i * 0.42))
	print("SEWER %d hatches had no room in the basement, %d did" % [none, done])


## Every room can be walked to, and has something to search.
func _rooms(b: Dictionary, node: Node3D) -> void:
	var it: Dictionary = world.under.rooms[b.id]
	var fr := InteriorBuilder.Frame.new(b.ring)
	_check(it.homes.size() == Bunkers.PLANS[b.kind].rooms.size(), "%s: %d rooms, %d things to search" % [b.id, it.homes.size(), it.get("containers", []).size()])
	var space := player.get_world_3d().direct_space_state
	# Flood the floor with the player's own shape.
	var size: Vector2 = Bunkers.PLANS[b.kind].size
	var start := fr.to_f(b.p) - Vector2(0, 0.95)
	var todo := [Vector2i((start / 0.25).round())]
	var seen := {todo[0]: true}
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.exclude = [player.get_rid()]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var p := Vector2(c + d) * 0.25
			if seen.has(c + d) or p.x < 0.0 or p.y < 0.0 or p.x > size.x or p.y > size.y:
				continue
			var uv := fr.to_uv(p)
			q.transform = Transform3D(Basis.IDENTITY, node.to_global(Vector3(uv.x, float(b.z) + 0.95, uv.y)))
			if space.intersect_shape(q, 1).is_empty():
				seen[c + d] = true
				todo.append(c + d)
	for h: Dictionary in it.homes:
		var box: Rect2 = (h.room as RoomSurvey).box
		var many := seen.keys().filter(func(c): return box.has_point(Vector2(c) * 0.25)).size()
		_check(many > 5, "%s: %s can be walked into (%.1f of %.1f m2)" % [b.id, h.room.role, many / 16.0, box.get_area()])
