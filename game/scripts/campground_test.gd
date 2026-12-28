class_name CampgroundTest
extends Node
## Automated check of the campgrounds. Needs the map there: the pack of that region in user://map4/packs.
##   godot --headless -- --radius=0 --far=0 --campground=scan [--tiles=40] [--camp=NAME] [--part=0/4]
##       builds the tiles with campgrounds (all whose map is there, or those of one), looks whether sites lie at a road, whether
##       something stands on a road, in a building or in the water, whether huts stand on level ground, and what it takes
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --campground=walk --camp=NAME
##       opens the doors of every kind of tent, camper and hut there with the button, walks in, looks whether what is in it
##       can be searched, and comes out again
##   ... --campground=views --camp=NAME --shot=out.png [--only=site,air] [--count=3]
##   godot --fixed-fps 60 -- --campground=cost --camp=NAME        what it costs to draw, from the middle of it

var main: Node3D
var player: Player
var world: WorldStreamer
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	RenderingServer.render_loop_enabled = args.campground == "cost"
	main.hud.visible = not args.has("path")
	player.set_flying(true)
	await _wait(0.2)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	Campgrounds.load_list()
	var wanted: String = args.get("camp", "")
	if args.campground == "scan":
		_scan(int(args.get("tiles", 1000)), wanted, String(args.get("part", "0/1")))
	else:
		var c := _find(wanted)
		if c < 0:
			_wrong("no campground called " + wanted)
		else:
			await _go(c)
			match args.campground:
				"walk": await _walk_in(c)
				"views": await _views(c, args)
				"cost": await _cost(c)
	print("AUTOTEST campground: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST campground FAILED: ", what)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)


static func _find(wanted: String) -> int:
	for c in Campgrounds.camps.size():
		if String(Campgrounds.camps[c].n).to_lower().begins_with(wanted.to_lower()):
			return c
	return -1


static func _middle(camp: Dictionary) -> Vector2:
	var sum := Vector2.ZERO
	for s: Array in camp.sites:
		sum += Vector2(s[0], s[1])
	sum /= (camp.sites as Array).size()
	var best := Vector2(camp.sites[0][0], camp.sites[0][1])
	for s: Array in camp.sites:
		if Vector2(s[0], s[1]).distance_to(sum) < best.distance_to(sum):
			best = Vector2(s[0], s[1])
	return best


func _go(c: int) -> void:
	var at := _middle(Campgrounds.camps[c])
	world.set_origin_near(at)
	world.load_now(at, 1)
	player.global_position = world.to_scene(at, world.height_at(at) + 1.0)
	await _wait(0.4)
	var left := 4000
	while world.pending_count() > 0 and left > 0:
		left -= 1
		await get_tree().process_frame
		OS.delay_msec(3)


# ------------------------------------------------------------------ all of them

