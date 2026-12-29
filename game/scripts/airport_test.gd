class_name AirportTest
extends Node
## Automated check of the airports. Needs the map there: the packs of those regions in user://map4/packs.
##   godot -- --radius=0 --far=0 --airport=models [--only=narrow,crj] [--look=out,side,air,cabin,cockpit,tail] [--paint=2] --shot=x.png
##       pictures of the planes and of what stands on an airfield, without the map
##   godot --headless -- --radius=0 --far=0 --airport=fields [--only=DTW,GRR] [--every=7] [--part=0/3]
##       builds the tiles of the airfields: does a plane stand in a building, on a slope or on another one; what does it take?
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --airport=aboard [--only=...]
##       walks into every kind of airliner, over the stairs where it has some, to its last row and into the cockpit
##   ... --airport=air --only=TVC [--eyes="EYE>GOAL;EYE>GOAL", each east,north,height] --shot=x.png      an airfield from above, or from anywhere

var main: Node3D
var player: Player
var world: WorldStreamer
var _failed := 0
var _camera: Camera3D                    ## for the pictures without the map


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	RenderingServer.render_loop_enabled = false          # (drawn only for the pictures)
	main.hud.visible = false
	player.set_flying(true)
	await _wait(0.2)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	Airfields.load_list()
	match String(args.airport):
		"models": await _models(args)
		"fields": _fields(args)
		"aboard": await _aboard(args)
		"air":
			for a: Array in _some(args):
				await _from_above(a, args)
	print("AUTOTEST airport: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST airport FAILED: ", what)


## The airports asked for: by code or the start of a name, and of those every so many.
func _some(args: Dictionary) -> Array:
	var out := []
	var only := String(args.get("only", "")).split(",", false)
	for a: Array in Airfields.all:
		if only.is_empty() or a[0] in only or Array(only).any(func(o: String) -> bool: return o.length() > 4 and String(a[1]).to_lower().begins_with(o.to_lower())):
			out.append(a)
	var part: String = args.get("part", "0/1")
	var every := int(args.get("every", 1))
	var few := []
	for q in out.size():
		if q % every == 0 and (q / every) % part.get_slice("/", 1).to_int() == part.get_slice("/", 0).to_int():
			few.append(out[q])
	if few.is_empty():
		_wrong("no such airport")
	return few


func _look(at: Vector3) -> void:
	var d := at - (player.global_position + Player.EYE)
	player.set_look(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.45, 1.3))


func _view(eye: Vector3, goal: Vector3, path: String) -> void:
	player.set_flying(true)
	if _camera != null:
		_camera.look_at_from_position(eye, goal)
		_camera.make_current()
	else:
		player.global_position = eye - Player.EYE
		_look(goal)
	await _wait(0.5 if _camera == null else 0.05)
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)


# ------------------------------------------------------------------ the models by themselves

func _alone(name_: String) -> Array:
	for old in get_children():
		old.queue_free()
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.far = 3000.0
	add_child(_camera)
	var node := Node3D.new()
	add_child(node)
	node.global_position = Vector3(0.0, 1500.0, 0.0)
	var it := Campgrounds.Item.new()
	it.name = name_
	it.id = name_
	it.at = Transform3D.IDENTITY
	var made := Campgrounds.build({}, null, {}, {"items": [it], "pads": [], "numbers": [], "names": []})
	Campgrounds.show(node, made, world.assets.road_material, world.assets.sign_material, "Airplanes", 3000.0)
	return [node, CampModels.of(name_)]


func _models(args: Dictionary) -> void:
	var only := String(args.get("only", "")).split(",", false)
	var path := String(args.path).replace(".png", "")
	for kind: String in PlaneKit.TYPES + AirfieldKit.THINGS:
		if not only.is_empty() and not kind in only:
			continue
		for paint: String in String(args.get("paint", "0")).split(","):
			var way: int = int(args.get("way", 1)) if kind in PlaneKit.AIRLINERS else 0
			var name_ := "air_%s_%s_%d" % [kind, paint, way]
			var e := _alone(name_)
			await get_tree().process_frame
			var m: CampKit.Model = e[1]
			var there: Transform3D = (e[0] as Node3D).global_transform
			print("%s: %d triangles near, %d far, %d inside, box %s, %d places to search" % [name_, m.main.surface_get_array_index_len(0) / 3, m.far.idx.size() / 3, m.room.surface_get_array_index_len(0) / 3 if m.room != null else 0, m.box.size, m.containers.size()])
			var mid := m.box.get_center()
			var big := maxf(m.box.size.x, m.box.size.z)
			var o: Dictionary = {}
			for look: String in String(args.get("look", "out")).split(","):
				var eye := Vector3.ZERO
				var goal := mid
				match look:
					"out": eye = mid + Vector3(-big * 0.42, big * 0.12, big * 0.62)
					"side": eye = mid + Vector3(big * 0.75, big * 0.05, 0)
					"air": eye = mid + Vector3(-big * 0.5, big * 0.75, -big * 0.6)
					"tail": eye = mid + Vector3(big * 0.42, big * 0.12, -big * 0.55)
					"far": eye = mid + Vector3(-big * 0.62 - 90.0, big * 0.13, big * 0.80 + 90.0)
					"cabin", "cockpit", "door", "rear":
						o = _cabin_of(m)
						if o.is_empty():
							continue
						var f: float = o.floor
						var z: float = o.door.z
						match look:
							"cabin":
								eye = Vector3(0.0, f + 1.62, z - 0.6)
								goal = Vector3(0.0, f + 1.25, z - 9.0)
							"rear":
								eye = Vector3(0.0, f + 1.62, o.back + 1.6)
								goal = Vector3(0.0, f + 1.25, z)
							"cockpit":
								eye = Vector3(0.0, f + 1.62, z + 0.7)
								goal = Vector3(0.0, f + 1.05, z + 4.0)
							"door":
								eye = Vector3(float(o.door.x) + 4.0, f + 2.2, z + 3.0)
								goal = Vector3(0.0, f + 1.0, z)
				await _view(there * eye, there * goal, "%s_%s_%s_%s.png" % [path, kind, paint, look])


