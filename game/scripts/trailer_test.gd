class_name TrailerTest
extends Node
## Tests of the trailer parks (TrailerParks), all with `--radius=0 --far=0`:
##   `--headless -- --trailers=scan [--every=40] [--part=0/4] [--only=NAME] [--inside=3]` builds parks and the insides of every so many of their homes and
##       checks them
##   `--trailers=outside --only=NAME[,NAME] [--look=sign,mail,road,air,home] [--count=4] [--model=canned] --shot=x.png` takes pictures
##   `--trailers=inside --only=NAME [--model=canned] [--count=2] --shot=x.png` looks into homes, one picture per room
##   `--headless --fixed-fps 60 -- --trailers=walk --only=NAME [--count=6]` walks from room to room in some homes
##   `--headless -- --trailers=list [--only=NAME]` lists parks with their place

const DIR := "res://data/trailer_parks/"

var main: Node
var world: WorldStreamer


func run(game: Node, args: Dictionary) -> void:
	main = game
	world = main.streamer
	match String(args.trailers):
		"outside": await _outside(args)
		"inside": await _inside(args)
		"walk": await _walk(args)
		"list":
			for p: Dictionary in _parks(args):
				print("%s%s, %d homes, %s, worn %.2f, old %.2f, sign %s, tile %s" % [p.n, "" if p.own else " (ours)", p.h.size() / 7, _lonlat(p), p.worn, p.old, p.s, _tile(p)])
		_: _scan(args)
	get_tree().quit()


## All parks, or those with a name.
func _parks(args: Dictionary) -> Array:
	var out := []
	for f in DirAccess.get_files_at(DIR):
		var c := f.trim_suffix(".json").split("_")
		TrailerParks._load(Vector2i(int(c[0]), int(c[1])))
	var seen := {}
	var keys := TrailerParks._on.keys()
	keys.sort()
	for k: Vector2i in keys:
		for e: Array in TrailerParks._on[k]:
			var id := Vector2i(e[0].x, e[0].y)
			if not seen.has(id):
				seen[id] = true
				out.append(e[0])
	if args.has("only"):
		var names: Array = Array(String(args.only).to_lower().split(","))
		var some := []
		for n: String in names:
			some.append_array(out.filter(func(p): return String(p.n).to_lower().contains(n)).slice(0, 1 if args.trailers != "list" else 99))
		return some
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var every := int(args.get("every", "1"))
	return range(out.size()).filter(func(n): return n % every == 0 and n / every % int(part[1]) == int(part[0])).map(func(n): return out[n])


static func _tile(p: Dictionary) -> Vector2i:
	return Vector2i(floori(p.x / 1000.0), floori(p.y / 1000.0))


func _lonlat(p: Dictionary) -> String:
	return "%d,%d" % [p.x, p.y]


static func _tiles_of(p: Dictionary) -> Array:
	var out := {}
	for n in p.h.size() / 7:
		out[Vector2i(((Vector2(p.x, p.y) + Vector2(p.h[n * 7], p.h[n * 7 + 1]) * 0.1) / 1000.0).floor())] = true
	return out.keys()


# ------------------------------------------------------------------ all of them