func _scan(most: int, wanted: String, part: String) -> void:
	var tiles := {}
	for c in Campgrounds.camps.size():
		if wanted != "" and not String(Campgrounds.camps[c].n).to_lower().begins_with(wanted.to_lower()):
			continue
		for s: Array in Campgrounds.camps[c].sites:
			var k := world.tile_of(Vector2(s[0], s[1]))
			tiles[k] = tiles.get(k, 0) + 1
	var tally := {}
	var sums := {"tiles": 0, "sites": 0, "no road": 0, "on a road": 0, "things": 0, "doors": 0, "ms": 0.0, "more": 0.0}
	var n := 0
	for k: Vector2i in tiles:
		n += 1
		if n % part.get_slice("/", 1).to_int() != part.get_slice("/", 0).to_int():
			continue
		if sums.tiles >= most or world.catalog.status(k) != MapCatalog.TILE:
			continue
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		sums.tiles += 1
		var from := Time.get_ticks_usec()
		var plan_from := from
		AllMart.level(t)
		Hospital.level(t)
		Mall.level(t)
		plan_from = Time.get_ticks_usec()
		var before: int = t.vec.get("buildings", []).size()
		Campgrounds.plan(t, true)
		var plan_ms := (Time.get_ticks_usec() - plan_from) / 1000.0
		var res := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		from = Time.get_ticks_usec()
		var normals := PackedVector3Array()
		normals.resize((int(t.n) + 1) * (int(t.n) + 1))
		normals.fill(Vector3.UP)
		var made := Campgrounds.build(t, GroundDrape.new(t, normals), {})
		var build_ms := (Time.get_ticks_usec() - from) / 1000.0
		if made.is_empty():
			continue
		var node := Node3D.new()
		from = Time.get_ticks_usec()
		Campgrounds.show(node, made, null, null)
		var show_ms := (Time.get_ticks_usec() - from) / 1000.0
		node.free()
		var items: Array = t.camps.items
		var lines := _lines(t)
		var none := 0
		for e: Array in Campgrounds._sites.get(k, []):
			var s: Array = Campgrounds.camps[e[0]].sites[e[1]]
			if _road(lines, McFatface._local(t, s[0], s[1])) > 7.0:
				none += 1
		var bad := {}
		var here := {}
		for it: Campgrounds.Item in items:
			here[it.name] = here.get(it.name, 0) + 1
			tally[it.name] = tally.get(it.name, 0) + 1
			var p := Vector2(it.at.origin.x, it.at.origin.z)
			if _road(lines, p, true) < 0.0 and not it.name in ["post", "sign", "board", "pavilion"]:
				bad[it.name] = bad.get(it.name, 0) + 1
			if it.room != "campsite" and it.name in Campgrounds.HUTS.values():
				var off := 0.0
				for q: Vector2 in Campgrounds._corners(p, Vector2(it.at.basis.z.x, it.at.basis.z.z), CampModels.of(it.name).box):
					off = maxf(off, absf(MapTileBuilder.height_at(t, q.x, q.y) - it.at.origin.y))
				if off > 0.25:
					print("    %s at %s: the ground is %.2f m off" % [it.name, p, off])
		var hits := _overlaps(items)
		sums["in each other"] = sums.get("in each other", 0) + hits.size()
		if not hits.is_empty():
			print("    in each other: ", hits.slice(0, 12))
		sums.sites += tiles[k]
		sums["no road"] += none
		for b: String in bad:
			sums["on a road"] += bad[b]
		sums.things += items.size()
		sums.doors += made.doors.size()
		sums.ms += ms
		sums.more += plan_ms + build_ms
		print("  %d_%d %s: %d sites (%d without a road), %d things, %d draw parts, %d rooms, %d doors, %d map buildings gone, on roads %s; plan %.0f ms, build %.0f ms, show %.1f ms, the tile %.0f ms" % [k.x, k.y,
			Campgrounds.camps[Campgrounds._sites[k][0][0]].n if Campgrounds._sites.has(k) else "", tiles[k], none, items.size(), made.parts.size(), made.rooms.size(), made.doors.size(), before - t.vec.get("buildings", []).size(), bad, plan_ms, build_ms, show_ms, ms])
	print("AUTOTEST campground scan: %s\n  %s" % [sums, tally])
	if sums.tiles == 0:
		_wrong("no map for any of them")


## Things of different sites, or huts and sites, that stand in each other.
static func _overlaps(items: Array) -> Array:
	var out := []
	var cells := {}
	for q in items.size():
		var it: Campgrounds.Item = items[q]
		if it.name in ["meal", "groceries"]:
			continue
		var p := Vector2(it.at.origin.x, it.at.origin.z)
		var foot := Campgrounds._corners(p, Vector2(it.at.basis.z.x, it.at.basis.z.z).normalized(), CampModels.of(it.name).box.grow(-0.12))
		var own := it.id.get_base_dir()
		var c := Vector2i((p / 16.0).floor())
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for o: Array in cells.get(c + Vector2i(dx, dy), []):
					if (o[1] != own or own == "") and not Geometry2D.intersect_polygons(foot, o[0]).is_empty():
						out.append([o[2], it.name, p.round()])
		if not cells.has(c):
			cells[c] = []
		cells[c].append([foot, own, it.name])
	return out


## Roads as [a, b, half width, paths too].
static func _lines(t: Dictionary) -> Array:
	var out := []
	for r: Dictionary in t.vec.get("roads", []):
		if String(r.c).begins_with("water") or r.c == "rail":
			continue
		var p: Array = r.p
		for q in range(0, p.size() - 5, 3):
			out.append([Vector2(p[q], p[q + 1]), Vector2(p[q + 3], p[q + 4]), float(r.w) * 0.5 - 0.1, r.c])
	return out


## Meters from the edge of the nearest road.
static func _road(lines: Array, p: Vector2, wheels := false) -> float:
	var best := INF
	for l: Array in lines:
		if wheels and l[3] in ["footway", "path", "sidewalk", "cycleway", "bridleway", "steps", "crosswalk", "track"]:
			continue
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])) - float(l[2]))
	return best


# ------------------------------------------------------------------ in and out

