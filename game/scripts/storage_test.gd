class_name StorageTest
extends HotelTest
## Tests of the self storage places (SelfStorage), all with `--radius=0 --far=0`:
## `--headless -- --storage=scan [--every=40] [--part=0/4] [--only=N] [--furnish=1] [--draw=1]` builds places and all their units,
## `--storage=outside --only=N[,N] --look=front,sign,gate,row,air --shot=x.png` takes pictures, with interiors of what is near,
## `--storage=inside --only=N --shot=x.png` its store or office, where people load, a corridor,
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
		"inside":
			await _inside(main, args)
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
						for stall: Dictionary in tile.lot_plan.stalls:
							if d.has("unit") and not plan.get("inside", []).has(d) and d.c.distance_to(stall.at) < ParkingLots.UNIT_DOOR - 0.1:
								trouble.append("%d: parking %.1f m from unit %s, %s" % [bi, d.c.distance_to(stall.at), d.no, stall])
								break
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

## The store or the office of a place, where people load and its corridors, from their ends.
func _inside(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 72
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	var world: WorldStreamer = main.streamer
	for n: int in _numbers(args):
		var s: Dictionary = SelfStorage._sites[n]
		main.player.set_flying(true)
		main.player.global_position = world.to_scene(Vector2(s.x, s.y), 300.0)
		for k: Vector2i in _tiles_of(n):
			world.load_now(Vector2(k) * 1000.0 + Vector2.ONE * 500.0, 0)
		var shown := {}
		for k: Vector2i in _tiles_of(n):
			for one: Dictionary in _offices(world, k):
				if shown.size() > 5:
					break
				main.player.global_position = world.to_scene(Vector2(k.x * 1000.0 + one.p.x, (k.y + 1) * 1000.0 - one.p.y), one.z + 0.2)
				var key := Openings.key_of(k, one.bi)
				var since := Time.get_ticks_msec()
				while Time.get_ticks_msec() - since < 15000 and world._interiors.get(key, {}).get("homes", []).is_empty():
					await get_tree().process_frame
				var homes: Array = world._interiors.get(key, {}).get("homes", [])
				for e: Dictionary in homes:
					var what := "%s%d" % [e.use, e.get("brand", 0)]
					if e.use == "su_unit" or shown.has(what) or e.room.area < 12.0:
						continue
					shown[what] = true
					var box: Rect2 = e.room.box
					var a := 0 if box.size.x > box.size.y else 1
					var from := box.get_center()
					var to := from
					from[a] = box.position[a] + 0.5
					from[1 - a] += box.size[1 - a] * 0.22
					to[a] = box.position[a] + minf(box.size[a], 9.0)
					if e.use == "su_store" or e.use == "su_office":
						from = box.position + Vector2(0.4, 0.9)
						to = Vector2(box.end.x - 1.0, box.get_center().y + 0.8)
					var w := func(p: Vector2, up: float) -> Vector3:
						var uv: Vector2 = e.room.frame.to_uv(p)
						return world.to_scene(Vector2(k.x * 1000.0 + uv.x, (k.y + 1) * 1000.0 - uv.y), float(e.z) + up)
					if e.use == "su_store":
						from = Vector2(box.position.x + 0.3, box.get_center().y)
						for o: Array in e.open:
							if int(o[0]) == 3:
								from.y = (float(o[1]) + float(o[2])) * 0.5
						to = Vector2(box.end.x - 2.0, from.y)
					main.player.global_position = w.call(from, 0.1)
					since = Time.get_ticks_msec()
					while Time.get_ticks_msec() - since < 9000 and not world._interiors[key].get("mart", {}).get(homes.find(e)) is Dictionary:
						await get_tree().process_frame
					for _f in 70:
						await get_tree().process_frame
						OS.delay_msec(12)
					cam.global_position = w.call(from, 1.75)
					cam.look_at(w.call(to, 1.05))
					RenderingServer.render_loop_enabled = true
					for _f in 3:
						await RenderingServer.frame_post_draw
					RenderingServer.render_loop_enabled = false
					var file := "%s_%d_%s.jpg" % [String(args.path).replace(".png", ""), n, what]
					get_viewport().get_texture().get_image().save_jpg(file, 0.92)
					print("Saved ", file, " ", box.size)


func _offices(world: WorldStreamer, k: Vector2i) -> Array:
	var out := []
	var plans: Array = world._loaded[k].doors
	for bi in plans.size():
		if not plans[bi].is_empty() and plans[bi].kind == SelfStorage.KIND and InteriorBuilder.leaves(plans[bi]).any(func(d): return d.get("use", "") in ["main", "load"]):
			out.append({"bi": bi, "p": plans[bi].c + plans[bi]["in"] * 1.2, "z": float(plans[bi].floor)})
	return out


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


## Units as they are, in every size, with a wall like in the real ones. --theme=store and --theme=office: those of a U-Howl or --brand.
func _units(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 72
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	var themes: Array = SelfStorage.THEMES.keys()
	if args.has("theme"):
		themes = Array(String(args.theme).split(","))
	var assets := WorldAssets.new()
	var made := {}
	for theme: String in themes:
		for n in int(args.get("each", "1")):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([theme, n, args.get("seed", "1")])
			var size: Vector2 = [Vector2(3.05, 6.1), Vector2(3.05, 3.05), Vector2(1.52, 3.05), Vector2(4.6, 9.1), Vector2(3.05, 9.1), Vector2(6.1, 9.1)][(n + 0) % 6]
			if theme == "vehicle":
				size.y = maxf(size.y, 6.1)
				size.x = maxf(size.x, 3.05)
			var room := theme in ["store", "office"]
			if room:
				size = Vector2(11.0, 9.0) if theme == "store" else Vector2(5.0, 6.0)
			var brand := int(args.get("brand", str(rng.randi() % SelfStorage.BRANDS.size() if theme != "store" else 0)))
			var it := StorageBuilder.new()
			it.sto = {"o": Vector2.ZERO, "ex": Vector2(1, 0), "ey": Vector2(0, 1), "long": 90.0, "wide": 90.0, "site": {"brand": brand, "seed": rng.randi() % 9999}, "seed": n, "kind": SelfStorage.ROW,
				"units": [], "halls": [], "office": Rect2(), "load": Rect2()}
			it.fr = SelfStorage.frame(it.sto)
			it.g = InteriorBuilder.Geo.new(it.fr)
			it.plan = {"floor": 0.0}
			var r := Rect2(Vector2(20, 20), size)
			var door := [0, r.get_center().x, minf(size.x - 0.34, 2.7), 2.3]
			var u := {"r": r, "ways": [door], "in": false, "top": 2.6, "n": 100 + n, "theme": theme, "state": "lock", "seed": rng.randi()}
			if theme == "vehicle":
				u["car"] = SelfStorage._car_for(u, size.y, rng)
				if u.car.is_empty():
					u.erase("car")
			it.sto.units = [u] if not room else []
			it.gaps = [{"a": 0, "line": r.position.y, "t0": door[1] - door[2] * 0.5, "t1": door[1] + door[2] * 0.5, "h": door[3]}]
			if room:            # its front is side 3
				r = Rect2(Vector2(20, 20), Vector2(size.y, size.x))
				it.gaps = [{"a": 1, "line": r.position.x, "t0": r.get_center().y - 0.95, "t1": r.get_center().y + 0.95, "h": 2.2}]
				if theme == "store":
					it.sto.kind = SelfStorage.STORE
				it.sto.office = r
			it.rooms = [{"r": r, "what": "office" if room else "unit", "top": 3.2 if room else 2.6, "n": 0 if not room else -1}]
			it._room(it.rooms[0])
			it._homes()
			var e: Dictionary = it.homes[0]
			e.erase("fate")
			if u.has("car"):
				e["car"] = u.car
			var h := HomeFurnish.furnisher(e)
			var list := h.furnish(e)
			var out := HomeFurnish.build([e])
			made[theme] = made.get(theme, []) + [list.size()]
			print("%-12s %.1f x %.1f %2d pieces, %d vertices, %d containers, %d things: %s" % [theme, size.x, size.y, list.size(), out.get("vertices", 0), out.get("containers", []).size(),
				out.props.things.size() if out.has("props") else 0, ", ".join(list.map(func(p): return p.d.id))])
			if not args.has("path") or DisplayServer.get_name() == "headless":
				continue
			var node := Node3D.new()
			node.position = Vector3(0, 900, 0)
			add_child(node)
			var mi := MeshInstance3D.new()
			mi.mesh = it.g.result().mesh
			mi.material_override = assets.interior_material
			node.add_child(mi)
			node.add_child(FurnitureStreamer._node(out))
			if room:
				cam.position = Vector3(r.position.x + 0.3, 901.8, r.position.y + 1.0)
				cam.look_at(Vector3(r.end.x - 1.5, 901.0, r.get_center().y + 1.0))
			else:
				cam.position = Vector3(r.get_center().x + 0.2, 901.75, r.position.y - 0.9)
				cam.look_at(Vector3(r.get_center().x, 900.95, r.get_center().y))
			RenderingServer.render_loop_enabled = true
			for _f in 3:
				await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			get_viewport().get_texture().get_image().save_jpg("%s_%s_%d.jpg" % [String(args.path).replace(".png", ""), theme, n], 0.92)
			node.queue_free()


## Up to --count=6 units of a place, one of each theme first: stands before the door, pries the padlock off, rolls it up and walks in. With --shot also
## a picture of each, from outside, once it is open. --theme=... only those.
func _enter(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	var shots: bool = args.has("path") and DisplayServer.get_name() != "headless"
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	if shots:
		cam.current = true
		main.hud.visible = false
	for _f in 10:
		await get_tree().process_frame
	var good := 0
	var tried := 0
	for n: int in _numbers(args):
		var s: Dictionary = SelfStorage._sites[n]
		player.set_flying(true)
		player.global_position = world.to_scene(Vector2(s.x, s.y), 400.0)
		var todo := []
		for k: Vector2i in _tiles_of(n):
			world.load_now(Vector2(k) * 1000.0 + Vector2.ONE * 500.0, 0)
			var plans: Array = world._loaded[k].doors
			for bi in plans.size():
				var leaves := InteriorBuilder.leaves(plans[bi]) if not plans[bi].is_empty() else []
				for d in leaves.size():
					if leaves[d].has("unit") and not leaves[d].has("bolted"):
						todo.append([k, bi, d, leaves[d]])
		todo.sort_custom(func(a, b): return hash([a[1], a[2]]) < hash([b[1], b[2]]))
		var seen := {}
		for q: Array in todo:
			if seen.size() >= int(args.get("count", "6")):
				break
			var k: Vector2i = q[0]
			var d: Dictionary = q[3]
			if seen.has(d.theme) or args.has("theme") and not d.theme in String(args.theme).split(","):
				continue
			var key := Openings.key_of(k, q[1])
			var c := Vector2(k.x * 1000.0 + d.c.x, (k.y + 1) * 1000.0 - d.c.y)
			var out := Vector2(-d["in"].x, d["in"].y)
			player.set_flying(true)
			player.velocity = Vector3.ZERO
			player.global_position = world.to_scene(c + out * 1.3, float(d.floor) + 0.2)
			var since := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 20000 and (world._interiors.get(key, {}).get("node") == null or world._interiors[key].get("homes", []).is_empty()):
				await get_tree().process_frame
			var it: Dictionary = world._interiors.get(key, {})
			if it.get("homes", []).is_empty():
				print("  no inside: ", key)
				tried += 1
				seen[key] = true
				continue
			var home := -1
			for h in it.homes.size():
				if int(it.homes[h].get("unit", -1)) == int(d.unit):
					home = h
			var theme: String = it.homes[home].theme
			seen[theme] = true
			tried += 1
			var trouble := []
			var was: bool = world.openings.is_open(key, q[2])
			if not was and it.mart.get(home) is Dictionary:
				trouble.append("filled behind a shut door")
			if d.has("padlock"):
				if world.openings.try_door(key, q[2], false):
					trouble.append("opens with its padlock on")
				for _p in SelfStorage.STEPS:
					world.openings.pry(key, q[2])
			if not was and not world.openings.try_door(key, q[2], false):
				trouble.append("does not open")
			since = Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 20000 and not it.mart.get(home) is Dictionary:
				await get_tree().process_frame
			if not it.mart.get(home) is Dictionary:
				trouble.append("stays empty")
			var waited := Time.get_ticks_msec() - since
			if shots:
				for _f in 40:
					await get_tree().process_frame
					OS.delay_msec(20)
				cam.global_position = world.to_scene(c + out * 3.4 + out.orthogonal() * 0.5, float(d.floor) + 1.75)
				cam.look_at(world.to_scene(c - out * 2.0, float(d.floor) + 0.9))
				RenderingServer.render_loop_enabled = true
				for _f in 3:
					await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false
				get_viewport().get_texture().get_image().save_jpg("%s_%d_%s.jpg" % [String(args.path).replace(".png", ""), n, theme], 0.92)
			player.global_position = world.to_scene(c + out * 1.1, float(d.floor) + 0.15)
			player.set_look(atan2(-d["in"].x, -d["in"].y), 0.0)
			player.set_flying(false)
			player.velocity = Vector3.ZERO
			for _f in 15:
				await get_tree().physics_frame
			player.auto_move = Vector2(0, -1)
			for _f in 60:
				await get_tree().physics_frame
			player.auto_move = Vector2.ZERO
			var far := (world.to_world(player.global_position) - c).dot(-out)
			var up: float = player.global_position.y - world.to_scene(c, float(d.floor)).y
			if far < (0.25 if theme != "vehicle" else -0.3):
				trouble.append("stuck %.2f m from the door" % far)
			if absf(up) > 0.35:
				trouble.append("%.2f m above the floor" % up)
			var car := "%s_u%d_%d" % ["%d_%d" % [k.x, k.y], q[1], int(d.unit)]
			if theme == "vehicle" and it.homes[home].has("car"):
				var r: Dictionary = main.cars.records.get(car, {}) if "cars" in main else {}
				if r.is_empty() or r.basis == null:
					trouble.append("no car")
				elif absf(float(r.y) - float(d.floor)) > 0.1:
					trouble.append("car %.2f m above the floor" % (float(r.y) - float(d.floor)))
			good += int(trouble.is_empty())
			print("  %d %s unit %d, %s%s: %.1f m in, filled after %d ms, %d containers, step %.2f%s" % [n, key, d.no, theme, " (padlock)" if d.has("padlock") else "", far, waited,
				it.mart[home].containers.size() if it.mart.get(home) is Dictionary else 0, float(d.floor) - float(d.ground), "" if trouble.is_empty() else "   TROUBLE: " + ", ".join(trouble)])
	print("STORAGE WALK %d of %d units are fine" % [good, tried])
