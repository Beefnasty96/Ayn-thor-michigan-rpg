class_name HotelTest
extends HospitalTest
## The tests of HospitalTest for the hotels (see Hotels): `--headless -- --radius=0 --far=0 --hotel=scan [--only=horriday] [--part=0/4]
## [--furnish=1 --pieces=1] [--draw=DIR]`, `--hotel=views --only=horriday --shot=out.png [--rooms=ho_king,ho_lobby] [--each=1]`,
## `--hotel=outside --only=horriday --shot=out.png [--look=main,sign,rooms,whole,air]`, `--fixed-fps 60 -- --hotel=walk --only=horriday`.
## `--fixed-fps 60 -- --hotel=motel --only=lincoln [--count=12]` climbs the stairs of motels and walks into their rooms;
## --kinds=lhsicrw does the doors of the others.
## --every=50 takes only every fiftieth of them.


func run(main: Node, args: Dictionary) -> void:
	if _what(args) == "motel":
		await _motels(main, args)
		get_tree().quit()
		return
	await super(main, args)


func _which() -> String:
	return Hotels.KIND


func _word() -> String:
	return "hotel"


func _must() -> Dictionary:
	return HotelFurnish.HOTEL_MUST


func _ways() -> Array:
	return ["main"]


func _exterior() -> HospitalExterior:
	return HotelExterior.new()


func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["main", "sign"]:
		if h[what] is Array:
			spots.append([what, Vector2(h[what][0], h[what][1]), Vector2.from_angle(deg_to_rad(h[what][2] + 24.0)), 2.6 if what != "sign" else 3.0, {"main": 20.0, "sign": 12.0}[what], {"main": 3.0, "sign": 2.2}[what]])
	# Along a motel's doors.
	for b: Dictionary in h.bld:
		for w: Dictionary in b.w:
			if w.has("m") and spots.all(func(s): return s[0] != "rooms"):
				var q := int(w.m[0][0])
				var a := Vector2(w.o[q * 2], w.o[q * 2 + 1])
				var e := Vector2(w.o[(q * 2 + 2) % w.o.size()], w.o[(q * 2 + 3) % w.o.size()])
				var area := 0.0
				for k in w.o.size() / 2:
					area += float(w.o[k * 2]) * float(w.o[(k * 2 + 3) % w.o.size()]) - float(w.o[(k * 2 + 2) % w.o.size()]) * float(w.o[k * 2 + 1])
				var d := (e - a).normalized()
				var out := Vector2(d.y, -d.x) * signf(area)
				spots.append(["rooms", a.lerp(e, 0.4), (out + d * 0.8).normalized(), 1.6, 15.0, 2.2])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.from_angle(deg_to_rad(h.main[2] + 25.0)) if h.main is Array else Vector2.RIGHT
	spots.append(["whole", c, way, 4.0, 32.0 + (h.box as Rect2).size.length() * 0.5, 14.0])
	spots.append(["air", c, way, 0.0, 60.0 + (h.box as Rect2).size.length() * 0.5, 75.0])
	return spots


func _tiles(h: Dictionary) -> Dictionary:
	var out := super(h)
	if h.sign is Array:
		out[Vector2i(floori((float(h.x) + float(h.sign[0])) / Hospital.TILE), floori((float(h.y0) + float(h.sign[1])) / Hospital.TILE))] = true
	return out


# ------------------------------------------------------------------ motels on foot

func _frames(n: int) -> void:
	for _f in n:
		await get_tree().physics_frame


## Put down at a place on tile k, looking the way `to` is.
func _stand(main: Node, k: Vector2i, uv: Vector2, high: float, to: Vector2) -> void:
	var player: Player = main.player
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	player.global_position = main.streamer.to_scene(Vector2(k.x * Hospital.TILE + uv.x, (k.y + 1) * Hospital.TILE - uv.y), high)
	player.set_look(atan2(-to.x, -to.y), 0.0)
	await get_tree().process_frame
	player.set_flying(false)
	await _frames(12)