## Where the door of an airliner is, its floor, and how far back one can go. (Its left is x > 0, its nose z > 0.)
static func _cabin_of(m: CampKit.Model) -> Dictionary:
	var galley := {}
	var washroom := {}
	for c: Dictionary in m.containers:
		if c.name == "galley cart":
			galley = c
		elif c.name == "washroom cabinet":
			washroom = c
	if galley.is_empty():
		return {}
	var g: AABB = (galley.at as Transform3D) * (galley.box as AABB)
	var w: AABB = (washroom.at as Transform3D) * (washroom.box as AABB)
	return {"floor": g.position.y, "door": Vector3(-g.position.x, g.position.y, g.get_center().z), "back": w.end.z}


# ------------------------------------------------------------------ on the map

func _go(at: Vector2, rings := 1) -> void:
	world.set_origin_near(at)
	world.load_now(at, rings)
	player.global_position = world.to_scene(at, world.height_at(at) + 1.0)
	await _wait(0.3)
	var left := 4000
	while world.pending_count() > 0 and left > 0:
		left -= 1
		await get_tree().process_frame
		OS.delay_msec(3)


func _from_above(a: Array, args: Dictionary) -> void:
	var path := "%s_%s" % [String(args.path).replace(".png", ""), a[0]]
	if args.has("eyes"):
		# Meters east and north of where one arrives, or of the middle of the longest runway.
		var from := Vector2(a[4], a[5])
		# More than one place: EYE>GOAL;EYE>GOAL, each east,north[,meters over the ground].
		var n := 0
		for pair in String(args.eyes).split(";"):
			var e := pair.get_slice(">", 0).split_floats(",")
			var g := pair.get_slice(">", 1).split_floats(",") if ">" in pair else PackedFloat64Array([0, 0])
			var eye := from + Vector2(e[0], e[1])
			var goal := from + Vector2(g[0], g[1])
			await _go(eye, int(args.get("rings", 1)))
			await _view(world.to_scene(eye, world.height_at(eye) + (e[2] if e.size() > 2 else 1.7)), world.to_scene(goal, world.height_at(goal) + (g[2] if g.size() > 2 else 1.5)), "%s_%d.png" % [path, n])
			n += 1
		return
	var mid := Vector2(a[4], a[5])
	await _go(mid, int(args.get("rings", 1)))
	var d := float(args.get("far_", 420.0))
	await _view(world.to_scene(mid + Vector2(-d * 0.4, -d), world.height_at(mid) + d * 0.55), world.to_scene(mid, world.height_at(mid)), path + ".png")


