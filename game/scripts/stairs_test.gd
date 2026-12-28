class_name StairsTest
extends Node
## Can you get through a floor beside the stairs, and does walking into things make you duck?
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --stairs=1 --at=LON,LAT [--count=8] [--skip=0] [--kind=house]
## Goes up and down all flights of the buildings around there while pushing to the sides, and walks into the walls and
## furniture of their rooms and into their outside walls. Exits 1 if a floor was in the middle of the player, or if the player ducked
## where there was room to stand.
##   ... --stairs=duck: only the walking into things. --stairs=wild: wanders about on the stairs at random, running and jumping too.

const PUSHES := [Vector2(1, 0), Vector2(-1, 0), Vector2(0.8, -0.8), Vector2(-0.8, -0.8), Vector2(0, -1)]

var trails := false
var main: Node3D
var player: Player
var streamer: WorldStreamer
var bad := [0, 0]                    ## a floor in the player, ducked for nothing


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	streamer = main.streamer
	while not streamer.is_loaded(streamer.tile_of(streamer.to_world(player.global_position))):
		await get_tree().process_frame
	await _wait(1.0)
	var here := streamer.to_world(player.global_position)
	var list := []
	for k: Vector2i in streamer._loaded:
		var doors: Array = streamer._loaded[k].get("doors", [])
		for bi in doors.size():
			var d: Dictionary = doors[bi]
			if d.has("facade") and (d.has("cellar") or int(d.facade.floors) > 1) and (not args.has("kind") or d.kind == args.kind):
				list.append([streamer._local(k, here).distance_to(d.c), k, bi])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var skip := int(args.get("skip", 0))
	var tried := [0, 0, 0]
	for e: Array in list.slice(skip, skip + int(args.get("count", 8))):
		var it := await _go_in(e[1], e[2])
		if it.is_empty():
			continue
		tried[0] += 1
		var plan := streamer.door_of(e[1], e[2])
		var at := "%s building %d (%s)" % [e[1], e[2], plan.kind]
		if args.has("show"):
			print("STAIRS %s: %s" % [at, _flights(it)])
			print("STAIRS bb %s floors %d outline %s" % [plan.bb, it.floors, InteriorBuilder._ring(streamer.building_of(e[1], e[2]))])
			continue
		if args.stairs == "wild":
			trails = args.has("trail")
			for f: Dictionary in _flights(it):
				tried[1] += await _wander(it, f, at, float(args.get("seconds", 120)))
			continue
		if args.stairs != "duck":
			for f: Dictionary in _flights(it):
				tried[1] += await _push(it, f, at)
		tried[2] += await _bump(it, plan, at)
	print("AUTOTEST stairs: %d buildings, %d walks on stairs, %d into things; %d times a floor in the player, ducked %d times for nothing" % [tried[0], tried[1], tried[2], bad[0], bad[1]])
	get_tree().quit(1 if bad != [0, 0] or tried[0] == 0 else 0)


func _wait(seconds: float) -> void:
	for _f in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _go_in(k: Vector2i, bi: int) -> Dictionary:
	var d := streamer.door_of(k, bi)
	var inside: Vector2 = d.c + d.in * 1.2
	player.set_flying(true)
	player.global_position = streamer.to_scene(Vector2(k.x * WorldStreamer.TILE + inside.x, (k.y + 1) * WorldStreamer.TILE - inside.y), float(d.floor) + 0.1)
	player.velocity = Vector3.ZERO
	streamer.update_interiors_now()
	var key := "%d_%d_%d" % [k.x, k.y, bi]
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 40000:
		await get_tree().process_frame
		var it: Dictionary = streamer._interiors.get(key, {})
		if it.get("node") != null and it.has("containers") and streamer.interiors_pending() == 0:
			return it
	return {}


## The flights of a building in its tile: [{"low", "high": the ends of the middle line, with their heights}, ...].
func _flights(it: Dictionary) -> Array:
	var out := []
	if it.has("cellar"):
		var c: Dictionary = it.cellar
		var high: Vector2 = c.top + c.dir * 0.7
		var low: Vector2 = high + c.dir * float(c.length)
		out.append({"low": Vector3(low.x, c.z, low.y), "high": Vector3(high.x, c.floor, high.y), "what": "from the basement"})
	if not (it.get("stair", {}) as Dictionary).is_empty():
		var s: Dictionary = it.stair
		for k in mini(int(it.floors) - 1, 2):
			var low: Vector2 = s.start + s.dir * 0.7
			var high: Vector2 = low + s.dir * float(s.length)
			var z: float = s.z + k * float(s.storey)
			out.append({"low": Vector3(low.x, z, low.y), "high": Vector3(high.x, z + float(s.storey), high.y), "what": "to floor %d" % (k + 2)})
	return out


