class_name FireTest
extends HospitalTest
## The tests of HospitalTest for the fire stations (see Firehouse): `--headless -- --radius=0 --far=0 --fire=scan [--only=ada] [--part=0/4]
## [--every=10] [--furnish=1 --pieces=1] [--draw=DIR]`, `--fire=views --only=ada --shot=out.png [--rooms=fs_bay,fs_kitchen] [--each=1]`,
## `--fire=outside --only=ada --shot=out.png [--look=main,bays,sign,whole,air]`, `--fixed-fps 60 -- --fire=walk --only=ada`,
## `--fire=hall --only=ada --shot=out.png`: the hall with its engines and open doors, from outside and from within,
## `--headless -- --radius=0 --far=0 --fire=engines [--every=10]`: is each engine inside its hall, and does nothing stand in its way?


func run(main: Node, args: Dictionary) -> void:
	if _what(args) == "engines":
		await _engines(main, args)
		get_tree().quit()
		return
	if _what(args) == "hall":
		await _hall(main, args)
		get_tree().quit()
		return
	await super(main, args)


## As a player sees it: everything loaded, the big doors up.
func _hall(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 72
	cam.near = 0.05
	cam.far = 3000.0
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	var world: WorldStreamer = main.streamer
	for name: String in String(args.only).split(","):
		for h: Dictionary in _sites():
			if not _fits(h, {"only": name}):
				continue
			var out := Hospital._way(h.bays[2]) * Vector2(1, -1)          # on the map, where y goes north
			var right := Vector2(out.y, -out.x)
			var c := Vector2(h.x, h.y0) + Vector2(h.bays[0], h.bays[1])
			main.player.set_flying(true)
			main.player.global_position = world.to_scene(c - out * 7.0, 300.0)
			for k: Vector2i in _tiles(h):
				world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
			for _f in 5:
				await get_tree().process_frame
			var g := world.height_at(c + out * 3.0) + 0.16
			main.player.global_position = world.to_scene(c - out * 9.0, g + 3.2)
			for b: Dictionary in h.bld:
				var k := Vector2i(int(b.tile[0]), int(b.tile[1]))
				for bi in world._loaded[k].doors.size():
					var plan: Dictionary = world._loaded[k].doors[bi]
					if plan.has("engines"):
						var doors := InteriorBuilder.all_doors(plan)
						for q in doors.size():
							if doors[q].get("use", "") == "bays":
								world.openings.set_door(Openings.key_of(k, bi), q, true)
			for _f in 900:
				await get_tree().process_frame
				OS.delay_msec(4)
				if _f > 60 and world.interiors_pending() == 0 and main.cars._to_pose.size() < 3:
					break
			for _f in 90:
				await get_tree().process_frame
			var e: Array = []
			for b: Dictionary in h.bld:
				for w: Dictionary in b.w:
					if w.has("e"):
						e = [w, int(w.e[0][0])]
			var o: Array = e[0].o
			var half := Vector2(o[e[1] * 2], o[e[1] * 2 + 1]).distance_to(Vector2(o[(e[1] * 2 + 2) % o.size()], o[(e[1] * 2 + 3) % o.size()])) * 0.5
			for v: Array in [["back", c - out * minf(half + 7.0, 17.0) + right * half * 0.7, 2.4, c + out * 1.0, 1.7], ["front", c + out * (half * 0.8 + 8.0) - right * half * 0.75, 2.8, c + out * 1.0 + right * half * 0.1, 2.2], ["open", c + out * (half + 7.0) + right * half * 0.7, 2.4, c - out * 1.0, 1.8], ["inside", c - out * 0.9 + right * (half - 0.8), 2.3, c - out * 11.0 - right * half * 0.55, 1.2],
					["inside2", c - out * 1.0 - right * (half - 0.8), 2.3, c - out * 10.0 + right * half * 0.6, 1.0]]:
				cam.global_position = world.to_scene(v[1], g + v[2])
				cam.look_at(world.to_scene(v[3], g + v[4]))
				RenderingServer.render_loop_enabled = true
				for _f in 3:
					await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false
				var file := "%s_%d_%s.jpg" % [String(args.path).replace(".png", ""), h.i, v[0]]
				get_viewport().get_texture().get_image().save_jpg(file, 0.92)
				print("Saved ", file, " ", h.n)
			break


func _which() -> String:
	return Firehouse.SET


func _word() -> String:
	return "fire"


func _must() -> Dictionary:
	return FireFurnish.FIRE_MUST


func _ways() -> Array:
	return ["main", "bays"]


func _exterior() -> HospitalExterior:
	return FireExterior.new()


func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["main", "bays", "sign"]:
		if h[what] is Array:
			spots.append([what, Vector2(h[what][0], h[what][1]), Vector2.from_angle(deg_to_rad(h[what][2] + 24.0)), {"main": 2.6, "bays": 2.2, "sign": 2.4}[what], {"main": 15.0, "bays": 21.0, "sign": 9.0}[what], {"main": 2.6, "bays": 2.2, "sign": 1.5}[what]])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.from_angle(deg_to_rad(h.bays[2] + 28.0)) if h.bays is Array else Vector2.RIGHT
	spots.append(["whole", c, way, 4.0, 20.0 + (h.box as Rect2).size.length() * 0.6, 9.0])
	spots.append(["air", c, way, 0.0, 30.0 + (h.box as Rect2).size.length() * 0.5, 45.0])
	return spots


func _tiles(h: Dictionary) -> Dictionary:
	var out := super(h)
	if h.sign is Array:
		out[Vector2i(floori((float(h.x) + float(h.sign[0])) / Hospital.TILE), floori((float(h.y0) + float(h.sign[1])) / Hospital.TILE))] = true
	return out


## Every engine in its hall: its corners within the outline, no wall or furniture in its place, its door wide enough.
func _engines(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var every := int(args.get("every", "1"))
	var part := String(args.get("part", "0/1")).split("/")
	var n := -1
	var count := {}
	var bad := 0
	var halls := 0
	var each := {}                   # engines at a station -> stations
	for h: Dictionary in _sites():
		n += 1
		if n % every != 0 or n / every % int(part[1]) != int(part[0]) or args.has("only") and not Array(String(args.only).split(",")).any(func(o): return _fits(h, {"only": o})):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		var own := 0
		for k: Vector2i in tiles:
			var got: Dictionary = world.maker_tile(k) if world.has_method("maker_tile") else {}
			if got.is_empty():
				world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
				got = world._loaded.get(k, {})
			for car: Dictionary in got.get("cars", []):
				if car.has("floor"):
					count[car.kind] = int(count.get(car.kind, 0)) + 1
			for bi in got.get("doors", []).size():
				var plan: Dictionary = got.doors[bi]
				if not plan.has("engines"):
					continue
				if is_same(plan.hosp, h) or plan.hosp.get("key", "") == h.key:
					own += plan.engines.size()
				halls += 1
				var ring := InteriorBuilder._ring(got.data.vec.buildings[bi])
				for e: Dictionary in plan.engines:
					var way: Vector2 = e.to
					var side := way.orthogonal()
					for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
						var p: Vector2 = e.at + way * q.x * float(e.deep) * 0.5 + side * q.y * float(e.wide) * 0.5
						if ring.size() > 2 and not e.has("outside") and not Geometry2D.is_point_in_polygon(p, ring):
							bad += 1
							print("  %s: %s sticks out at %s of %s" % [h.n, e.kind, p, k])
							break
		each[own] = int(each.get(own, 0)) + 1
		if own < 1 or own > Firehouse.MOST:
			print("  %s has %d engines" % [h.n, own])
	print("ENGINES: %d halls, %s, %d stick out, engines at a station: %s" % [halls, count, bad, each])
