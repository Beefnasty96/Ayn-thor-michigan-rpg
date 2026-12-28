class_name WildlifeTest
extends Node
## Automated check of the animals.
##   godot --headless -- --radius=0 --far=0 --wildlife=scan --at=LON,LAT [--tiles=1]
##       who lives on the tiles around there, by kind, and what it takes to find out
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --wildlife=1 --at=LON,LAT [--kinds=doe,rabbit]
##       lets each kind be, walks up to it, shoots it, takes its meat
##   godot --headless -- --radius=1 --far=0 --wildlife=cost --at=LON,LAT
##       milliseconds per frame with as many as there may be
##   godot -- --radius=0 --far=0 --wildlife=views --shot=x.png --at=LON,LAT --kinds=doe,buck [--move=graze] [--away=5] [--yaw=0] [--look=left] [--at_m=X,Y] [--alt=1.7] [--scatter=1]
##       [--on=wire or bark: they sit on the nearest one] [--over=40: geese pass over, so many meters before one]
##       a picture of some of them in a row

const EACH := ["doe", "buck", "fawn", "rabbit", "gray_squirrel", "red_squirrel", "hen_red", "rooster", "turkey", "pheasant", "grouse", "robin", "dove", "crow", "goose", "mallard", "woodpecker", "hawk", "monarch"]