func _place(at: Vector3) -> void:
	player.set_flying(false)
	player.stoop = 0.0
	player._duck(0.0001)
	player.global_position = at
	player.velocity = Vector3.ZERO


## What is over somebody's head, a step ahead too.
func _above() -> Array:
	var out := []
	for off: Vector3 in [Vector3.ZERO, player._way_ducked(player._heading.limit_length(0.5))]:
		var from := player.global_position + off + Vector3.UP * 0.9
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP, 1, [player.get_rid()]))
		if not hit.is_empty():
			out.append("%s %s at %.2f, %.2f ahead" % [hit.collider.get_path().get_concatenated_names().right(60), hit.collider.get_groups(), hit.position.y - player.global_position.y, off.length()])
	return out


## How deep a floor is in somebody at p, if they aren't in the opening for the stairs.
func _in_floor(f: Dictionary, p: Vector3) -> float:
	var low: Vector3 = f.low
	var high: Vector3 = f.high
	var way := Vector3(high.x - low.x, 0, high.z - low.z)
	var from := Vector3(p.x - low.x, 0, p.z - low.z)
	var along := from.dot(way.normalized())
	if absf(from.dot(way.normalized().cross(Vector3.UP))) < InteriorBuilder.STAIR_W * 0.5 + 0.02 and along > -0.02 and along < way.length() + 0.02:
		return 0.0
	var worst := 0.0
	for z: float in [low.y, high.y]:
		worst = maxf(worst, minf(z - p.y, p.y + Player.TALL - player.stoop - z))
	return worst


## Up and down and to all sides on a flight, at random. Returns how often it started again.
func _wander(it: Dictionary, f: Dictionary, at: String, seconds: float) -> int:
	var tile: Vector3 = streamer._loaded[it.k].node.global_position
	var low: Vector3 = f.low
	var high: Vector3 = f.high
	var rng := RandomNumberGenerator.new()
	rng.seed = it.bi
	var plan := streamer.door_of(it.k, it.bi)
	var ring := InteriorBuilder._ring(streamer.building_of(it.k, it.bi))
	var starts := 0
	var left := int(seconds * 60.0)
	while left > 0:
		var t := rng.randf_range(0.0, 1.0)
		_place(tile + low.lerp(high, t) + Vector3.UP * 0.35)
		player.set_look(atan2(low.x - high.x, low.z - high.z), 0.0)
		await _wait(0.2)
		starts += 1
		var before := []
		var trail := []
		for leg in 6:
			player.auto_move = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.6, 0.8)).limit_length(1.0)
			var fast := rng.randf() < 0.4
			if fast:
				Input.action_press("sprint")
			var frames := rng.randi_range(8, 45)
			var jump := rng.randi_range(0, frames * 2)
			before.append([player.auto_move.snapped(Vector2.ONE * 0.01), frames, "fast" if fast else "", "jump %d" % jump if jump < frames else ""])
			var worst := 0.0
			var where := Vector3.ZERO
			for n in frames:
				if n == jump:
					Input.action_press("jump")
				await get_tree().physics_frame
				if n == jump + 1:
					Input.action_release("jump")
				var here := player.global_position - tile
				trail.append("%.2f %.2f %.2f s%.2f %s%s" % [here.x, here.y, here.z, player.stoop, "" if player._whole(player.global_position) else "BLOCKED", " climbs" if player.climbing() else ""])
				if not Geometry2D.is_point_in_polygon(Vector2(here.x, here.z), ring):
					# Out: by a door?
					if not InteriorBuilder.all_doors(plan).any(func(d): return (d.c as Vector2).distance_to(Vector2(here.x, here.z)) < 1.6):
						worst = 9.0
						where = here
					break
				if player.climbing():
					continue
				var deep := _in_floor(f, here)
				if deep > worst:
					worst = deep
					where = player.global_position - tile
			Input.action_release("jump")
			Input.action_release("sprint")
			left -= frames
			if worst > 0.40:
				bad[0] += 1
				if bad[0] < 12:
					print("STAIRS %s, stairs %s: %s at %s (%.2f over the low end), from %.2f: %s" % [at, f.what, "through a wall" if worst == 9.0 else "a floor is %.2f m in the player" % worst, where, where.y - low.y, t, before])
					if trails:
						print("STAIRS   ", "\nSTAIRS   ".join(trail.slice(-140)))
				break
			var out := player.global_position - tile
			if not Geometry2D.is_point_in_polygon(Vector2(out.x, out.z), ring):
				break
		player.auto_move = Vector2.ZERO
	return starts