func _items(names: Array) -> Array:
	var out := []
	for k: Vector2i in world._loaded:
		for it: Campgrounds.Item in world._loaded[k].data.get("camps", {}).get("items", []):
			if names.is_empty() or it.name in names:
				out.append([it, world._loaded[k].node, k])
	var here := player.global_position
	out.sort_custom(func(a, b): return (a[1] as Node3D).to_global(a[0].at.origin).distance_squared_to(here) < (b[1] as Node3D).to_global(b[0].at.origin).distance_squared_to(here))
	return out


func _stand(feet: Vector3, at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = feet
	player.velocity = Vector3.ZERO
	_look(at)
	await _wait(0.25)


func _look(at: Vector3) -> void:
	var d := at - (player.global_position + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.0))


func _walk(goal: Vector3, time := 4.0) -> bool:
	while time > 0.0:
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < 0.15:
			break
		player.set_look(atan2(-d.x, -d.z), 0.0)
		player.auto_move = Vector2(0, -0.6)
		await get_tree().physics_frame
		time -= 1.0 / 60.0
	player.auto_move = Vector2.ZERO
	await _wait(0.2)
	return time > 0.0


func _walk_in(_c: int) -> void:
	var seen := {}
	var searched := 0
	var lost := {}
	var home := player.global_position
	for e: Array in _items([]):
		var it: Campgrounds.Item = e[0]
		var m := CampModels.of(it.name)
		if seen.has(it.name) or (e[1] as Node3D).to_global(it.at.origin).distance_to(home) > 900.0:
			continue
		seen[it.name] = true
		var node: Node3D = e[1]
		var there := node.global_transform * it.at
		if m.doors.is_empty():
			# From outside.
			for c: Dictionary in m.containers:
				if not await _can_search(it, there, c, []):
					_wrong("%s: %s can't be searched" % [it.name, c.name])
				else:
					searched += 1
			continue
		var spots := []
		for q in m.doors.size():
			var d: Dictionary = m.doors[q]
			var door := there * (d.at as Transform3D)
			var mid := door * Vector3(d.size.x * 0.5, 0.0, 0.0)
			var out := (door.basis.z * (1.0 if (there.affine_inverse() * mid - m.box.get_center()).dot((d.at as Transform3D).basis.z) > 0.0 else -1.0)).normalized()
			var ground := mid + out * 2.3
			ground.y += 0.6
			await _stand(ground, mid + Vector3.UP * 1.2)
			await _wait(0.3)
			var close := mid + out * 1.3
			if not await _walk(close, 3.0):
				_wrong("%s door %d: can't walk up to it, %.1f m away, %s" % [it.name, q, player.global_position.distance_to(close), _ahead(close)])
			_look(mid + Vector3.UP * minf(1.2, d.size.y * 0.6))
			await _wait(0.25)
			var prompt: String = main.gates.prompt(true)
			if not prompt.contains(d.word) or not prompt.contains("Open"):
				_wrong("%s door %d: the prompt is '%s'" % [it.name, q, prompt])
				continue
			# Shut, it has to stop somebody.
			await _walk(mid - out * 1.0, 1.0)
			if (player.global_position - mid).dot(out) < 0.0:
				_wrong("%s door %d: walked through it while shut" % [it.name, q])
			await _stand(player.global_position, mid + Vector3.UP * minf(1.2, d.size.y * 0.6))
			await _press(JOY_BUTTON_X)
			await _wait(0.7)
			var inside := mid - out * 0.75
			if not await _walk(inside, 3.0):
				_wrong("%s door %d: can't get in, %.2f m left, %s" % [it.name, q, Vector2(player.global_position.x - inside.x, player.global_position.z - inside.z).length(), _ahead(inside)])
				continue
			var feet := player.global_position
			spots.append_array(_floor(feet, there, m.box))
			for c: Dictionary in m.containers:
				if c.has("done"):
					continue
				if await _can_search(it, there, c, spots):
					c["done"] = true
			await _stand(feet, mid)
			if not await _walk(close, 3.0):
				_wrong("%s door %d: can't get out again" % [it.name, q])
			_look(mid + Vector3.UP * 1.0)
			await _wait(0.2)
			if main.gates.target.is_empty() or not main.searcher.target.is_empty():
				# Something to search is seen through the doorway: look at the leaf instead.
				_look(there * Campgrounds.door_place({"at": d.at, "roll": d.roll, "swing": d.swing, "high": d.size.y}, 1.0) * Vector3(d.size.x * 0.6, 1.3 if not d.roll else d.size.y - 0.1, 0.0))
				await _wait(0.2)
			await _press(JOY_BUTTON_X)
			await _wait(0.6)
			if main.gates.opened.size() > 0:
				_wrong("%s door %d: doesn't shut: '%s', and to search: %s" % [it.name, q, main.gates.prompt(true), main.searcher.target.get("name", "-")])
				main.gates.opened.clear()
		for c: Dictionary in m.containers:
			if not c.has("done") and not await _can_search(it, there, c, []):
				_wrong("%s: %s can't be searched" % [it.name, c.name])
				if not lost.has(it.name):
					lost[it.name] = true
					_map(there, m.box, spots)
			else:
				searched += 1
			c.erase("done")
		print("  %s: %d doors, room for %d steps inside" % [it.name, m.doors.size(), spots.size()])
	print("AUTOTEST campground walk: %d kinds of things, %d places to search" % [seen.size(), searched])