var main: Node3D
var player: Player
var world: WorldStreamer
var wild: Wildlife
var _failed := 0
var _report := {}


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	wild = main.wildlife
	wild.settle = false
	main.hud.visible = false
	RenderingServer.render_loop_enabled = false
	player.set_physics_process(false)
	player.set_process(false)
	main.set_physics_process(false)
	await _wait(0.2)
	while world.pending_count() > 0:
		await get_tree().process_frame
		OS.delay_msec(3)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	match args.wildlife:
		"scan": _scan(int(args.get("tiles", 1)))
		"cost": await _cost()
		"views": await _view(args)
		_: await _live_and_die(args.get("kinds", ",".join(EACH)).split(","))
	print("AUTOTEST wildlife: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wrong(what: String) -> void:
	_failed += 1
	print("AUTOTEST wildlife FAILED: ", what)


func _scan(count: int) -> void:
	var c := world.tile_of(world.to_world(player.global_position))
	var tally := {}
	var groups := {}
	var worst := 0
	var took := 0
	var patches := 0
	var full := 0
	for q in count:
		var k := FarmTest.ring(c, q)
		if not world._loaded.has(k):
			world.load_now((Vector2(k) + Vector2(0.5, 0.5)) * 1000.0, 0)
		for y in range(floori(k.y * 1000.0 / Habitat.PATCH), floori((k.y + 1) * 1000.0 / Habitat.PATCH)):
			for x in range(floori(k.x * 1000.0 / Habitat.PATCH), floori((k.x + 1) * 1000.0 / Habitat.PATCH)):
				var t := Time.get_ticks_usec()
				var l := Habitat.look(world, Vector2i(x, y))
				if l.is_empty():
					continue
				var who := Habitat.people(l, Vector2i(x, y))
				t = Time.get_ticks_usec() - t
				worst = maxi(worst, t)
				took += t
				patches += 1
				if not who.is_empty():
					full += 1
				for g: Dictionary in who:
					groups[g.kinds[0]] = groups.get(g.kinds[0], 0) + 1
					for kind: String in g.kinds:
						tally[kind] = tally.get(kind, 0) + 1
		var coops := 0
		for f: Dictionary in world._loaded[k].data.get("farms", []):
			for coop: Dictionary in f.get("coops", []):
				coops += coop.n
		print("%s: %d chickens at farms, aloft %s" % [k, coops, Habitat.aloft(k, false)])
	var names := tally.keys()
	names.sort_custom(func(a, b): return tally[a] > tally[b])
	print("%d patches, somebody in %d, %.2f ms each, worst %.2f ms" % [patches, full, took / 1000.0 / maxi(patches, 1), worst / 1000.0])
	print("per square km: ", ", ".join(names.map(func(n): return "%s %.1f (%d groups)" % [n, tally[n] / float(count), groups.get(n, 0)])))


func _put(at: Vector3) -> void:
	var y := world.height_at(world.to_world(at))
	var sea := world.water_at(world.to_world(at))
	if not sea.is_empty():
		y = maxf(y, float(sea[0]) - 1.0)
	player.global_position = Vector3(at.x, y if not is_nan(y) else at.y, at.z)


## A place for a kind: where Habitat has the right cover, clear of houses.
func _place_for(kind: String) -> Vector2:
	var want := ["open", "yard", "woods"]
	match Animal.NATURE[kind].manner:
		"squirrel": want = ["woods", "yard"]
		"hen": want = ["yard", "open"]
	if kind in ["mallard", "mallard_hen", "loon"]:
		want = ["water"]
	if kind == "woodpecker":
		want = ["woods"]
	var c := world.tile_of(world.to_world(player.global_position))
	var mid := (Vector2(c) + Vector2(0.5, 0.5)) * 1000.0
	for what: String in want:
		var best := Vector2.INF
		for y in range(-6, 7):
			for x in range(-6, 7):
				var l := Habitat.look(world, Vector2i((mid / Habitat.PATCH).floor()) + Vector2i(x, y))
				if not l.is_empty() and l[what].size() >= (12 if what != "water" else 24):
					var w: Vector2 = l[what][l[what].size() / 2]
					if best == Vector2.INF or w.distance_to(mid) < best.distance_to(mid):
						best = w
		if best != Vector2.INF:
			return best
	return Vector2.INF


func _bring(kind: String, n: int, at: Vector2, seed_ := 5) -> Array:
	wild.clear()
	var kinds := []
	for _q in n:
		kinds.append(kind)
	wild.bring({"kinds": kinds, "at": at, "near": false, "seed": seed_}, [Vector2i(999, seed_), 0])
	return wild.animals.duplicate()


func _live_and_die(kinds: PackedStringArray) -> void:
	player.flying = false
	for kind in kinds:
		var at := _place_for(kind)
		if at == Vector2.INF:
			print("  %s: no place for it here" % kind)
			continue
		var manner: String = Animal.NATURE[kind].manner
		var shy: float = Animal.NATURE[kind].get("shy", 5.0)
		var scene := world.to_scene(at, world.height_at(at))
		var some := 3 if manner in ["deer", "hen", "flock"] else 2
		_put(scene + Vector3(shy * 2.6 + 12.0, 0, 0))
		await _wait(0.4)
		var all := _bring(kind, some, at, hash(kind) % 1000)
		if manner == "soar":
			for n: Animal in all:
				n.state = Animal.SOAR
				n.goal = n.p + Vector3.UP * 45.0
				n.play("glide", 0.0)
		if all.size() < some:
			_wrong("%s: only %d of %d found a place" % [kind, all.size(), some])
			if all.is_empty():
				continue
		# Left alone.
		var busy := {}
		var t := 0.0
		while t < 12.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			for n: Animal in all:
				busy[n.state] = true
				if n.gone:
					_wrong("%s: left without a reason" % kind)
					n.gone = false
				if not n.p.is_finite():
					_wrong("%s: is nowhere" % kind)
					return
				var y := world.height_at(world.to_world(n.p))
				if n.p.y < y - 0.25:
					_wrong("%s: %.2f m in the ground" % [kind, y - n.p.y])
					break
				if n.state in [Animal.FEED, Animal.GO, Animal.LOOK] and manner != "flutter" and not n.swims and n.p.y > y + 0.4:
					_wrong("%s: %.2f m over the ground, state %d" % [kind, n.p.y - y, n.state])
					break
				if wild._in_house(n.p) and n.state not in [Animal.FLY, Animal.SOAR]:
					_wrong("%s: walked into a house" % kind)
					break
		var home: Vector3 = all[0].herd.home if not all.is_empty() else scene
		var far := 0.0
		for n: Animal in all:
			if manner not in ["song", "soar"]:
				far = maxf(far, Vector2(n.p.x - home.x, n.p.z - home.z).length())
		if far > 45.0:
			_wrong("%s: strayed %.0f m from home" % [kind, far])
		var line := "  %s: calm %s, %.0f m around" % [kind, busy.keys(), far]
		if manner in ["flutter", "soar"]:
			print(line)
			if manner == "soar":
				await _shoot(kind, all[0])
			continue
		# Somebody walks up to it.
		var ran := -1.0
		var alert := -1.0
		t = 0.0
		var lead: Animal = all[0]
		while t < 40.0 and ran < 0.0:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			lead = all[0]
			for n: Animal in all:
				if n.p.distance_to(player.global_position) < lead.p.distance_to(player.global_position):
					lead = n
			var way := lead.p - player.global_position
			way.y = 0.0
			_put(player.global_position + way.normalized() * Player.WALK_SPEED * dt)
			for n: Animal in all:
				if n.state == Animal.ALERT and alert < 0.0:
					alert = way.length()
				if n.state in [Animal.FLEE, Animal.FLY] and way.length() < shy * 1.8 or n.state in [Animal.CLIMB, Animal.SIT] and manner == "squirrel" and way.length() < 4.0:
					ran = way.length()
			if way.length() < 0.5:
				if lead.state == Animal.SIT and lead.p.y > player.global_position.y + shy * 0.5:
					ran = 0.0                       # it feels safe up there
				break
		if ran < 0.0:
			_wrong("%s: let somebody walk up to it, state %d" % [kind, lead.state])
		var stay := player.global_position
		t = 0.0
		while t < 9.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		var near := INF
		var on := {}
		for n: Animal in ([lead] if manner == "game" else all):       # a second pheasant may sit tight
			if not n.gone:
				near = minf(near, n.p.distance_to(stay))
			on[n.state] = true
		print("%s; noticed at %.0f m, off at %.1f m, after 9 s %.0f m away or more, states %s" % [line, alert, ran, near, on.keys()])
		if near < {"deer": 45.0, "rabbit": 8.0, "squirrel": 1.5, "hen": 1.0, "game": 14.0, "song": 2.5, "flock": 8.0}[manner]:
			_wrong("%s: only got %.1f m away" % [kind, near])
		if manner == "squirrel" and not (on.has(Animal.SIT) or on.has(Animal.CLIMB)) and not wild._tree_near(lead.p, 20.0).is_empty():
			_wrong("%s: is not up a tree" % kind)
		# And shoots.
		var put := maxf(shy * 1.4, 14.0)
		_put(scene + Vector3(put, 0, 0))
		await _wait(0.3)
		all = _bring(kind, 2, at, hash(kind) % 1000 + 1000)
		await _wait(0.5)
		if all.is_empty():
			_wrong("%s: none to shoot" % kind)
			continue
		await _shoot(kind, all[0])
	if kinds.size() > 5:
		await _others()


func _shoot(kind: String, n: Animal) -> void:
	_report = {}
	var note := func(r: Dictionary): _report = r
	main.bullets.body_hit.connect(note)
	var tries := 0
	while _report.is_empty() and tries < 8:
		tries += 1
		# From near by, so that nothing stands between, at its middle and a little ahead.
		var part: Array = n.a.hits.filter(func(h): return h[8] in ["vitals", "body"])[0]
		var at: Vector3 = n.place() * WildlifeModels.bone(n.a, int(n.row), part[0]) * ((Vector3(part[1], part[2], part[3]) + Vector3(part[4], part[5], part[6])) * 0.5)
		var from := at + (player.global_position + Vector3.UP * 1.5 - at).normalized() * minf(12.0, at.distance_to(player.global_position))
		if tries > 2 or n.tree.has("r"):
			from = at + (n.place().basis.y.normalized() * 2.0 + (player.global_position - at).normalized()) * 1.2
		main.bullets.fire(from, (at - from).normalized() * 253.0, player)
		await _wait(0.25)
	main.bullets.body_hit.disconnect(note)
	if _report.is_empty():
		_wrong("%s: can't be hit" % kind)
		return
	var t := 0.0
	var was := n.p
	while n.state != Animal.DEAD and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if n.state != Animal.DEAD:
		_wrong("%s: hit in the %s and still up after a minute, state %d, health %.2f" % [kind, _report.zone, n.state, n.health])
		return
	await _wait(1.0)
	var y := world.height_at(world.to_world(n.p))
	print("    shot in the %s (%d tries), down after %.1f s and %.0f m, lies %.2f m over the ground, blood %d" % [_report.zone, tries, t, was.distance_to(n.p), n.p.y - y, wild._blood.visible_instance_count])
	# Take it.
	var lb: float = n.nature.get("lb", 0.0)
	var side := n.p + Vector3(1.1, 0, 0.6)
	_put(side)
	await get_tree().process_frame
	var to := n.p + Vector3.UP * 0.1 - player.eyes()
	player.set_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	await _wait(0.4)
	if lb > 0.0:
		if wild.target != n:
			_wrong("%s: can't be picked up (%s)" % [kind, wild.prompt(true)])
			return
		var had := wild.bag_text()
		var said := wild.prompt(true)
		var press := InputEventAction.new()
		press.action = "interact"
		press.pressed = true
		Input.parse_input_event(press)
		await _wait(4.2)
		if n in wild.animals:
			_wrong("%s: still lies there" % kind)
		print("    \"%s\": %s -> %s" % [said, had, wild.bag_text()])
	elif wild.target != null:
		_wrong("%s: offers meat it doesn't have" % kind)


## The axe, a killed one that stays away, the shift of the origin.
func _others() -> void:
	var at := _place_for("hen_red")
	var scene := world.to_scene(at, world.height_at(at))
	_put(scene + Vector3(30, 0, 0))
	await _wait(0.3)
	var all := _bring("hen_white", 3, at + Vector2(0, 12), 21)
	var n: Animal = all[0]
	_put(n.p + Vector3(1.1, 0, 0))
	var eye := player.eyes()
	var way := (n.middle() - eye).normalized()
	if not main.axe._hit_body(eye, way, way.cross(Vector3.UP).normalized(), 2.4, 120.0, true):
		_wrong("the axe misses a hen")
	await _wait(2.0)
	if n.state != Animal.DEAD:
		_wrong("a hen survives the axe")
	var id: Array = n.herd.id
	_put(scene + Vector3(30, 0, 0))
	await _wait(0.2)
	wild.clear()
	wild.bring({"kinds": ["hen_white", "hen_white", "hen_white"], "at": at + Vector2(0, 12), "near": false, "seed": 21}, id)
	if wild.animals.size() != 2:
		_wrong("a killed hen came back: %d of 3" % wild.animals.size())
	var before: Array = wild.animals.map(func(a): return world.to_world(a.p))
	var far_enough := world.recenter_distance
	world.recenter_distance = 10.0
	player.global_position += Vector3(700, 0, 700)
	world._maybe_recenter()
	world.recenter_distance = far_enough
	if Vector2(world.to_scene(at, 0.0).x - scene.x, world.to_scene(at, 0.0).z - scene.z).length() < 900.0:
		_wrong("the origin didn't move")
	for q in wild.animals.size():
		if world.to_world(wild.animals[q].p).distance_to(before[q]) > 0.5:
			_wrong("the animals moved with the origin")
	print("  axe, killed ones stay dead, origin: looked at")


func _cost() -> void:
	player.flying = false
	var here := world.to_world(player.global_position)
	var w := here
	_put(player.global_position)
	wild.settle_now()
	print("%d animals live around there" % wild.animals.size())
	var tally := {}
	for n in wild.animals:
		tally[n.key] = tally.get(n.key, 0) + 1
	print(tally)
	for full in [false, true]:
		if full:
			var kinds := ["doe", "crow", "goose", "starling", "hen_red", "gray_squirrel", "robin", "rabbit"]
			var q := 0
			while wild.animals.size() < Wildlife.MOST and q < 80:
				q += 1
				wild.bring({"kinds": [kinds[q % 8], kinds[q % 8], kinds[q % 8]], "at": w + Vector2.from_angle(q * 2.4) * (12.0 + q * 1.2), "near": false, "seed": q}, ["cost", q])
		for run_ in [false, true]:
			if run_:
				wild.hear(player.global_position, 5.0)
			var sum := [0.0, 0.0, 0.0]
			var worst := 0.0
			for _f in 240:
				await get_tree().process_frame
				for q in 3:
					sum[q] += wild.cost[q]
				worst = maxf(worst, wild.cost[0] + wild.cost[1] + wild.cost[2])
			print("%d animals%s: places %.3f ms, life %.3f ms, drawing %.3f ms, worst frame %.2f ms" % [wild.animals.size(), " after a shot" if run_ else "", sum[0] / 240, sum[1] / 240, sum[2] / 240, worst])


func _view(args: Dictionary) -> void:
	player.flying = true
	if args.has("at_m"):
		var m: PackedStringArray = args.at_m.split(",")
		player.global_position = world.to_scene(Vector2(float(m[0]), float(m[1])), 0.0)
	_put(player.global_position)
	var yaw := -deg_to_rad(float(args.get("yaw", 0)))
	player.set_look(yaw, deg_to_rad(float(args.get("pitch", -6))))
	player.global_position.y += float(args.get("alt", 1.7)) - 1.7
	main.cover.grow_now()
	world.trees.grow_now()
	for _round in 2:
		world.update_interiors_now()
		await get_tree().process_frame
		while world.interiors_pending() > 0:
			await get_tree().process_frame
	var kinds: PackedStringArray = args.kinds.split(",")
	var moves: PackedStringArray = args.get("move", "idle").split(",")
	var away := float(args.get("away", 5))
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var side := ahead.cross(Vector3.UP)
	var gap := float(args.get("gap", away * 0.28))
	for q in kinds.size():
		var n := Animal.new(kinds[q], q + 3)
		n.herd = {"id": ["view"], "patch": ["view"], "all": [n], "home": Vector3.ZERO, "roam": 1.0, "near": false}
		n.p = player.global_position + ahead * (away + (q % 2) * gap * 0.4) + side * (q - (kinds.size() - 1) * 0.5) * gap
		if args.has("scatter"):
			var f := fposmod(q * 0.618, 1.0)
			n.p = player.global_position + (ahead * lerpf(away, away * 2.6, f) + side * lerpf(-1.0, 1.0, fposmod(q * 0.755 + 0.2, 1.0)) * lerpf(away, away * 2.6, f) * 0.75)
		n.p.y = world.height_at(world.to_world(n.p)) + float(args.get("up", 0.0))
		n.yaw = yaw + PI + deg_to_rad({"left": 80.0, "right": -80.0, "front": 0.0, "back": 180.0}.get(args.get("look", "left"), 80.0) + (q * 37 % 50) - 25)
		n.play(moves[q % moves.size()], 0.0)
		n.frame = float(n.clip.n) * (1.0 if not n.clip.loop else fposmod(float(args.get("phase", 0.3)) + q * 0.27, 1.0))
		n.rate = 0.0
		n.animate(0.0)
		n.state = Animal.LOOK
		n.left = 1e9
		n.think = 1e9
		n.silent = 1e9
		wild.animals.append(n)
	if args.has("over"):
		wild.fly_over()
		for n in wild.animals:
			if n.leaves:
				n.p += n.v.normalized() * (330.0 - float(args.over))
				player.set_look(atan2(player.global_position.x - n.p.x, player.global_position.z - n.p.z), deg_to_rad(float(args.get("pitch", 25))))
	if args.has("on"):
		_sit(args.on, away)
	main.prompt.visible = false
	RenderingServer.render_loop_enabled = true
	for _f in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args.path)


