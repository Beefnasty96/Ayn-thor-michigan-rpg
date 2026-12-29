class_name PickTest
extends SewerTest
## Checks of the pickaxe and of what it breaks (Breach). Needs a town with sewers: --at=-85.6206,44.7631
##   --pick=1                              (headless, --fixed-fps 60) all of the next four
##   --pick=sewer | bunker | cellar | down   ... out of a sewer, out of a bunker, out of a basement, from a meadow down into a sewer
##   --pick=views --shot=out.png [--only=hands,sewer,...]     pictures

var _broke := 0
var _blows := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	player.set_flying(true)
	for _f in 10:
		await get_tree().physics_frame
	world.breach.broken.connect(func(_at): _broke += 1)
	player.pickaxe.landed.connect(func(_r): _blows += 1)
	var which := String(args.pick)
	if which == "views":
		await _pictures(args)
	else:
		for part: String in ["sewer", "bunker", "cellar", "down"] if which == "1" else [which]:
			await call("_try_" + part)
	print("AUTOTEST pick %s: %s" % [which, "FAILED, %d problems" % _bad if _bad > 0 else "all ok"])
	get_tree().quit(1 if _bad > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print("PICK %s: %s" % ["ok" if ok else "PROBLEM", what])


func _rest_up() -> void:
	player.health.stamina.breath = 100.0
	player.health.stamina.wind = 100.0


## Hold the trigger at a place until `many` blows have landed.
func _hit(at: Vector3, many: int) -> void:
	player.take(player.pickaxe)
	var until := _blows + many
	var left := 900
	while _blows < until and left > 0:
		left -= 1
		_face(at)
		Input.action_press("fire")
		await get_tree().physics_frame
	Input.action_release("fire")
	for _f in 3:
		await get_tree().physics_frame
	await _dug()


## Frames nobody saves needn't be drawn. (Needs --fixed-fps.)
func _save(args: Dictionary, name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	await super(args, name_)
	RenderingServer.render_loop_enabled = _shots.is_empty()


func _dug() -> void:
	while world.digs.pending() > 0 or world.breach.pending() > 0:
		await get_tree().process_frame
	for _f in 3:
		await get_tree().physics_frame


func _free(a: Vector3, b: Vector3) -> bool:
	return main.bullets.ray(a, b, [player.get_rid()]).is_empty()


## A tunnel through the wall and on: blows until it is `long` meters. from: on the floor inside, way: into the wall.
func _through(from: Vector3, way: Vector3, wall: float, need: int, long: float, what: String) -> void:
	var up := Vector3.UP
	var count := _blows
	RenderingServer.render_loop_enabled = _shots.is_empty()
	_broke = 0
	await _stand(from + up * 0.1, from + way * 3.0 + up * 0.95)
	var first := KinematicCollision3D.new()
	if player.test_move(player.global_transform, way * (wall - 0.5), first):
		print("  something stands there: %s at %s" % [first.get_collider().name, first.get_position() - from])
	var foot := player.global_position
	_check(not _free(from + up * 0.95, from + way * (wall + 0.6) + up * 0.95), "%s: there is a wall" % what)
	await _hit(from + way * wall + up * 0.95, need - 1)
	_check(_broke == 0, "%s: still whole after %d blows" % [what, _blows - count])
	await _hit(from + way * wall + up * 0.95, 1)
	_check(_broke == 1 and _blows - count == need, "%s: open after %d blows" % [what, _blows - count])
	_check(_free(from + up * 0.95, from + way * (wall + 0.6) + up * 0.95), "%s: one sees through" % what)
	_check(not _free(from + up * 0.95, from + way * (wall + 6.0) + up * 0.95), "%s: and earth behind it" % what)
	if not _shots.is_empty():
		player.lamp.visible = true
		await _wait(0.6)
		await _save(_shots, _shots.part + "_open")
		player.lamp.visible = true
	var earth := _earth_inside(from, way, wall)
	_check(earth == 0, "%s: no earth inside, %d of 81" % [what, earth])
	# On through the earth: high and low by turns, a step whenever there is room.
	var last := 0.0
	for q in 60:
		var at := (player.global_position - from).dot(way)
		if at > wall + long:
			break
		for h: float in [1.35, 0.45]:
			await _hit(player.global_position + way * 2.0 + up * h, 1)
		await _walk_on(way, 0.5)
		if absf((player.global_position - from).dot(way) - last) < 0.03 and q > 14:
			break
		last = (player.global_position - from).dot(way)
		if q < 8:
			_say_step(from, way, wall)
	var got := (player.global_position - from).dot(way) - wall
	_check(got > long, "%s: %.1f m beyond the wall with %d blows, %.1f m below the ground" % [what, got, _blows - count, world.height_at(world.to_world(player.global_position)) - player.global_position.y])
	_check(player.global_position.y > foot.y - 1.6, "%s: stands %.2f m from the floor inside" % [what, player.global_position.y - foot.y])
	await _dug()
	earth = _earth_inside(from, way, wall)
	_check(earth == 0, "%s: still no earth inside, %d of 81" % [what, earth])
	if not _shots.is_empty():
		await _stand(player.global_position, from + up * 1.0)
		player.lamp.visible = true
		await _wait(0.6)
		await _save(_shots, _shots.part + "_from_outside")
	await _walk_on(-way, got + wall)
	if not _shots.is_empty():
		await _stand(from - way * 0.6, from + way * wall + up * 1.0)
		player.lamp.visible = true
		await _wait(0.6)
		await _save(_shots, _shots.part + "_done")
	var back := (player.global_position - from).dot(way)
	_check(back < wall - 0.2, "%s: and back in, %.1f m from where it began" % [what, back])


func _say_step(from: Vector3, way: Vector3, wall: float) -> void:
	var c := KinematicCollision3D.new()
	var hit: bool = player.test_move(player.global_transform.translated(Vector3.UP * 0.02), way * 0.3, c)
	var at := player.global_position - from
	print("  step: %.2f m, up %.2f, stoop %.2f, %d blows%s" % [at.dot(way) - wall, at.y, player.stoop, _blows,
		", %s at %.2f up %.2f across %.2f, normal %s" % [c.get_collider().name, (c.get_position() - from).dot(way) - wall, c.get_position().y - from.y, (c.get_position() - from).dot(way.cross(Vector3.UP)), c.get_normal()] if hit else ""])


func _walk_on(way: Vector3, far: float) -> void:
	var from := player.global_position
	var q := 0
	player.set_look(atan2(-way.x, -way.z), 0.0)
	player.auto_move = Vector2(0, -1)
	while q < 50 + far * 25.0 and (player.global_position - from).dot(way) < far:
		q += 1
		await get_tree().physics_frame
	player.auto_move = Vector2.ZERO
	for _f in 6:
		await get_tree().physics_frame


## A place in a tunnel where nothing else is near: [tile node, floor, way into the wall, distance to it]
func _in_tunnel(under_meadow := false) -> Array:
	var best := []
	var near := INF
	for k: Vector2i in world._loaded:
		var s: Dictionary = world._loaded[k].sewers
		if s.is_empty():
			continue
		var node: Node3D = world._loaded[k].node
		for e: Dictionary in s.edges:
			for q in range(1, e.pts.size() - 1):
				var p: Vector2 = e.pts[q]
				if p.x < 12.0 or p.y < 12.0 or p.x > 988.0 or p.y > 988.0 or s.nodes.any(func(n): return n.p.distance_to(p) < 9.0):
					continue
				var way: Vector2 = (e.side[q] as Vector2).normalized()
				# Nothing else hollow there.
				var free := true
				for m in range(5, 22):
					free = free and Breach.hollow(world.breach._here(k), Vector3(p.x + way.x * m * 0.4, float(e.z[q]) + 1.0, p.y + way.y * m * 0.4)) == ""
				var at := node.to_global(Vector3(p.x, e.z[q], p.y))
				if free and at.distance_to(player.global_position) < near:
					near = at.distance_to(player.global_position)
					best = [node, at, Vector3(way.x, 0, way.y), Sewers.HALF]
	return best


func _try_sewer() -> void:
	var e := _in_tunnel()
	print("PICK sewer at ", main._world_to_lonlat(world.to_world(e[1])))
	player.set_flying(true)
	player.global_position = e[1] + Vector3.UP * 0.2
	await _settle()
	await _through(e[1] + e[2] * 0.2 + Vector3.DOWN * 0.0, e[2], float(e[3]) - 0.2, 3, 2.5, "sewer")
	# Away and back: the hole is still there.
	var at: Vector3 = e[1] + Vector3.UP * 0.95
	player.set_flying(true)
	player.global_position = e[1] + Vector3(260, 60, 0)
	await _settle()
	await _settle()
	player.global_position = e[1] + Vector3.UP * 0.2
	await _settle()
	await _dug()
	_check(_free(at, at + e[2] * 2.2), "sewer: the hole is still there after going away")
	_check(not _free(at + e[2].cross(Vector3.UP) * 2.0, at + e[2].cross(Vector3.UP) * 2.0 + e[2] * 2.2), "sewer: and the wall beside it")


## Is there nothing from a place to the wall `far` meters on?
func _roomy(at: Vector3, out: Vector3, far: float) -> bool:
	var ask := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 1.5, far + 0.35)
	ask.shape = box
	ask.transform = Transform3D(Basis.looking_at(out), at + Vector3.UP * 0.9 + out * (far - 0.35) * 0.5)
	ask.exclude = [player.get_rid()]
	ask.collision_mask = player.collision_mask
	return player.get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()


## How many of the lines from the hole back into the room meet earth.
func _earth_inside(from: Vector3, way: Vector3, wall: float) -> int:
	var many := 0
	var side := way.cross(Vector3.UP)
	for y in 9:
		for x in range(-4, 5):
			var a := from + way * (wall + 0.05) + Vector3.UP * (0.15 + y * 0.18) + side * x * 0.13
			var b := from + way * (wall - 1.0) + Vector3.UP * (0.1 + y * 0.25) + side * x * 0.16
			var ask := PhysicsRayQueryParameters3D.create(a, b)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(ask)
			# (A vault curves in, so the earth above it may be nearer than the foot of the wall.)
			if not hit.is_empty() and hit.collider.is_in_group("ground") and world.breach.hollow_at(hit.position + way * 0.04) != "":
				many += 1
				if many < 6:
					print("  earth at %.2f from the wall, up %.2f, across %.2f" % [(hit.position - from).dot(way) - wall, hit.position.y - from.y, (hit.position - from).dot(side)])
	return many


func _try_bunker() -> void:
	var all: Array = _all("bunkers")
	_check(not all.is_empty(), "bunker: there is one near here (else give another --at=)")
	if all.is_empty():
		return
	var e: Array = all[0]
	var b: Dictionary = world._loaded[e[1]].bunkers[e[2]]
	var node: Node3D = world._loaded[e[1]].node
	print("PICK bunker %s %s" % [b.id, b.kind])
	var ring: PackedVector2Array = b.ring
	var mid := (ring[0] + ring[2]) * 0.5
	player.set_flying(true)
	player.global_position = node.to_global(Vector3(mid.x, float(b.z) + 0.2, mid.y))
	await _settle()
	player.set_flying(false)                 # (or it goes through everything)
	# A piece of wall that nothing stands in front of.
	for q in 4:
		var p0 := ring[q]
		var p1 := ring[(q + 1) % 4]
		var way := ((p0 + p1) * 0.5 - mid).normalized()
		for m in range(3, int(p0.distance_to(p1) / 0.4) - 3):
			var w := p0.move_toward(p1, m * 0.4)
			var at := node.to_global(Vector3(w.x - way.x * 1.2, b.z, w.y - way.y * 1.2))
			var out := Vector3(way.x, 0, way.y)
			var clear := true
			for h: float in [0.3, 0.95, 1.6]:
				for side: float in [-0.35, 0.0, 0.35]:
					clear = clear and _free(at + out.cross(Vector3.UP) * side + Vector3.UP * h, at + out.cross(Vector3.UP) * side + Vector3.UP * h + out * 1.1)
			# (Rays don't notice what they start in: a chest at the player's own place.)
			if clear and _roomy(at, out, 1.1) and not player.test_move(Transform3D(player.global_basis, at + Vector3.UP * 0.05), out * 0.7):
				await _through(at, out, 1.2, 5, 1.5, "bunker")
				return
	_check(false, "bunker: no free wall")


func _try_cellar() -> void:
	# The nearest house with a basement.
	var best := []
	var k := world.tile_of(world.to_world(player.global_position))
	var here := world.to_tile(k, player.global_position)
	var doors: Array = world._loaded[k].doors
	for bi in doors.size():
		if doors[bi].has("cellar") and doors[bi].kind == "house":
			var ring := InteriorBuilder._ring(world._loaded[k].data.vec.buildings[bi])
			best.append([ring[0].distance_to(Vector2(here.x, here.z)), bi, ring])
	best.sort_custom(func(a, b): return a[0] < b[0])
	var node: Node3D = world._loaded[k].node
	for e: Array in best.slice(0, 6):
		var ring: PackedVector2Array = e[2]
		var plan: Dictionary = doors[e[1]]
		var z := float(plan.floor) - float(plan.cellar.depth)
		var mid := (plan.bb as Rect2).get_center()
		player.set_flying(true)
		player.global_position = node.to_global(Vector3(mid.x, z + 0.2, mid.y))
		await _settle()
		player.set_flying(false)
		var turn := InteriorBuilder._signed_area(ring) > 0.0
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var way := Vector2(p1.y - p0.y, p0.x - p1.x).normalized() * (1.0 if turn else -1.0)
			for m in range(3, int(p0.distance_to(p1) / 0.4) - 3):
				var w := p0.move_toward(p1, m * 0.4)
				var at := node.to_global(Vector3(w.x - way.x * 1.2, z, w.y - way.y * 1.2))
				var out := Vector3(way.x, 0, way.y)
				var clear := world.digs.refusal(at + out * 3.0 + Vector3.UP, true) == "" and not world.digs.near_building(at + out * 3.5)
				for h: float in [0.3, 0.95, 1.6]:
					for side: float in [-0.35, 0.0, 0.35]:
						clear = clear and _free(at + out.cross(Vector3.UP) * side + Vector3.UP * h, at + out.cross(Vector3.UP) * side + Vector3.UP * h + out * 1.1)
				if clear and _soft(world.to_scene(world.to_world(at + out * 2.8), world.height_at(world.to_world(at + out * 2.8)))) and not player.test_move(Transform3D(player.global_basis, at + Vector3.UP * 0.05), out * 0.7) and world.breach._cellar_at(k, world.to_tile(k, at + Vector3.UP)) != "":
					print("PICK basement of %s at %s" % [e[1], main._world_to_lonlat(world.to_world(at))])
					await _through(at, out, 1.2, 5, 1.5, "basement")
					return
	_check(false, "basement: no free wall")


## May one dig a wide shaft there?
func _soft(at: Vector3) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			var w := world.to_world(at) + Vector2(x, y) * 0.8
			var z := world.height_at(w)
			if is_nan(z) or world.digs.refusal(world.to_scene(w, z)) != "":
				return false
	var k := world.tile_of(world.to_world(at))
	var p := world.to_tile(k, at)
	for y in range(-1, 2):
		for x in range(-1, 2):
			for t: Vector2 in world._loaded[k].trunks.get(Vector2i(int(p.x / Digs.S) + x, int(p.z / Digs.S) + y), []):
				if t.distance_to(Vector2(p.x, p.z)) < 3.5:
					return false
	return true


## From above: a shaft down beside a tunnel, and in through its wall from outside.
func _try_down() -> void:
	var best := []
	for k: Vector2i in world._loaded:
		var s: Dictionary = world._loaded[k].sewers
		if s.is_empty():
			continue
		var node: Node3D = world._loaded[k].node
		for e: Dictionary in s.edges:
			for q in range(1, e.pts.size() - 1):
				var p: Vector2 = e.pts[q]
				if p.x < 12.0 or p.y < 12.0 or p.x > 988.0 or p.y > 988.0 or s.nodes.any(func(n): return n.p.distance_to(p) < 9.0):
					continue
				if node.to_global(Vector3(p.x, 0, p.y)).distance_to(Vector3(player.global_position.x, node.global_position.y, player.global_position.z)) > 250.0:
					continue
				for hand: float in [1.0, -1.0]:
					for off: float in [4.6, 5.4, 6.2, 7.0]:
						var way: Vector2 = (e.side[q] as Vector2).normalized() * hand
						var o := p + way * off
						var top := node.to_global(Vector3(o.x, MapTileBuilder.height_at(world._loaded[k].data, o.x, o.y), o.y))
						if _soft(top) and not world.digs.near_building(top) and Breach.hollow(world.breach._here(k), Vector3(o.x, float(e.z[q]) + 1.0, o.y)) == "":
							best.append([top.distance_to(player.global_position) + off * 100.0, top, node.to_global(Vector3(p.x, e.z[q], p.y)), Vector3(-way.x, 0, -way.y)])
							break
	best.sort_custom(func(a, b): return a[0] < b[0])
	_check(not best.is_empty(), "down: a meadow beside a sewer")
	if best.is_empty():
		return
	var top: Vector3 = best[0][1]
	var floor_: Vector3 = best[0][2]
	var way: Vector3 = best[0][3]
	print("PICK down at ", main._world_to_lonlat(world.to_world(top)))
	player.set_flying(true)
	player.global_position = top + Vector3.UP
	await _settle()
	# The shovel stops at 6 m, the pickaxe doesn't.
	var y := top.y
	while y > floor_.y + 0.4:
		for off: Vector3 in [Vector3.ZERO, way * 0.45, way * -0.45]:
			world.digs.dig(Vector3(top.x, y, top.z) + off, 0.8, false, Digs.SHOVEL)
		y -= 0.5
	await _dug()
	var bottom: Dictionary = main.bullets.ray(top + Vector3.UP, top + Vector3.DOWN * 20.0, [player.get_rid()])
	_check(not bottom.is_empty() and top.y - bottom.position.y > 5.4 and top.y - bottom.position.y < 6.6, "down: the shovel gets to %.1f m" % (top.y - bottom.position.y))
	y = top.y - 5.0
	while y > floor_.y + 0.5:
		for off: Vector3 in [Vector3.ZERO, way * 0.45, way * -0.45]:
			world.digs.dig(Vector3(top.x, y, top.z) + off, 0.8, false, Digs.PICKAXE)
		y -= 0.5
	await _dug()
	bottom = main.bullets.ray(top + Vector3.UP, top + Vector3.DOWN * 20.0, [player.get_rid()])
	_check(not bottom.is_empty() and absf(bottom.position.y - floor_.y) < 1.0, "down: the pickaxe to %.1f m, the sewer is at %.1f m" % [top.y - bottom.position.y, top.y - floor_.y])
	player.set_flying(false)
	player.global_position = bottom.position + Vector3.UP * 0.2
	await _stand(bottom.position + Vector3.UP * 0.2, bottom.position + way * 3.0)
	_broke = 0
	var before := _blows
	var last := INF
	for q in 24:
		var now := (player.global_position - floor_).dot(-way)
		if now > last - 0.1:                 # whatever sticks out down there
			for side: float in [-0.35, 0.35, 0.0]:
				await _hit(player.global_position + way * 1.0 + way.cross(Vector3.UP) * side + Vector3.UP * 0.25, 1)
			var eye := player.eyes()
			var at := player.global_position + way * 2.0 + Vector3.UP * 0.9
			var r: Dictionary = main.bullets.ray(eye, eye + (at - eye).normalized() * 2.4, [player.get_rid()])
			if not r.is_empty():
				var w := world.breach.wall_of(r, (at - eye).normalized())
				print("  ahead: %s, %.2f from the wall, up %.2f, %s, why '%s', said '%s'" % [r.collider.name, (floor_ - r.position).dot(way) - Sewers.HALF, r.position.y - floor_.y, w, world.digs.refusal_of(r, true), main.shot_note.text])
		last = now
		for h: float in [1.3, 0.5]:
			await _hit(player.global_position + way * 2.0 + Vector3.UP * h, 1)
		_say_step(floor_, way, -Sewers.HALF)
		await _walk_on(way, 0.5)
		if (player.global_position - floor_).dot(-way) < 1.0:
			break
	_check(_broke > 0, "down: broke through from outside, %d blows" % (_blows - before))
	_check((player.global_position - floor_).dot(-way) < 1.2 and world.under.holds(player.global_position + Vector3.UP * 0.5), "down: and stands in the sewer, %.1f m from its middle, %.1f m over the floor" % [(player.global_position - floor_).dot(-way), player.global_position.y - floor_.y])


# ------------------------------------------------------------------ pictures

func _pictures(args: Dictionary) -> void:
	main.hud.visible = false
	var only := String(args.get("only", "hands,sewer"))
	args.erase("only")
	args["lamp"] = "1"
	if "hands" in only:
		await _in_hands(args)
	for part: String in ["sewer", "bunker", "cellar"]:
		if part in only:
			await _hole_views(args, part)


func _in_hands(args: Dictionary) -> void:
	player.set_flying(false)
	await _settle()
	var bar: PlayerPickaxe = player.pickaxe
	player.take(bar)
	await _wait(1.0)
	bar._raise = 1.0
	await _save(args, "ready")
	for third: bool in [false, true]:
		player.set_third_person(third)
		if third:
			bar._far_hold.weight = 1.0
		for m: Array in [["axe_ready", 0.5], ["axe_chop", 0.30], ["axe_chop", 0.52]]:
			for h: HoldLayer in [bar._near_hold, bar._far_hold]:
				h.hold(m[0], 0.0, true)
				h._fade = 1.0
				h.time = h.length() * float(m[1])
				h.pause = 100.0
			bar._landed = true
			await _save(args, "%s%s_%d" % ["third_" if third else "", m[0], int(m[1] * 100)])
	player.set_third_person(false)
	for h: HoldLayer in [bar._near_hold, bar._far_hold]:
		h.pause = 0.0
	bar._rest(0.0)


## A hole as it looks from both sides.
func _hole_views(args: Dictionary, part: String) -> void:
	_shots = args
	_shots["part"] = part
	await call("_try_" + part)


var _shots := {}