## What stands in the way, and how steep the ground is.
func _ahead(to: Vector3) -> String:
	var out := []
	for y: float in [0.3, 0.9, 1.5]:
		var a := player.global_position + Vector3.UP * y
		var d := to - player.global_position
		var q := PhysicsRayQueryParameters3D.create(a, a + Vector3(d.x, 0, d.z).normalized() * 0.8, 17, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		out.append("-" if hit.is_empty() else "%s %.2f" % [hit.collider.name, (hit.position as Vector3).distance_to(a)])
	return ", ".join(out)


## A model from above, its front at the bottom: o where one gets to, . where there would be room.
func _map(there: Transform3D, box: AABB, spots: Array) -> void:
	var back := there.affine_inverse()
	var seen := {}
	var floor_ := 0.0
	for p: Vector3 in spots:
		var q := back * p
		seen[Vector2i(roundi(q.x / 0.2), roundi(q.z / 0.2))] = true
		floor_ = maxf(floor_, q.y)
	for z in range(floori(box.position.z / 0.2), ceili(box.end.z / 0.2)):
		var line := ""
		for x in range(floori(box.position.x / 0.2), ceili(box.end.x / 0.2)):
			line += "o" if seen.has(Vector2i(x, z)) else "." if player.fits(there * Vector3(x * 0.2, floor_ + 0.02, z * 0.2)) else "#"
		print("    ", line)


## Where one can stand in a model, starting from there.
func _floor(from: Vector3, there: Transform3D, box: AABB) -> Array:
	const STEP := 0.2
	var back := there.affine_inverse()
	var out := []
	var seen := {Vector2i.ZERO: true}
	var list := [[Vector2i.ZERO, from.y]]
	while not list.is_empty() and out.size() < 1500:
		var e: Array = list.pop_back()
		var p := Vector3(from.x + e[0].x * STEP, e[1] + 0.04, from.z + e[0].y * STEP)
		var local := back * p
		if not box.grow(-0.3).has_point(Vector3(local.x, box.get_center().y, local.z)) or not player.fits(p):
			continue
		out.append(p)
		for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(e[0] + o):
				seen[e[0] + o] = true
				# (Floors lean with the ground.)
				var next := back * (p + Vector3(o.x, 0, o.y) * STEP)
				list.append([e[0] + o, (there * Vector3(next.x, local.y, next.z)).y - 0.04])
	return out


func _can_search(it: Campgrounds.Item, there: Transform3D, c: Dictionary, spots: Array) -> bool:
	var goal := there * ((c.at as Transform3D) * (c.box as AABB).get_center())
	var key := "/%s/%d" % [it.id, int(c.id)]
	var around := spots.duplicate()
	if spots.is_empty():
		# On the ground all around it.
		for q in 24:
			for r: float in [0.9, 1.3, 1.7, 2.1]:
				var p := goal + Vector3(cos(TAU * q / 24.0), 0, sin(TAU * q / 24.0)) * r
				var h := world.height_at(world.to_world(p))
				p.y = h + 0.1
				if player.fits(p):
					around.append(p)
	for p: Vector3 in around:
		if p.distance_to(goal) > 2.6:
			continue
		for eye: Vector3 in [p + Player.EYE, p + Player.EYE * 0.6]:
			var f: Dictionary = main.searcher.find(eye, (goal - eye).normalized())
			if String(f.get("key", "")).ends_with(key):
				return true
	return false


# ------------------------------------------------------------------ pictures

func _save(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _q in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	print("Saved screenshot ", path)


func _view(from: Vector3, at: Vector3, path: String) -> void:
	player.set_flying(true)
	player.global_position = from - Player.EYE
	_look(at)
	await _wait(0.4)
	await _save(path)


func _views(c: int, args: Dictionary) -> void:
	var path := String(args.path).replace(".png", "").replace(".jpg", "")
	var only: Array = String(args.get("only", "site,air,sign")).split(",")
	var count := int(args.get("count", 3))
	var camp: Dictionary = Campgrounds.camps[c]
	if "site" in only:
		# The sites with the most to see, from the road.
		var mid := _middle(camp)
		var sites := (camp.sites as Array).duplicate()
		sites.sort_custom(func(a, b): return Vector2(a[0], a[1]).distance_squared_to(mid) < Vector2(b[0], b[1]).distance_squared_to(mid))
		for q in mini(count, sites.size()):
			var s: Array = sites[int(args.get("from", 0)) + q]
			var start := Vector2(s[0], s[1])
			var into := Vector2.from_angle(deg_to_rad(s[2]))
			var side := Vector2(into.y, -into.x)
			var eye := start - into * 4.5 - side * 3.5
			var goal := start + into * float(s[4]) * 0.5
			await _view(world.to_scene(eye, world.height_at(eye) + 2.0), world.to_scene(goal, world.height_at(goal) + 0.6), "%s_site%d.png" % [path, int(s[5])])
	if "air" in only:
		var mid := _middle(camp)
		var eye := mid + Vector2(0, -70)
		await _view(world.to_scene(eye, world.height_at(mid) + 45.0), world.to_scene(mid, world.height_at(mid)), path + "_air.png")
	for e: Array in _items(only):
		var it: Campgrounds.Item = e[0]
		only.erase(it.name)
		if not it.name in String(args.get("only", "sign")).split(",") or only.has(it.name + "!"):
			continue
		only.append(it.name + "!")
		var there := (e[1] as Node3D).global_transform * it.at
		var box := CampModels.of(it.name).box
		var far := box.size.length() * 0.75 + 1.2
		await _view(there * (Vector3(box.get_center().x + far * 0.45, 1.75, box.end.z + far * 0.8)), there * box.get_center(), "%s_%s.png" % [path, it.name])
		if args.has("inside") and not CampModels.of(it.name).doors.is_empty():
			# From just inside the door to the farther end.
			var d: Dictionary = CampModels.of(it.name).doors[0]
			var door: Vector3 = (d.at as Transform3D) * Vector3(d.size.x * 0.5, 0.0, 0.0)
			var mid := box.get_center()
			var end := box.position.x if door.x > mid.x else box.end.x
			var eye := door + Vector3(signf(door.x - end) * 0.3, 1.62, -0.45)
			await _view(there * eye, there * Vector3(end, eye.y - 0.75, lerpf(door.z, box.position.z, 0.6)), "%s_%s_inside.png" % [path, it.name])


## With and without the campground, by turns.
func _cost(_c: int) -> void:
	player.global_position += Vector3.UP * 0.8
	var all := get_tree().get_nodes_in_group("campgrounds")
	for turn in 4:
		player.set_look(turn * PI * 0.5, -0.05)
		var ms := [[], []]
		var seen := [[], []]
		for round_ in 4:
			for n: Node3D in all:
				n.visible = round_ % 2 == 0
			for _q in 2:
				await get_tree().process_frame
			var from := Time.get_ticks_usec()
			for _q in 3:
				await get_tree().process_frame
			ms[round_ % 2].append((Time.get_ticks_usec() - from) / 3000.0)
			seen[round_ % 2] = [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
		print("COST looking %d: with %.0f ms, %d triangles, %d draw calls; without %.0f ms, %d, %d" % [turn * 90, ms[0].min(), seen[0][0], seen[0][1], ms[1].min(), seen[1][0], seen[1][1]])
	# Which models it is, all around.
	var eye := get_viewport().get_camera_3d().global_position
	var sums := {}
	for n: Node3D in all:
		for mmi: Node in n.get_children():
			if mmi is MultiMeshInstance3D:
				var mid: Vector3 = mmi.global_transform * mmi.get_aabb().get_center()
				if mid.distance_to(eye) < mmi.visibility_range_end and mid.distance_to(eye) >= mmi.visibility_range_begin:
					var what: String = mmi.get_meta("model")
					var had: Array = sums.get(what, [0, 0, 0])
					var mesh: Mesh = mmi.multimesh.mesh
					sums[what] = [had[0] + mesh.get_faces().size() / 3 * mmi.multimesh.instance_count, had[1] + mmi.multimesh.instance_count, had[2] + 1]
	var names := sums.keys()
	names.sort_custom(func(p: String, q: String) -> bool: return sums[p][0] > sums[q][0])
	for w: String in names.slice(0, 14):
		print("COST %s: %d triangles, %d of them in %d parts" % [w, sums[w][0], sums[w][1], sums[w][2]])
