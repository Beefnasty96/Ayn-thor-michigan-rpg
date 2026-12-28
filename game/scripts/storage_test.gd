class_name StorageTest
extends HotelTest
## Tests of the self storage places (SelfStorage), all with `--radius=0 --far=0`:
## `--headless -- --storage=scan [--every=40] [--part=0/4] [--only=N] [--furnish=1] [--draw=1]` builds places and all their units,
## `--storage=outside --only=N[,N] --look=front,sign,gate,row,air --shot=x.png` takes pictures, with interiors of what is near,
## `--storage=views --theme=prepper,clown [--each=2] [--brand=N] --shot=x.png` looks into units,
## `--headless --fixed-fps 60 -- --storage=walk --only=N` pries a padlock off, rolls the door up and walks in,
## `--headless -- --storage=list [--kind=4] [--brand=0]` lists places with their numbers.


func run(main: Node, args: Dictionary) -> void:
	SelfStorage.sites_on(Vector2i.ZERO)
	match String(args.storage):
		"outside":
			await _look(main, args)
		"views":
			await _units(main, args)
		"walk":
			await _enter(main, args)
		"list":
			_list(args)
		_:
			_scan(main, args)
	get_tree().quit()


func _numbers(args: Dictionary) -> Array:
	if args.has("only"):
		return Array(String(args.only).split(",")).map(func(s): return int(s))
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	return range(SelfStorage._sites.size()).filter(func(n): return n % int(args.get("every", "1")) == 0 and n / int(args.get("every", "1")) % int(part[1]) == int(part[0]))


func _list(args: Dictionary) -> void:
	for n in SelfStorage._sites.size():
		var s: Dictionary = SelfStorage._sites[n]
		var kinds: Array = s.b.map(func(b): return int(b[7]))
		if args.has("kind") and not int(args.kind) in kinds or args.has("brand") and int(s.n) != int(args.brand):
			continue
		print("%d %s, %d buildings %s, sign %s, gates %d, tile %s" % [n, SelfStorage.name_of(int(s.n)), kinds.size(), kinds.slice(0, 8), s.s, (s.g as Array).size(), _tile(s)])


static func _tile(s: Dictionary) -> Vector2i:
	return Vector2i(floori((float(s.x) + float(s.b[0][0])) / 1000.0), floori((float(s.y) + float(s.b[0][1])) / 1000.0))


func _tiles_of(n: int) -> Array:
	var out := {}
	var s: Dictionary = SelfStorage._sites[n]
	for b: Array in s.b:
		out[Vector2i(floori((float(s.x) + float(b[0])) / 1000.0), floori((float(s.y) + float(b[1])) / 1000.0))] = true
	return out.keys()


# ------------------------------------------------------------------ all of them

func _scan(main: Node, args: Dictionary) -> void:
	var shared: Dictionary = WorldAssets.new().shared
	var bad := 0
	var total := {"buildings": 0, "units": 0, "doors": 0, "lock": 0, "shut": 0, "up": 0}
	var themes := {}
	var pieces := {}
	for n: int in _numbers(args):
		var trouble := []
		var ms := 0
		var slow := 0
		var units := 0
		var tall_step := 0.0
		for k: Vector2i in _tiles_of(n):
			var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
			if t.is_empty():
				trouble.append("no map of %s" % k)
				continue
			var before := Time.get_ticks_msec()
			var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
			ms += Time.get_ticks_msec() - before
			for s: Dictionary in t.sto:
				if s.n != n:
					continue
				for bi: int in s.bis:
					var b: Dictionary = t.vec.buildings[bi]
					var sto: Dictionary = b.sto
					total.buildings += 1
					units += sto.units.size()
					if sto.units.is_empty() and int(sto.kind) != SelfStorage.STORE:
						trouble.append("%d: kind %d of %.0f x %.0f without units %s" % [bi, sto.kind, sto.long, sto.wide, sto.ways])
					for u: Dictionary in sto.units:
						themes[u.theme] = int(themes.get(u.theme, 0)) + 1
						total[u.state] += 1
						if u.r.size.x < 1.0 or u.r.size.y < 1.0:
							trouble.append("%d: a unit of %s" % [bi, u.r.size])
					# Do any of them overlap?
					var rects: Array = sto.units.map(func(u): return u.r) + sto.halls + [sto.office, sto.load]
					for i in rects.size():
						for j in range(i + 1, rects.size()):
							var both: Rect2 = (rects[i] as Rect2).intersection(rects[j])
							if both.get_area() > 0.05 and not (i >= sto.units.size() and j < sto.units.size() + sto.halls.size() and false):
								trouble.append("%d: %s and %s overlap" % [bi, rects[i], rects[j]])
								break
					var plan: Dictionary = tile.doors[bi]
					if plan.is_empty():
						trouble.append("%d: no way in, kind %d" % [bi, sto.kind])
						continue
					var doors := InteriorBuilder.leaves(plan)
					total.doors += doors.size()
					for d: Dictionary in doors:
						tall_step = maxf(tall_step, float(d.floor) - float(d.ground))
					before = Time.get_ticks_msec()
					var r := InteriorBuilder.build(b, t, plan)
					slow = maxi(slow, Time.get_ticks_msec() - before)
					if r.is_empty():
						trouble.append("%d: nothing inside" % bi)
						continue
					var want: int = sto.units.size() + sto.halls.size() + int((sto.office as Rect2).has_area()) + int((sto.load as Rect2).has_area())
					if r.homes.size() != want:
						trouble.append("%d: %d homes, not %d" % [bi, r.homes.size(), want])
					if args.has("furnish"):
						for e: Dictionary in r.homes:
							var of: String = e.theme if e.has("theme") else e.use
							var list: Array = HomeFurnish.furnisher(e).furnish(e)
							var p: Array = pieces.get_or_add(of, [0, 0, 0])
							p[0] += 1
							p[1] += list.size()
							p[2] += int(list.is_empty())
							HomeFurnish.build([e])
		total.units += units
		bad += int(not trouble.is_empty())
		print("  %d %s: %d units, step %.2f, tiles %d ms, inside at most %d ms%s" % [n, SelfStorage.name_of(int(SelfStorage._sites[n].n)), units, tall_step, ms, slow, "" if trouble.is_empty() else "   TROUBLE " + ", ".join(trouble.slice(0, 5))])
	print("STORAGE done=%d bad=%d %s" % [_numbers(args).size(), bad, total])
	var names := themes.keys()
	names.sort_custom(func(a, b): return themes[a] > themes[b])
	print("  themes: ", ", ".join(names.map(func(x): return "%s %d" % [x, themes[x]])))
	for of: String in pieces:
		print("  %-12s %5d rooms, %.1f pieces, %d with nothing" % [of, pieces[of][0], float(pieces[of][1]) / pieces[of][0], pieces[of][2]])