## Every tile of every airfield, as the game puts it together: nothing missing, planes on the ground, clear of each other and of buildings.
func _fields(args: Dictionary) -> void:
	var tiles := {}
	for a: Array in _some(args):
		var c := Vector2i((Vector2(a[4], a[5]) / Hospital.TILE).floor())
		for y in range(-4, 5):
			for x in range(-4, 5):
				var k := c + Vector2i(x, y)
				if not Airfields.of(k).is_empty() and Vector2(k * 1000 + Vector2i(500, 500)).distance_to(Vector2(a[4], a[5])) < 4200.0:
					tiles[k] = a[0]
	var seen := {}
	var planes := 0
	var slow := 0
	for k: Vector2i in tiles:
		var t: Dictionary = WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue                       # (its map pack isn't on this computer)
		var where := "%s, tile %d_%d" % [tiles[k], k.x, k.y]
		seen[tiles[k]] = true
		var before := Time.get_ticks_msec()
		var made := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		slow = maxi(slow, Time.get_ticks_msec() - before)
		var data := Airfields.of(k)
		if data.has("p") and not (made.has("airfield") or made.has("airfields")):
			_wrong("%s: no pavement made" % where)
		var stand := []
		for it: Campgrounds.Item in t.airfield_plan.items:
			var o := it.at.origin
			if not it.at.is_finite():
				_wrong("%s: %s stands nowhere" % [where, it.name])
				continue
			if it.room != "airplane":
				continue
			planes += 1
			var kind := it.name.get_slice("_", 1)
			var ground := MapTileBuilder.height_at(t, o.x, o.z)
			if absf(o.y - ground) > (1.6 if it.within else 1.2 if not kind in PlaneKit.SMALL_ONES else 0.4):
				_wrong("%s: %s at %d,%d is %.1f m over the ground" % [where, it.name, o.x, o.z, o.y - ground])
			if not it.within:
				for b: Dictionary in t.vec.get("buildings", []):
					if not b.has("sky") and Geometry2D.is_point_in_polygon(Vector2(o.x, o.z), InteriorBuilder._ring(b)):
						_wrong("%s: %s at %d,%d is in a building" % [where, it.name, o.x, o.z])
			var m := CampModels.of(it.name)
			var way := Vector2(it.at.basis.z.x, it.at.basis.z.z).normalized()
			var line := [Vector2(o.x, o.z) + way * m.box.end.z, Vector2(o.x, o.z) + way * m.box.position.z]
			for s: Array in stand:
				var near := Geometry2D.get_closest_points_between_segments(line[0], line[1], s[0], s[1])
				if near[0].distance_to(near[1]) < 0.4:
					_wrong("%s: %s at %d,%d stands in %s, %.1f m" % [where, it.name, o.x, o.z, s[2], near[0].distance_to(near[1])])
			stand.append(line + [it.name])
	print("FIELDS airports=%d tiles=%d planes=%d slowest tile %d ms" % [seen.size(), tiles.size(), planes, slow])


## Walks through the cabins of the airliners, and up into the cab of each control tower.
func _aboard(args: Dictionary) -> void:
	var only := String(args.get("only", "")).split(",", false)
	for kind: String in PlaneKit.AIRLINERS:
		if not only.is_empty() and not kind in only:
			continue
		var e := _alone("air_%s_0_1" % kind)
		var o := _cabin_of(e[1])
		if o.is_empty():
			_wrong("%s has no cabin" % kind)
			continue
		var f: float = o.floor
		var z: float = o.door.z
		var aisle := 1.24 if kind == "wide" else 0.0
		await _walk(kind, e[0], [Vector3(float(o.door.x) - 0.3, f, z), Vector3(aisle, f, z), Vector3(aisle, f, float(o.back) + 0.8), Vector3(aisle, f, z), Vector3(0, f, z), Vector3(0, f, z + (0.9 if kind == "crj" else 1.4))], 0.09)
	var done := {}
	Airports._load_towers()
	for list: Array in Airports._towers.values():
		for t: Array in list:
			if not only.is_empty() and not String(t[7]) in only or done.has([t[3], t[4]]):
				continue
			done[[t[3], t[4]]] = true
			var high := roundi(float(t[3]) * 10.0) * 0.1
			var wide := roundi(float(t[4]) * 10.0) * 0.1
			var e := _alone("air_tower_%d_%d" % [roundi(high * 10.0), roundi(wide * 10.0)])
			await _walk("tower of %s, %.1f m" % [t[7], high], e[0], AirportKit.route(high, wide))


func _walk(what: String, node: Node3D, spots: Array, close := 0.25) -> void:
	player.set_flying(true)
	player.global_position = node.global_transform * (spots[0] as Vector3) + Vector3(0, 0.1, 0)
	for _f in 8:
		await get_tree().physics_frame
	player.set_flying(false)
	for q in range(1, spots.size()):
		var goal: Vector3 = node.global_transform * (spots[q] as Vector3)
		var last := Vector3.INF
		var frames := 0
		player.auto_move = Vector2(0, -1)
		while Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length() > close and frames < 2400:
			if frames % 60 == 59:
				if last.distance_to(player.global_position) < 0.12:
					break
				last = player.global_position
			var d := goal - player.global_position
			player.set_look(atan2(-d.x, -d.z), 0.0)
			frames += 1
			await get_tree().physics_frame
		player.auto_move = Vector2.ZERO
		var off := goal - player.global_position
		if Vector2(off.x, off.z).length() > 0.45 or absf(off.y) > 0.5:
			_wrong("%s: stuck on the way to point %d of %d (%s), %s off" % [what, q, spots.size() - 1, spots[q], off.snappedf(0.01)])
			for n in player.get_slide_collision_count():
				var c := player.get_slide_collision(n)
				print("     touches at %s, normal %s" % [(node.global_transform.affine_inverse() * c.get_position()).snappedf(0.01), c.get_normal().snappedf(0.01)])
			return
	print("  %s: ok" % what)