func _scan(args: Dictionary) -> void:
	var shared: Dictionary = WorldAssets.new().shared
	var step := int(args.get("inside", "9"))
	var bad := 0
	var models := {}
	var sums := {"homes": 0, "added": 0, "drives": 0, "inside": 0, "signs": 0, "mail": 0, "back": 0, "alone": 0}
	var troubles := {}
	var list := _parks(args)
	var done := {}
	for p: Dictionary in list:
		var trouble := []
		var ms := 0
		var slow := 0
		for k: Vector2i in _tiles_of(p):
			if done.has(k):
				continue
			done[k] = true
			var t: Dictionary = WorldStreamer._source(world.catalog, k)
			if t.is_empty():
				trouble.append("no map of %s" % k)
				continue
			var before := Time.get_ticks_msec()
			var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
			ms += Time.get_ticks_msec() - before
			sums.signs += TrailerParks.signs_on(k).size()
			var lanes := {}
			for rd: Dictionary in t.vec.get("roads", []):
				if rd.has("drive"):
					sums.drives += 1
			for bi in t.vec.buildings.size():
				var b: Dictionary = t.vec.buildings[bi]
				if not b.has("mh"):
					continue
				var mh: Dictionary = b.mh
				sums.homes += 1
				sums.added += int(mh.added)
				sums.alone += int(mh.park.is_empty())
				models[mh.model] = int(models.get(mh.model, 0)) + 1
				var plan: Dictionary = tile.doors[bi]
				var say := func(kind: String, more := "") -> void:
					trouble.append("%s %s (%s, %d ft, kind %d) %s" % [kind, bi, mh.model, mh.ft, mh.plan.kind, more])
					troubles[kind] = int(troubles.get(kind, 0)) + 1
				if plan.is_empty():
					say.call("no way in")
					continue
				sums.back += int(not plan.extra.is_empty())
				if plan.floor - plan.ground > 2.2:
					say.call("high door", "%.1f m" % (plan.floor - plan.ground))
				if sums.homes % step != 0:
					continue
				sums.inside += 1
				before = Time.get_ticks_msec()
				InteriorBuilder.debug = args.has("debug")
				var r := InteriorBuilder.build(b, t, plan)
				slow = maxi(slow, Time.get_ticks_msec() - before)
				if r.is_empty():
					say.call("nothing inside")
					continue
				var rooms: Array = r.homes.map(func(e): return e.room.role if e.has("room") else e.get("use", "?"))
				for role: String in ["living", "kitchen", "bathroom", "bedroom"]:
					if not role in rooms:
						say.call("no " + role, str(rooms))
				var want: int = mh.plan.rooms.filter(func(q): return q[4] == "bedroom").size()
				if rooms.count("bedroom") < want:
					say.call("lost a bedroom", "%d of %d" % [rooms.count("bedroom"), want])
				if r.has("closed") and int(r.closed) > 0:
					say.call("shut rooms", str(r.closed))
		bad += int(not trouble.is_empty())
		if not trouble.is_empty() or list.size() < 30:
			print("  %s: %d homes, tiles %d ms, inside at most %d ms%s" % [p.n, p.h.size() / 7, ms, slow, "" if trouble.is_empty() else "   TROUBLE " + "; ".join(trouble.slice(0, 4))])
	print("TRAILERS parks=%d bad=%d %s\n  models %s\n  troubles %s" % [list.size(), bad, sums, models, troubles])


# ------------------------------------------------------------------ pictures

var cam: Camera3D

var _at_tile := Vector2i(-1, -1)


func _camera() -> void:
	RenderingServer.render_loop_enabled = false
	cam = Camera3D.new()
	cam.fov = 66
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	main.hud.visible = false
	main.player.set_flying(true)