# ------------------------------------------------------------------ pictures

func _look(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 66
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	var world: WorldStreamer = main.streamer
	for n: int in _numbers(args):
		var s: Dictionary = SelfStorage._sites[n]
		main.player.global_position = world.to_scene(Vector2(s.x + s.b[0][0], s.y + s.b[0][1]), 300.0)
		for k: Vector2i in _tiles_of(n):
			world.load_now(Vector2(k) * 1000.0 + Vector2.ONE * 500.0, 0)
		for _f in 5:
			await get_tree().process_frame
		var spots := []                      # [what, at, how high, from, how high]
		var o := Vector2(s.x, s.y)
		if s.s is Array:
			var d := Vector2.from_angle(deg_to_rad(float(s.s[2]) + 24.0))
			spots.append(["sign", o + Vector2(s.s[0], s.s[1]), 4.6 if int(s.s[3]) else 2.2, d * (13.0 if int(s.s[3]) else 9.0), 2.0])
		var main_: Array = s.b[0]
		for b: Array in s.b:
			if int(b[7]) > int(main_[7]):
				main_ = b
		var f := Vector2.from_angle(deg_to_rad(float(main_[2])))
		var c := o + Vector2(main_[0], main_[1])
		spots.append(["front", c + f * float(main_[3]) * 0.5, 2.6, f.rotated(0.5) * (10.0 + float(main_[4]) * 0.5), 2.4])
		# Along the first row with doors, from between the rows.
		var right := f.orthogonal()
		for b: Array in s.b:
			if int(b[7]) <= SelfStorage.ROW_OFFICE and String(b[9]) .contains("1"):
				var g := Vector2.from_angle(deg_to_rad(float(b[2])))
				var side_ := g.orthogonal()                       # (left when one looks at the front from outside is on this side)
				var mid := o + Vector2(b[0], b[1])
				for e: float in [1.0, -1.0]:
					spots.append(["row" if e > 0.0 else "row2", mid + side_ * e * float(b[4]) * 0.5 - g * 2.0, 1.3, side_ * e * 5.5 + g * 7.5, 1.7])
				break
		if not (s.g as Array).is_empty():
			var a := o + Vector2(s.g[0][0], s.g[0][1])
			var z := o + Vector2(s.g[0][2], s.g[0][3])
			var way := (z - a).orthogonal().normalized()
			if way.dot((a + z) * 0.5 - c) < 0.0:
				way = -way
			spots.append(["gate", (a + z) * 0.5, 1.0, way.rotated(0.4) * 9.0, 1.8])
		spots.append(["air", c, 0.0, (f + right * 0.6).normalized() * 75.0, 55.0])
		for p: Array in spots:
			if not p[0] in String(args.get("look", "front,sign,gate,row,air")).split(","):
				continue
			var y := world.height_at(p[1])
			var from: Vector2 = p[1] + p[3]
			var y1 := world.height_at(from)
			y1 = y if is_nan(y1) or p[0] == "air" else y1
			main.player.global_position = world.to_scene(from, y1 + 0.5)
			main.player.set_flying(true)
			for _f in 90 if p[0] in ["front", "row", "row2"] else 5:
				await get_tree().process_frame
				OS.delay_msec(10)
			cam.global_position = world.to_scene(from, y1 + p[4])
			cam.look_at(world.to_scene(p[1], y + p[2]))
			RenderingServer.render_loop_enabled = true
			for _f in 3:
				await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var file := "%s_%d_%s.jpg" % [String(args.path).replace(".png", ""), n, p[0]]
			get_viewport().get_texture().get_image().save_jpg(file, 0.92)
			print("Saved ", file, " ", SelfStorage.name_of(int(s.n)))


func _units(main: Node, args: Dictionary) -> void:
	pass


func _enter(main: Node, args: Dictionary) -> void:
	pass