## What is in the way of the player.
func _ahead(player: Player, to: Vector2) -> String:
	var there := Vector3(to.x, 0.0, to.y)
	var out := ""
	for y: float in [0.1, 0.5, 1.0, 1.6]:
		for aside: float in [-0.28, 0.0, 0.28]:
			var from := player.global_position + Vector3.UP * y + there.rotated(Vector3.UP, PI / 2) * aside
			var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + there * 0.9, player.collision_mask, [player.get_rid()]))
			if not hit.is_empty():
				out += "; %.1f up %+.1f: %s %.2f" % [y, aside, String(hit.collider.name), from.distance_to(hit.position)]
	for q in player.get_slide_collision_count():
		var c := player.get_slide_collision(q)
		out += "; touches %s at %s, normal %s" % [c.get_collider().name, player.to_local(c.get_position()).snappedf(0.01), c.get_normal().snappedf(0.01)]
	return out


func _motels(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	await _frames(10)
	var n := 0
	var every := int(args.get("every", "1"))
	var total := [0, 0, 0, 0]
	for h: Dictionary in _sites():
		if not String(args.get("kinds", "m")).contains(h.k) or args.has("only") and not String(h.n).to_lower().contains(String(args.only).to_lower()):
			continue
		n += 1
		if n % every != 0:
			continue
		player.set_flying(true)
		player.global_position = world.to_scene(Vector2(h.x, h.y0), 500.0)
		HotelExterior.flights = []
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
		var stairs: Array = HotelExterior.flights.duplicate()
		HotelExterior.flights = null
		for f: Array in stairs.slice(0, 6):
			if not tiles.has(f[0]):
				continue
			total[1] += 1
			var way: Vector2 = (f[2] - f[1]).normalized()
			await _stand(main, f[0], f[1] - way * 1.0, float(f[4]) + 0.3, way)
			player.auto_move = Vector2(0, -1)
			var up := false
			for _t in 60:
				await _frames(10)
				var w := world.to_world(player.global_position)
				var here := Vector2(w.x - f[0].x * Hospital.TILE, (f[0].y + 1) * Hospital.TILE - w.y)
				if (here - f[2]).dot(way) > -0.35:
					up = true
					break
			var why := _ahead(player, way) if not up else ""
			player.auto_move = Vector2.ZERO
			await _frames(6)
			var rest: float = player.global_position.y - world.to_scene(Vector2(h.x, h.y0), f[5]).y
			if up and absf(rest) < 0.3:
				total[0] += 1
			else:
				print("  %s: stairs on %s at %s: up %s, %.2f over the gallery%s" % [h.n, f[0], f[1], up, rest, why])
		var doors := []
		for k: Vector2i in tiles:
			for bi in world._loaded[k].doors.size():
				var d: Dictionary = world._loaded[k].doors[bi]
				if String(d.get("kind", "")) == "hotel":
					for q in InteriorBuilder.all_doors(d).size():
						doors.append([k, bi, q])
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		for _q in mini(doors.size(), int(args.get("count", "4"))):
			var e: Array = doors.pop_at(rng.randi() % doors.size())
			var plan := world.door_of(e[0], e[1])
			var d: Dictionary = InteriorBuilder.all_doors(plan)[e[2]]
			total[3] += 1
			await _stand(main, e[0], d.c - (d["in"] as Vector2) * 1.0, float(plan.floor) + 0.15, d["in"])
			var key := Openings.key_of(e[0], e[1])
			for _t in 600:
				await get_tree().process_frame
				OS.delay_msec(3)
				if world._interiors.get(key, {}).get("node") != null and world.interiors_pending() == 0:
					break
			world.openings.set_locked(key, e[2], false)
			world.openings.set_door(key, e[2], true)
			await _frames(20)
			player.auto_move = Vector2(0, -1)
			await _frames(75)
			player.auto_move = Vector2.ZERO
			var w := world.to_world(player.global_position)
			var here := Vector2(w.x - e[0].x * Hospital.TILE, (e[0].y + 1) * Hospital.TILE - w.y)
			var far: float = (here - d.c).dot(d["in"])
			var y: float = player.global_position.y - world.to_scene(w, plan.floor).y
			if far > 0.5 and absf(y) < 0.3:
				total[2] += 1
			else:
				print("  %s: door %d of %s at %s: %.2f m in, %.2f up, inside there: %s%s" % [h.n, e[2], key, d.c, far, y, world._interiors.get(key, {}).get("node") != null, _ahead(player, d["in"])])
		print("MOTEL %s: stairs %d of %d, doors %d of %d so far" % [h.n, total[0], total[1], total[2], total[3]])
		if args.has("only") or n / every >= int(args.get("sites", "10")):
			break