func _snap(file: String, wait := 5) -> void:
	for _f in wait:
		await get_tree().process_frame
		OS.delay_msec(10)
	RenderingServer.render_loop_enabled = true
	for _f in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(file, 0.92)
	print("Saved %s: %d draws, %d triangles" % [file, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


func _load_park(_p: Dictionary, near: Vector2) -> void:
	if world._loaded.has(world.tile_of(near)) and world.tile_of(near) == _at_tile:
		return
	_at_tile = world.tile_of(near)
	main.player.global_position = world.to_scene(near, 300.0)
	world.load_now(near, 0)
	for _f in 5:
		await get_tree().process_frame


## [tile, building, mh, middle in the world] of the homes of a model (or all).
func _homes_on(k: Vector2i, args: Dictionary) -> Array:
	var out := []
	var data: Dictionary = world._loaded[k].data
	for bi in data.vec.buildings.size():
		var b: Dictionary = data.vec.buildings[bi]
		if b.has("mh") and (not args.has("model") or b.mh.model in String(args.model).split(",")):
			var c: Vector2 = b.mh.o + b.mh.ax * b.mh.long * 0.5 + b.mh.ay * b.mh.wide * 0.5
			out.append([k, bi, b.mh, _out(k, c)])
	return out


static func _out(k: Vector2i, c: Vector2) -> Vector2:
	return Vector2(k.x * 1000.0 + c.x, (k.y + 1) * 1000.0 - c.y)


func _outside(args: Dictionary) -> void:
	_camera()
	var looks := String(args.get("look", "sign,mail,road,air,home")).split(",")
	for p: Dictionary in _parks(args):
		var o := Vector2(p.x, p.y)
		var name := String(args.path).trim_suffix(".png") + "_" + String(p.n).to_lower().replace(" ", "_").replace("/", "").left(18)
		var spots := []                             # [what, at, how high, from, how high]
		if p.s is Array:
			spots.append(["sign", o + Vector2(p.s[0], p.s[1]), 1.5, Vector2.from_angle(deg_to_rad(p.s[2] + 24.0)) * 6.5, 1.7])
		if p.m is Array:
			spots.append(["mail", o + Vector2(p.m[0], p.m[1]), 1.1, Vector2.from_angle(deg_to_rad(p.m[2] + 28.0)) * 5.0, 1.8])
		var mid := Vector2.ZERO
		for n in p.h.size() / 7:
			mid += Vector2(p.h[n * 7], p.h[n * 7 + 1]) * 0.1
		mid /= p.h.size() / 7
		spots.append(["air", o + mid, 0.0, Vector2(50, -85) * float(args.get("far_", "1")), 60.0 * float(args.get("far_", "1"))])
		var near: Vector2 = o + mid
		if "road" in looks or "home" in looks:
			await _load_park(p, o + mid)
			var k := world.tile_of(o + mid)
			var list := _homes_on(k, args).filter(func(h): return h[2].park.get("seed", 0) == p.seed)
			list.sort_custom(func(a, b): return a[3].distance_to(near) < b[3].distance_to(near))
			var wait := {}
			var n := 0
			for h: Array in list.slice(int(args.get("skip", "0"))):
				if n >= int(args.get("count", "4")):
					break
				if not args.has("model") and wait.get(h[2].model, 0) > n / 3:
					continue
				wait[h[2].model] = wait.get(h[2].model, 0) + 1
				var mh: Dictionary = h[2]
				var w := func(d: Vector2) -> Vector2: return Vector2(d.x, -d.y)
				spots.append(["home%d_%s" % [n, mh.model], h[3], 1.6, w.call(-mh.ax * (mh.long * 0.5 + 6.0) - mh.ay * (mh.wide * 0.5 + 7.5)), 1.9 + float(args.get("up", "0"))])
				if n == 0:
					# Down the road it stands at.
					var best := []
					var data: Dictionary = world._loaded[k].data
					var c: Vector2 = mh.o - mh.ax * 5.0
					for rd: Dictionary in data.vec.roads:
						if rd.has("drive") or not rd.c in ["service", "residential", "unclassified", "living_street"]:
							continue
						for q in range(0, rd.p.size() - 3, 3):
							var a := Vector2(rd.p[q], rd.p[q + 1])
							var b := Vector2(rd.p[q + 3], rd.p[q + 4])
							var near_ := Geometry2D.get_closest_point_to_segment(c, a, b)
							if best.is_empty() or near_.distance_to(c) < best[0]:
								best = [near_.distance_to(c), near_, (b - a).normalized()]
					if not best.is_empty():
						spots.append(["road", _out(k, best[1] + best[2] * 24.0), 1.4, w.call(-best[2] * 30.0), 2.4])
						spots.append(["road2", _out(k, best[1] - best[2] * 24.0), 1.4, w.call(best[2] * 30.0), 2.4])
				n += 1
		for s: Array in spots:
			if not String(s[0]).left(4) in looks and not s[0] in looks:
				continue
			var from: Vector2 = s[1] + s[3]
			await _load_park(p, from)
			if world.tile_of(s[1]) != world.tile_of(from):
				world.load_now(s[1], 0)
			var y := world.height_at(s[1])
			var y1 := world.height_at(from)
			y1 = y if is_nan(y1) or s[0] == "air" else y1
			main.player.global_position = world.to_scene(from, y1 + 0.5)
			cam.global_position = world.to_scene(from, y1 + s[4])
			cam.look_at(world.to_scene(s[1], y + s[2]))
			await _snap("%s_%s.jpg" % [name, s[0]], 60)


func _inside(args: Dictionary) -> void:
	_camera()
	cam.fov = 74
	for p: Dictionary in _parks(args):
		var o := Vector2(p.x + p.h[0] * 0.1, p.y + p.h[1] * 0.1)
		await _load_park(p, o)
		var k := world.tile_of(o)
		var list := _homes_on(k, args)
		for h: Array in list.slice(int(args.get("skip", "0")), int(args.get("skip", "0")) + int(args.get("count", "1"))):
			var plan: Dictionary = world._loaded[k].doors[h[1]]
			var at: Vector2 = plan.c + plan["in"] * 1.2
			main.player.global_position = world.to_scene(_out(k, at), plan.floor + 0.2)
			var key := Openings.key_of(k, h[1])
			var since := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 15000 and world._interiors.get(key, {}).get("homes", []).is_empty():
				await get_tree().process_frame
			for _f in 90:
				await get_tree().process_frame
				OS.delay_msec(12)
			var n := 0
			for e: Dictionary in world._interiors.get(key, {}).get("homes", []):
				var box: Rect2 = e.room.box
				var from := box.position + box.size * Vector2(0.07, 0.12)
				var to := box.end - box.size * Vector2(0.15, 0.3)
				if String(e.room.role) == "hall":
					from = Vector2(box.position.x + 0.2, box.get_center().y) if box.size.x > box.size.y else Vector2(box.get_center().x, box.position.y + 0.2)
					to = Vector2(box.end.x, from.y) if box.size.x > box.size.y else Vector2(from.x, box.end.y)
				cam.global_position = world.to_scene(_out(k, e.room.frame.to_uv(from)), plan.floor + 1.75)
				cam.look_at(world.to_scene(_out(k, e.room.frame.to_uv(to)), plan.floor + 0.95))
				await _snap("%s_%s_%d_%d_%s.jpg" % [String(args.path).trim_suffix(".png"), h[2].model, h[1], n, e.room.role])
				n += 1


## In at the front door and through every room.
func _walk(args: Dictionary) -> void:
	var player: Player = main.player
	var bad := 0
	var done := 0
	for p: Dictionary in _parks(args):
		var o := Vector2(p.x + p.h[0] * 0.1, p.y + p.h[1] * 0.1)
		await _load_park(p, o)
		var k := world.tile_of(o)
		var list := _homes_on(k, args)
		var count := mini(int(args.get("count", "6")), list.size())
		for n in count:
			var h: Array = list[n * list.size() / count]
			var plan: Dictionary = world._loaded[k].doors[h[1]]
			var key := Openings.key_of(k, h[1])
			var out := []
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				# From beside the steps to their foot and up to the door, from one side or from the other.
				var inward: Vector2 = d["in"]
				var foot: Vector2 = d.c - inward * 0.6
				var turned := false
				if d.has("stoop"):
					foot = d.stoop.foot
					turned = d.stoop.turned
				var clear := TrailerParks.next_home(world._loaded[k].data, h[1], foot)
				var along: Vector2 = inward.orthogonal() if not turned else (inward.orthogonal() * signf((foot - d.c).dot(inward.orthogonal())))
				world.openings.set_locked(key, InteriorBuilder.all_doors(plan).find(d), false)
				var said := ""
				for side: float in [1.0, -1.0]:
					var from := foot + along * side * 1.8 if not turned else foot + along * 1.2 * (2.0 + side)
					player.set_flying(false)
					player.global_position = world.to_scene(_out(k, from), MapTileBuilder.height_at(world._loaded[k].data, from.x, from.y) + 0.5)
					player.velocity = Vector3.ZERO
					for _f in 40:
						await get_tree().physics_frame
					var ok := true
					for goal: Vector2 in [foot, d.c - inward * 0.55]:
						var there := false
						for _f in 260:
							var here := world.to_world(player.global_position)
							var way := goal - Vector2(here.x - k.x * 1000.0, (k.y + 1) * 1000.0 - here.y)
							if way.length() < 0.3:
								there = true
								break
							player.set_look(atan2(-way.x, -way.y), 0.0)
							player.auto_move = Vector2(0, -1)
							await get_tree().physics_frame
						ok = ok and there
					player.auto_move = Vector2.ZERO
					var up: float = player.global_position.y - world.to_scene(Vector2.ZERO, plan.floor).y
					if ok and absf(up) < 0.35:
						said = ""
						break
					var here := world.to_world(player.global_position)
					var off: Vector2 = Vector2(here.x - k.x * 1000.0, (k.y + 1) * 1000.0 - here.y) - d.c
					var hit := []
					for c in player.get_slide_collision_count():
						var e := player.get_slide_collision(c)
						if absf(e.get_normal().y) < 0.6 and e.get_collider() != null:
							hit.append("%s %s" % [e.get_collider().name, e.get_collider().get_parent().name])
					said += " door %d: %s, %.2f m off its floor, %.1f m before it, %.1f m beside, at %s, %.1f m free at the foot, floor %.2f m up, porch %s, turned %s;" % [int(d.q),
						"there" if ok else "stuck", up, -off.dot(inward), off.dot(inward.orthogonal()), hit, clear, plan.floor - plan.ground, TrailerParks.has_porch(h[2]), turned]
				if said != "":
					out.append(said)
			done += 1
			bad += int(not out.is_empty())
			print("  %s %d %s: %s" % [p.n, h[1], h[2].model, "ok" if out.is_empty() else "FAILED " + "; ".join(out)])
	print("AUTOTEST trailers: %s" % ("all %d ok" % done if bad == 0 else "%d of %d FAILED" % [bad, done]))