## Push to the sides everywhere on a flight. Returns how many walks that were.
func _push(it: Dictionary, f: Dictionary, at: String) -> int:
	var tile: Vector3 = streamer._loaded[it.k].node.global_position
	var low: Vector3 = f.low
	var high: Vector3 = f.high
	var way := Vector3(high.x - low.x, 0, high.z - low.z)
	var length := way.length()
	way /= length
	var side := Vector3(-way.z, 0, way.x)
	var walks := 0
	for down: bool in [false, true]:
		for t: float in [0.05, 0.3, 0.45, 0.6, 0.75, 0.9]:
			for push: Vector2 in PUSHES:
				for jump: bool in ([false, true] if absf(push.x) == 1.0 else [false]):
					var y := lerpf(low.y, high.y, minf(t * length / (length - 0.27), 1.0))
					_place(tile + Vector3(low.x, y + 0.06, low.z) + way * (t * length))
					player.set_look(atan2(-way.x, -way.z) + (PI if down else 0.0), 0.0)
					await _wait(0.1)
					player.auto_move = push
					walks += 1
					var worst := 0.0
					var where := Vector3.ZERO
					for n in 80:
						if jump and n % 25 == 5:
							player.velocity.y = Player.JUMP
						await get_tree().physics_frame
						var p := player.global_position - tile
						var deep := _in_floor(f, p)
						if deep > worst:
							worst = deep
							where = p
					player.auto_move = Vector2.ZERO
					if worst > 0.40:
						bad[0] += 1
						if bad[0] < 30:
							print("STAIRS %s, stairs %s: at %.2f of them, pushed %s%s%s: a floor is %.2f m in the player (%.2f m over the low end, %.2f to the side)" % [at, f.what, t, push, " looking down" if down else "",
								" jumping" if jump else "", worst, where.y - low.y, (where - low).dot(side)])
	return walks


## Is there room to stand here?
func _room_to_stand() -> bool:
	var from := player.global_position + Vector3.UP * 0.5
	var space := player.get_world_3d().direct_space_state
	for a in 9:
		var off := Vector3.ZERO if a == 8 else Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 8.0) * 0.36
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + off, from + off + Vector3.UP * (Player.TALL - 0.44), 1, [player.get_rid()])).is_empty():
			return false
	return true


## Walk into what stands in the rooms, and into the outside walls. Returns how many walks that were.
func _bump(it: Dictionary, plan: Dictionary, at: String) -> int:
	var tile: Vector3 = streamer._loaded[it.k].node.global_position
	var from := []
	for e: Dictionary in it.homes:
		if int(e.k) > 1 or e.room.reach == null:
			continue
		var spots: Array = e.room.reach.spots()
		for n in mini(4, spots.size()):
			var p: Vector2 = e.room.frame.to_uv(spots[(n * 7919 + 13) % spots.size()])
			from.append([Vector3(p.x, float(e.z) + 0.05, p.y), "in a %s on floor %d" % [e.room.role, int(e.k) + 1]])
		if from.size() > 60:
			break
	var ring := InteriorBuilder._ring(streamer.building_of(it.k, it.bi))
	var turn := 1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		if a.distance_to(b) < 2.0:
			continue
		var e := (b - a).normalized()
		var out := Vector2(e.y, -e.x) * turn
		for x: float in [0.3, 0.7]:
			var p := a.lerp(b, x) + out * 1.2
			if InteriorBuilder._inside_other(streamer._loaded[it.k].occ, p, -1):
				continue
			from.append([Vector3(p.x, MapTileBuilder.height_at(streamer._loaded[it.k].data, p.x, p.y) + 0.25, p.y), "outside", -out])
	var walks := 0
	for s: Array in from:
		for n in (8 if s.size() == 2 else 1):
			_place(tile + s[0])
			player.set_look(n * TAU / 8.0 if s.size() == 2 else atan2(-s[2].x, -s[2].y), 0.0)
			await _wait(0.1)
			player.auto_move = Vector2(0, -1)
			walks += 1
			for _f in 50:
				await get_tree().physics_frame
				if player.stoop > 0.03 and _room_to_stand():
					bad[1] += 1
					if bad[1] < 20:
						print("STAIRS %s: ducks %.2f m %s at %s, under %s" % [at, player.stoop, s[1], player.global_position - tile, _above()])
					break
			player.auto_move = Vector2.ZERO
	return walks