## Everybody on one wire or trunk, and the camera in front of it.
func _sit(on: String, away: float) -> void:
	var first := wild.animals[0]
	first.p = player.global_position
	var spot := {}
	if on == "bark":
		spot = wild._tree_near(first.p, 90.0)
	for _q in 400:
		if on == "wire" and spot.get("on", "") != "wire":
			spot = wild._perch(first, Vector3.INF, 80.0)
	if spot.is_empty() or on == "wire" and spot.on != "wire":
		_wrong("no %s here" % on)
		return
	var from: Vector3
	for q in wild.animals.size():
		var n := wild.animals[q]
		if on == "bark":
			n.tree = spot
			n.around = 0.8 + q * 0.5
			n.up = 1.4 + q * 0.35
			n.pitch = 1.0
			n.state = Animal.SIT
			wild._on_bark(n)
			from = spot.at + Vector3(sin(1.2), 0, cos(1.2)) * away + Vector3.UP * 0.2
		else:
			var along := Vector3(sin(spot.yaw + PI * 0.5), 0, cos(spot.yaw + PI * 0.5))
			n.p = spot.p + along * (q - wild.animals.size() * 0.5) * 0.3
			n.yaw = spot.yaw + (PI if q % 3 == 0 else 0.0)
			from = spot.p + Vector3(sin(spot.yaw + 0.5), 0, cos(spot.yaw + 0.5)) * away - Vector3.UP * 2.2
	player.global_position = from
	var to := wild.animals[wild.animals.size() / 2].p - player.eyes()
	player.set_look(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
