class_name TerminalTest
extends HospitalTest
## The tests of HospitalTest for the buildings of the airports (see Airports). --only=@TVC means all at that airport, --only=@TVC:t only those of
## a kind (t terminal, g private planes, h hangar, n row of hangars, x freight, m museum, o office).
## `--headless -- --radius=0 --far=0 --terminal=scan [--only=@LAN] [--part=0/4] [--every=10] [--furnish=1 --pieces=1] [--draw=DIR]`,
## `--terminal=views --only=@GRR:t --shot=out.png [--rooms=ap_gates,ap_claim] [--each=1]`, `--terminal=outside --only=@GRR:t --shot=out.png
## [--look=main,bays,apron,whole,air]`, `--fixed-fps 60 -- --terminal=walk --only=@TVC:t`, `--terminal=overlaps`, `--terminal=names`,
## `--fixed-fps 60 -- --terminal=gates --only=@TVC`: walks through every jet bridge into the plane, and down the stairs of its cab.


func run(main: Node, args: Dictionary) -> void:
	if _what(args) == "gates":
		await _all_gates(main, args)
		get_tree().quit()
		return
	await super(main, args)


func _which() -> String:
	return Airports.SET


func _word() -> String:
	return "terminal"


func _must() -> Dictionary:
	return AirportFurnish.AIR_MUST


func _ways() -> Array:
	return ["main", "bays", "back", "apron"]


func _exterior() -> HospitalExterior:
	return AirportExterior.new()


func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["main", "bays", "back", "apron"]:
		if h[what] is Array:
			spots.append([what, Vector2(h[what][0], h[what][1]), Vector2.from_angle(deg_to_rad(h[what][2] + 24.0)), 2.4, {"main": 18.0, "bays": 26.0, "back": 26.0, "apron": 16.0}[what], 2.6])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.RIGHT
	for what: String in ["main", "bays"]:
		if h[what] is Array:
			way = Vector2.from_angle(deg_to_rad(h[what][2] + 28.0))
			break
	spots.append(["whole", c, way, 4.0, 20.0 + (h.box as Rect2).size.length() * 0.6, 9.0])
	spots.append(["air", c, way, 0.0, 30.0 + (h.box as Rect2).size.length() * 0.5, 45.0])
	return spots


## From the hall through each jet bridge: to the plane if one stands there, and down to the apron.
func _all_gates(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var good := 0
	var bad := 0
	for h: Dictionary in _sites():
		if h.gates.is_empty() or args.has("only") and not _fits(h, args):
			continue
		var every := int(args.get("every", "1"))
		for n in range(0, h.gates.size(), every):
			var g: Array = h.gates[n]
			if args.has("gate") and not String(g[10]) in String(args.gate).split(","):
				continue
			var p := Vector2(h.x, h.y0) + Vector2(g[2], g[3])
			world.set_origin_near(p)
			player.set_flying(true)
			player.global_position = world.to_scene(p, 320.0)
			world.load_now(p, 1)
			for _f in 5:
				await get_tree().process_frame
			var tile: Dictionary = h.bld[int(g[0])]
			var k := Vector2i(int(tile.tile[0]), int(tile.tile[1]))
			var link := {}
			var floor_ := 0.0
			var key := ""
			for bi: int in world._loaded[k].doors.size():
				var plan: Dictionary = world._loaded[k].doors[bi]
				if plan.has("hosp") and plan.hosp.get("key", "") == h.key:
					for l: Dictionary in plan.get("links", []):
						if l.has("gate") and int(l.gate) == n:
							link = l
							key = Openings.key_of(k, bi)
							floor_ = float(tile.w[int(g[1])].z) + int(l.k) * float(tile.w[int(g[1])].s)
			if link.is_empty():
				bad += 1
				print("  %s gate %s: no opening in the wall" % [h.c, g[10]])
				continue
			var way := AirportExterior.route(world._loaded[k].data, h, link, floor_)
			if way.is_empty():
				bad += 1
				print("  %s gate %s: no room for a bridge" % [h.c, g[10]])
				continue
			var fine := true
			for part: String in ["in", "down"]:
				var spots: Array = way[part].map(func(q): return world.to_scene(Vector2(k) * 1000.0 + Vector2(q.x, 1000.0 - q.z), q.y))
				player.set_flying(true)
				player.global_position = spots[0] + Vector3(0, 0.1, 0)
				for _f in 900:
					await get_tree().process_frame
					OS.delay_msec(2)
					if _f > 40 and is_instance_valid(world._interiors.get(key, {}).get("node")) and world.interiors_pending() == 0:
						break
				player.global_position = spots[0] + Vector3(0, 0.1, 0)
				player.velocity = Vector3.ZERO
				player.set_flying(false)
				if args.has("debug"):
					print("   starts at %.2f, floors %s, spots %s, %s" % [spots[0].y, [0.0, 0.5, 1.0].map(func(f): return snappedf(_under(player, (spots[0] as Vector3).lerp(spots[1], f)), 0.01)), spots, key])
					var it: Dictionary = world._interiors.get(key, {})
					print("   ", it.get("node"), " ", it.node.global_position if is_instance_valid(it.get("node")) else "-", " ", it.keys(), " origin ", world.to_scene(Vector2(k) * 1000.0, 0.0))
				for q in range(1, spots.size()):
					var goal: Vector3 = spots[q]
					var frames := 0
					var last := Vector3.INF
					player.auto_move = Vector2(0, -1)
					while Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length() > 0.35 and frames < 1500:
						if frames % 60 == 59:
							if last.distance_to(player.global_position) < 0.15:
								break
							last = player.global_position
						var d := goal - player.global_position
						player.set_look(atan2(-d.x, -d.z), 0.0)
						frames += 1
						await get_tree().physics_frame
					player.auto_move = Vector2.ZERO
					var off := Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length()
					var low := goal.y - player.global_position.y
					if off > 0.5 or absf(low) > 0.6:
						fine = false
						print("  %s gate %s (%s): stuck on the way %s to point %d, %.1f m off, %.2f m too %s, %s, ahead: %s" % [h.c, g[10], "no plane" if int(g[6]) < 0 else PlaneKit.TYPES[int(g[6])], part, q, off, absf(low), "low" if low > 0.0 else "high", key, _ahead(player, goal)])
						break
			good += int(fine)
			bad += int(not fine)
	print("GATES good=%d bad=%d" % [good, bad])


## How high the floor under the player is, or -INF.
func _under(player: Player, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 30.0, 0), player.collision_mask)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else -INF


## What is in the way of the player to a point.
func _ahead(player: Player, goal: Vector3) -> String:
	var way := (goal - player.global_position) * Vector3(1, 0, 1)
	var out := "from %s to %s: " % [player.global_position.snappedf(0.01), goal.snappedf(0.01)]
	for y: float in [0.1, 0.4, 1.0, 1.6]:
		var from := player.global_position + Vector3(0, y, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + way.normalized() * 1.2, player.collision_mask)
		q.exclude = [player.get_rid()]
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			out += "%.1f: %s at %.2f n %s; " % [y, "%s %s %s" % [(hit.collider as Node).get_path(), (hit.collider as Node).get_parent().get_children().slice(0, 3), (hit.collider as Node).get_parent().get_meta_list()], from.distance_to(hit.position), (hit.normal as Vector3).snappedf(0.01)]
	return out
