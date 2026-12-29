class_name TrimTest
extends Node
## Automated check of gutters, decks and power lines, and pictures of them.
##   godot --headless --fixed-fps 60 -- --trim=1 [--at=LON,LAT] [--count=12]
##       counts them on the tile, checks that everything stands where it should, walks from the yard up onto decks, through
##       the back door and against railings
##   godot -- --trim=views --shot=PREFIX [--at=LON,LAT] [--count=3] [--skip=0] [--what=deck,house,lines,steps] [--shape=0..3] [--high=1]
##       pictures of the nearest (or highest) decks, of houses and poles: PREFIX_deck0.png, PREFIX_house0.png, PREFIX_lines0.png ...

var main: Node3D
var player: Player
var world: WorldStreamer
var _failed := 0
var k: Vector2i
var node: Node3D
var decks: Array
var stoops: Array
var lines: Dictionary


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	k = world.tile_of(world.to_world(player.global_position))
	# Its map pack may have to come from the network first.
	for around: Vector2i in [Vector2i.ZERO] if args.trim == "views" else [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
		var until := Time.get_ticks_msec() + 90000
		while Time.get_ticks_msec() < until and (not world._loaded.has(k + around) or world._loaded[k + around].ride.is_empty()):
			player.global_position.y = 500.0
			player.velocity = Vector3.ZERO
			await get_tree().process_frame
			OS.delay_msec(3)
	while world.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	node = world._loaded[k].node
	var tile: Dictionary = world._loaded[k]
	var t0 := Time.get_ticks_msec()
	decks = YardDecks.plan(tile.data, tile.doors)
	var looks := []
	for bi in tile.data.vec.buildings.size():
		looks.append(tile.doors[bi].facade if tile.doors[bi].has("facade") else {})
	stoops = FrontSteps.plan(tile.data, tile.doors, looks, tile.occ)
	var shapes := [0, 0, 0, 0]
	for s: Dictionary in stoops:
		shapes[s.shape] += 1
	print("TRIM %d steps to doors by shape %s, %d of wood, %d with railings" % [stoops.size(), shapes, stoops.filter(func(s): return s.wood).size(), stoops.filter(func(s): return s.kind >= 0).size()])
	var edges: Dictionary = tile.ride.edges
	var t1 := Time.get_ticks_msec()
	lines = PowerLines.plan(tile.data, tile.occ, edges)
	print("TRIM tile %s: %d decks in %d ms, %d poles and %d spans in %d ms" % [k, decks.size(), t1 - t0, lines.poles.size(), lines.spans.size(), Time.get_ticks_msec() - t1])
	if args.trim == "views":
		await _views(args)
	else:
		_count()
		await _seams()
		await _walk_decks(int(args.get("count", 12)))
		await _walk_steps(int(args.get("count", 12)) * 3)
		print("AUTOTEST trim: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _say(what: String, ok: bool) -> void:
	if not ok:
		_failed += 1
	print("AUTOTEST trim %s: %s" % ["ok" if ok else "FAILED", what])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _count() -> void:
	var tile: Dictionary = world._loaded[k]
	var t: Dictionary = tile.data
	var looks := []
	var houses := 0
	var t0 := Time.get_ticks_msec()
	for bi in t.vec.buildings.size():
		looks.append(tile.doors[bi].facade if tile.doors[bi].has("facade") else Facade.plan(t.vec.buildings[bi], t, {}, bi, tile.occ))
	var by := {}
	var gutters := 0
	var bare := 0
	var dry := 0
	var ms := [0, 0, 0]
	for bi in looks.size():
		if looks[bi].is_empty() or looks[bi].kind != "house" or t.vec.buildings[bi].has("mh"):     # (trailers often do without gutters)
			continue
		houses += 1
	# One house at a time, to see that each has what it needs.
	for bi in looks.size():
		if looks[bi].is_empty() or looks[bi].kind != "house" or t.vec.buildings[bi].has("mh"):     # (trailers often do without gutters)
			continue
		var only := []
		only.resize(looks.size())
		only.fill({})
		only[bi] = looks[bi]
		var one := TrimKit.Parts.new()
		Gutters.add(one, t, tile.doors, only, tile.occ, decks)
		var got := {}
		for key: Vector2i in one.list:
			got[key.x] = got.get(key.x, 0) + one.list[key][0].size()
		gutters += got.get(TrimKit.GUTTER, 0)
		bare += 0 if got.has(TrimKit.GUTTER) else 1
		dry += 0 if got.has(TrimKit.SPOUT) else 1
	var parts := TrimKit.Parts.new()
	t0 = Time.get_ticks_msec()
	Gutters.add(parts, t, tile.doors, looks, tile.occ, decks)
	ms[0] = Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	YardDecks.add(parts, t, decks)
	ms[1] = Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	PowerLines.add(parts, lines, t, looks, tile.doors, tile.occ)
	ms[2] = Time.get_ticks_msec() - t0
	for key: Vector2i in parts.list:
		by[key.x] = by.get(key.x, 0) + parts.list[key][0].size()
	var tris := 0
	for kind: int in by:
		tris += by[kind] * TrimKit.meshes()[kind].surface_get_array_index_len(0) / 3
	print("TRIM %d houses, %d with decks; parts by kind %s; %d triangles; gutters %d ms, decks %d ms, lines %d ms" % [houses, decks.size(), by, tris, ms[0], ms[1], ms[2]])
	_say("%d of %d houses have no gutter, %d no downspout" % [bare, houses, dry], bare <= 2 + houses * 0.02 and dry <= 2 + houses * 0.02)
	var inside := 0
	for p: Dictionary in lines.poles:
		if InteriorBuilder._inside_other(tile.occ, p.at, -1):
			inside += 1
	_say("%d of %d poles stand in a building" % [inside, lines.poles.size()], inside == 0)
	var odd := 0
	for d: Dictionary in decks:
		var s: float = d.door.s
		if s < d.lo + 0.05 or s + InteriorBuilder.DOOR_W > d.up - 0.05:
			odd += 1
	_say("%d of %d decks aren't in front of their door" % [odd, decks.size()], odd == 0)


## Do the lines of two tiles meet?
func _seams() -> void:
	for by: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		if not world._loaded.has(k + by) or world._loaded[k + by].ride.is_empty():
			continue
		var o: Dictionary = world._loaded[k + by]
		var other := PowerLines.plan(o.data, o.occ, o.ride.edges)
		var move := Vector2(by.x, -by.y) * 1000.0
		var here: Array = lines.poles.filter(func(p): return absf((p.p.x - 1000.0) if by.x == 1 else p.p.y) < 0.01)
		var there: Array = other.poles.map(func(p): return p.at + move)
		var alone := here.filter(func(p): return not there.any(func(q): return q.distance_to(p.at) < 0.15))
		for p: Dictionary in alone:
			print("  ends at %s (street %s), there: %s" % [p.at, p.p, there.filter(func(q): return q.distance_to(p.at) < 30.0)])
		_say("%d lines cross the edge towards %s, %d don't go on" % [here.size(), by, alone.size()], alone.size() <= 1 + here.size() / 6)


func _to3(p: Vector2, z: float) -> Vector3:
	return node.to_global(Vector3(p.x, z, p.y))


func _stand(p: Vector3, dir: Vector3) -> void:
	player.auto_move = Vector2.ZERO
	player.velocity = Vector3.ZERO
	player.global_position = p
	player.set_look(atan2(-dir.x, -dir.z), -0.2)


func _walk(s: float) -> void:
	player.auto_move = Vector2(0, -1)
	await _wait(s)
	player.auto_move = Vector2.ZERO
	await _wait(0.15)


func _walk_decks(count: int) -> void:
	player.set_flying(false)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	var tried := 0
	var up := 0
	var into := 0
	var held := 0
	var rails := 0
	decks.sort_custom(func(a, b): return a.high > b.high)
	var step := maxi(1, decks.size() / maxi(count, 1))
	for n in range(0, decks.size(), step):
		var d: Dictionary = decks[n]
		if tried >= count:
			break
		var away := Vector3(d.out.x, 0, d.out.y)
		var foot: Vector2 = d.p0 + d.e * float(d.stair) + d.out * (d.deep + d.steps * YardDecks.TREAD + 0.9)
		var at := _to3(foot, MapTileBuilder.height_at(world._loaded[k].data, foot.x, foot.y) + 0.08)
		_stand(at, -away)
		await _wait(0.2)
		if not player.fits(at):
			print("  no room before the deck of building %d" % d.bi)
			continue
		tried += 1
		player.auto_move = Vector2(0, -1)
		for _n in 60:
			await _wait(0.05)
			if (_here() - d.p0).dot(d.out) < d.deep - 0.6:
				break                            # (some doors stand open)
		player.auto_move = Vector2.ZERO
		await _wait(0.1)
		var on: bool = absf(player.global_position.y - d.z) < 0.12 and Geometry2D.is_point_in_polygon(_here(), d.poly)
		up += 1 if on else 0
		if not on:
			print("  not on the deck of building %d, %.2f m high, rail %s, %s by %.1f m, steps at %.2f: at %s, %.2f above it" % [d.bi, d.high, d.rail, Vector2(d.lo, d.up), d.deep, d.stair, Vector2((_here() - d.p0).dot(d.e), (_here() - d.p0).dot(d.out)), player.global_position.y - d.z])
		# Through its door.
		world.update_interiors_now()
		while world.interiors_pending() > 0:
			await get_tree().process_frame
		var c: Vector2 = d.door.c
		_stand(_to3(c + d.out * 1.0, d.z + 0.05), -away)
		await _wait(0.4)
		var key := "%d_%d_%d" % [k.x, k.y, d.bi]
		if world._interiors.has(key):
			var doors := InteriorBuilder.all_doors(world._loaded[k].doors[d.bi])
			var nr := doors.find(d.door)
			world.openings.set_locked(key, nr, false)
			world.openings.set_door(key, nr, true)
			await _wait(0.8)
			await _walk(0.75)
			var inside := (_here() - c).dot(d.out) < -0.3
			into += 1 if inside else 0
			if not inside:
				print("  not through the back door of building %d: %.2f before it" % [d.bi, (_here() - c).dot(d.out)])
		if d.rail:
			rails += 1
			var x: float = d.lo + 0.7 if d.stair > (d.lo + d.up) * 0.5 else d.up - 0.7
			_stand(_to3(d.p0 + d.e * x + d.out * (d.deep - 1.0), d.z + 0.05), away)
			await _wait(0.2)
			await _walk(0.7)
			held += 1 if Geometry2D.is_point_in_polygon(_here(), d.poly) else 0
	if tried > 0:
		_say("walked up on %d of %d decks, in through %d back doors, %d of %d railings held" % [up, tried, into, held, rails], up == tried and into >= tried - 1 and held == rails)


## Up the steps to front doors.
func _walk_steps(count: int) -> void:
	var tried := 0
	var up := 0
	var step := maxi(1, stoops.size() / maxi(count, 1))
	for n in range(0, stoops.size(), step):
		var s: Dictionary = stoops[n]
		if s.has("turn"):
			continue                                  # --trailers=walk
		var foot: Vector2 = s.c + s.out * (s.deep + s.steps * FrontSteps.TREAD + 0.7)
		var at := _to3(foot, MapTileBuilder.height_at(world._loaded[k].data, foot.x, foot.y) + 0.08)
		_stand(at, -Vector3(s.out.x, 0, s.out.y))
		await _wait(0.2)
		if not player.fits(at):
			print("  no room before the steps of building %d" % s.bi)
			continue
		tried += 1
		var top := -INF
		player.auto_move = Vector2(0, -1)
		for _n in 60:
			await _wait(0.05)
			top = maxf(top, player.global_position.y)
			if (_here() - s.c).dot(s.out) < 0.45:
				break
		player.auto_move = Vector2.ZERO
		if absf(top - s.z) < 0.12:
			up += 1
		else:
			print("  not up the steps of building %d: shape %d, %d steps, %.2f m high, %.2f below, %.2f before the door" % [s.bi, s.shape, s.steps, s.z - s.low, s.z - top, (_here() - s.c).dot(s.out)])
	_say("walked up %d of %d steps to doors" % [up, tried], up >= tried - tried / 20)


func _here() -> Vector2:
	var p := node.to_local(player.global_position)
	return Vector2(p.x, p.z)


# ------------------------------------------------------------------ pictures

func _look(from: Vector3, to: Vector3, file: String) -> void:
	var d := (to - from).normalized()
	player.global_position = from - Vector3.UP * (player.camera.global_position.y - player.global_position.y)
	player.set_look(atan2(-d.x, -d.z), asin(d.y))
	for _f in 2:
		await get_tree().process_frame
	while world.pending_count() > 0:
		await get_tree().process_frame
	main.cover.grow_now()
	world.trees.grow_now()
	for _round in 2:
		world.update_interiors_now()
		await get_tree().process_frame
		while world.interiors_pending() > 0:
			await get_tree().process_frame
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(file)
	print("Saved ", file)


func _views(args: Dictionary) -> void:
	player.set_flying(true)
	player.set_process(false)
	player.set_physics_process(false)
	main.set_physics_process(false)
	main.hud.visible = false
	var prefix: String = args.get("path", "trim")
	var here := _here()
	var count := int(args.get("count", 3))
	var skip := int(args.get("skip", 0))
	var data: Dictionary = world._loaded[k].data
	var what: String = args.get("what", "deck,house,lines")
	decks.sort_custom(func(a, b): return a.p0.distance_to(here) < b.p0.distance_to(here))
	if args.has("high"):
		decks.sort_custom(func(a, b): return a.high > b.high)
	if "deck" in what:
		for n in range(skip, mini(skip + count, decks.size())):
			var d: Dictionary = decks[n]
			var mid: Vector2 = d.p0 + d.e * (d.lo + d.up) * 0.5
			var p: Vector2 = mid + d.out * 8.0 + d.e * 5.0
			print("deck %d: building %d, %.2f m high" % [n, d.bi, d.high])
			await _look(_to3(p, MapTileBuilder.height_at(data, p.x, p.y) + 2.4), _to3(mid + d.out, d.z + 0.6), "%s_deck%d.png" % [prefix, n])
	if "house" in what:
		var doors: Array = world._loaded[k].doors.filter(func(d): return d.get("kind", "") == "house")
		doors.sort_custom(func(a, b): return a.c.distance_to(here) < b.c.distance_to(here))
		for n in range(skip, mini(skip + count, doors.size())):
			var d: Dictionary = doors[n]
			var p: Vector2 = d.c - d["in"] * 9.0 + d.e * 6.0
			await _look(_to3(p, MapTileBuilder.height_at(data, p.x, p.y) + 1.7), _to3(d.c, d.floor + 2.0), "%s_house%d.png" % [prefix, n])
	if "steps" in what:
		var list := stoops.filter(func(s): return not args.has("shape") or s.shape == int(args.shape))
		list.sort_custom(func(a, b): return a.c.distance_to(here) < b.c.distance_to(here))
		for n in range(skip, mini(skip + count, list.size())):
			var s: Dictionary = list[n]
			var p: Vector2 = s.c + s.out * (s.deep + s.steps * FrontSteps.TREAD + 2.6) + s.e * 2.6
			await _look(_to3(p, MapTileBuilder.height_at(data, p.x, p.y) + 1.7), _to3(s.c + s.out * s.deep * 0.5, s.z + 0.3), "%s_steps%d.png" % [prefix, n])
	if "lines" in what:
		lines.spans.sort_custom(func(a, b): return lines.poles[a[0]].at.distance_to(here) < lines.poles[b[0]].at.distance_to(here))
		for n in range(skip, mini(skip + count, lines.spans.size())):
			var a: Dictionary = lines.poles[lines.spans[n][0]]
			var b: Dictionary = lines.poles[lines.spans[n][1]]
			var p: Vector2 = a.p + (a.p - b.p).normalized() * 9.0
			await _look(_to3(p, a.z + 1.7), _to3(b.p.lerp(b.at, 0.5), b.z + 5.0), "%s_lines%d.png" % [prefix, n])
