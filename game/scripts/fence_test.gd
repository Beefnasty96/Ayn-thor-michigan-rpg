class_name FenceTest
extends Node
## Automated check of curbs, fences and gates, with the buttons of the Thor.
##   godot --headless --fixed-fps 60 -- --fences=1 [--at=LON,LAT] [--count=8]
##       walks against gates and through them, climbs over every kind of fence around, shoots at them,
##       steps up on curbs, and rides the ATV up curbs and against fences
##   godot --headless --fixed-fps 60 -- --fences=gates [--kind=12] [--at=LON,LAT]
##       only the gates, all or of one kind of fence (12 = razor wire); --fences=over: only climbing over them
##   godot --headless -- --radius=0 --far=0 --fences=border [--at=LON,LAT]
##       do the fences and curbs of a tile and its neighbours fit together, and how long do they take

var main: Node3D
var player: Player
var world: WorldStreamer
var gates: FenceGates
var _failed := 0


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	gates = main.gates
	if args.fences == "border":
		_border()
	elif args.fences == "over":
		player.set_flying(false)
		await _wait(0.5)
		await _over(int(args.get("count", 8)), int(args.get("kind", -1)))
	elif args.fences == "gates":
		player.set_flying(false)
		await _wait(0.5)
		await _gates(int(args.get("count", 8)), int(args.get("kind", -1)))
	else:
		_cut()
		player.set_flying(false)
		await _wait(0.5)
		while world.pending_count() > 0:
			await get_tree().process_frame
			OS.delay_msec(3)
		if main.atv != null:
			main.atv.queue_free()
			main.atv = null
		await get_tree().process_frame
		await _curbs(int(args.get("count", 8)))
		await _gates(int(args.get("count", 8)))
		await _over(int(args.get("count", 8)))
		await _ride()
	print("AUTOTEST fences: %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## A large shape comes into the world in pieces: nothing of it may get lost. And the index of the buildings of a tile finds them.
func _cut() -> void:
	var faces := PackedVector3Array()
	for q in FenceKit.LARGE:
		var at := Vector3(fmod(q * 37.7, 1000.0), 0.0, -fmod(q * 91.3, 1000.0))
		faces.append_array([at, at + Vector3.RIGHT, at + Vector3.UP])
	var pieces: Array = FenceKit._shape(faces).get_meta("cut", [])
	var there := 0
	for p: ConcavePolygonShape3D in pieces:
		there += p.get_faces().size()
	_say("a large shape in %d pieces: %d of %d corners" % [pieces.size(), there, faces.size()], pieces.size() > 9 and there == faces.size())
	var doors := [{"bb": Rect2(10, 10, 200, 8)}, {}, {"bb": Rect2(500, 500, 5, 5)}]
	var found := WorldStreamer._near_doors(WorldStreamer._door_cells(doors), Vector2(150, 30), 40.0)
	_say("buildings near a place: %s" % [found], found == [0])


func _say(what: String, ok: bool) -> void:
	if not ok:
		_failed += 1
	print("AUTOTEST fences %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


func _ground(p: Vector3) -> float:
	return world.height_at(world.to_world(p))


## Stand at p (on the ground) looking along `dir`. False if there is no room.
func _stand(p: Vector3, dir: Vector3) -> bool:
	p.y = _ground(p) + 0.05
	if not player.fits(p):
		return false
	player.auto_move = Vector2.ZERO
	player.velocity = Vector3.ZERO
	player.global_position = p
	player.set_look(atan2(-dir.x, -dir.z), -0.25)
	return true


func _walk(s: float) -> void:
	player.auto_move = Vector2(0, -1)
	await _wait(s)
	player.auto_move = Vector2.ZERO
	await _wait(0.1)


# ------------------------------------------------------------------ curbs

func _curbs(count: int) -> void:
	var steps := []
	var eyes := []
	for k: Vector2i in world._loaded:
		var ride: Dictionary = world._loaded[k].ride
		if ride.is_empty():
			continue
		for run: Dictionary in ride.edges.runs:
			var st: Dictionary = run.at
			var q: int = st.s.size() / 2
			if st.low[q] < 1.0 or st.deep[q] < 1.4 or not Rect2(5, 5, 990, 990).has_point(st.p[q]) or steps.size() >= count * 6 or not st.in[q] or st.corner[q]:
				continue
			var node: Node3D = world._loaded[k].node
			var on := func(x: float) -> Vector3:
				var at: Vector2 = st.p[q] + st.n[q] * x
				return node.to_global(Vector3(at.x, 0, at.y))
			var up: Vector3 = on.call(1.1)
			var low: Vector3 = on.call(-0.7)
			var a := world.surface_at(world.to_world(up), INF)
			var b := world.surface_at(world.to_world(low), INF)
			if not b[2]:
				continue
			steps.append((float(a[0]) - _ground(up)) - (float(b[0]) - _ground(low)))
			if OS.is_stdout_verbose() and steps[-1] < 0.1:
				print("  low curb: tile %s at %s, %.3f, on road %s, class %s, deep %.2f" % [k, st.p[q], steps[-1], a[2], run.class[0], st.deep[q]])
			if eyes.size() < count and _stand(up, low - up):
				await _wait(0.4)
				eyes.append(player.camera.global_position.y - Player.EYE.y - _ground(player.global_position))
	if steps.is_empty():
		print("AUTOTEST fences: no curbs here")
		return
	steps.sort()
	eyes.sort()
	_say("%d curbs, %.2f to %.2f m high; eyes %.2f to %.2f m higher on them" % [steps.size(), steps[0], steps[-1], eyes[0], eyes[-1]],
		steps[steps.size() / 10] > 0.10 and steps[-1] < 0.16 and eyes[eyes.size() / 4] > 0.10)


# ------------------------------------------------------------------ gates

func _gates(count: int, only := -1) -> void:
	var all := []
	for k: Vector2i in world._loaded:
		for list: Array in world._loaded[k].gates.values():
			all.append_array(list)
	var here := player.global_position
	all.sort_custom(func(a, b): return a.node.to_global(a.base).distance_to(here) < b.node.to_global(b.base).distance_to(here))
	var done := {}
	var tried := 0
	for g: Dictionary in all:
		if tried >= count or done.get(g.kind, 0) >= 2 or only >= 0 and g.kind != only or not is_instance_valid(g.node) or g.a.distance_to(g.b) < 0.85:
			continue
		var d: Vector2 = (g.b - g.a).normalized()
		var n := Vector3(-d.y, 0, d.x)
		var mid: Vector3 = g.node.to_global(Vector3((g.a.x + g.b.x) * 0.5, 0, (g.a.y + g.b.y) * 0.5))
		var way := -n
		if not _stand(mid + n * 1.5, -n) or not _room(mid, n) or not _room(mid, -n):
			continue
		tried += 1
		done[g.kind] = done.get(g.kind, 0) + 1
		await _wait(0.4)
		var side := func() -> float: return (player.global_position - mid).dot(n)
		var name := "gate of kind %d, %.1f m wide" % [g.kind, g.a.distance_to(g.b)]
		if OS.is_stdout_verbose():
			print("  gate at %s, towards %s" % [(g.a + g.b) * 0.5, Vector2(way.x, way.z)])
		var seen: bool = gates.target.get("id", 0) == g.id and gates.prompt(true) == "X   Open the gate"
		await _walk(0.8)
		var shut: float = side.call()
		_stand(mid + n * 1.5, way)
		await _wait(0.25)
		await _press(JOY_BUTTON_X)
		await _wait(0.7)
		var open := gates.opened.has(g.id)
		await _walk(0.75)
		var through: float = side.call()
		if through > -0.4 and OS.is_stdout_verbose():
			for y: float in [0.1, 0.3, 0.6, 1.0, 1.4, 1.7]:
				for x: float in [-0.3, 0.0, 0.3]:
					var at := mid + Vector3(d.x, 0, d.y) * x + Vector3.UP * (_ground(mid) + y - mid.y)
					var q := PhysicsRayQueryParameters3D.create(at + n * 1.5, at - n * 1.5, 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
					q.hit_back_faces = true
					var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
					if not hit.is_empty():
						print("  %.1f m up and %.1f m along it: %s, %.2f m before it" % [y, x, hit.collider.name, (hit.position - mid).dot(n)])
		# (Out of the way of a broad leaf.)
		_stand(mid - n * maxf(1.5, g.a.distance_to(g.b) + 0.5), n)
		await _wait(0.3)
		var near: bool = not gates.target.is_empty()
		gates.toggle(g)
		await _wait(0.7)
		await _walk(0.8)
		var again: float = side.call()
		_say("%s: seen %s, stops at %.2f, open %s, through to %.2f, shut again stops at %.2f %s" % [name, seen, shut, open, through, again, "" if near else "(out of sight when open)"],
			seen and shut > 0.2 and open and through < -0.4 and again < -0.2)
	if tried == 0:
		print("AUTOTEST fences: no gates here")


func _near(p: Vector3) -> bool:
	var tile: Dictionary = world._loaded.get(world.tile_of(world.to_world(p)), {})
	return not tile.is_empty() and not tile.ride.is_empty()


## Can one stand and walk there?
func _room(mid: Vector3, n: Vector3) -> bool:
	for x: float in [0.75, 1.5]:
		var p := mid + n * x
		p.y = _ground(p) + 0.1
		if not player.fits(p):
			return false
	var q := PhysicsRayQueryParameters3D.create(mid + n * 0.2 + Vector3.UP * (_ground(mid) + 1.0 - mid.y), mid + n * 1.6 + Vector3.UP * (_ground(mid) + 1.0 - mid.y), 1 | FenceKit.OPEN_LAYER)
	q.hit_back_faces = true
	return absf(_ground(mid + n * 1.5) - _ground(mid)) < 0.5 and player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ over fences, and bullets

func _over(count: int, only := -1) -> void:
	var by := {}
	var k := world.tile_of(world.to_world(player.global_position))
	var tile := _tile(k)
	var node: Node3D = world._loaded[k].node
	for run: Dictionary in tile.yards.runs:
		for q in run.pts.size() - 1:
			var a: Vector2 = run.pts[q]
			var b: Vector2 = run.pts[q + 1]
			if a.distance_to(b) < 2.5:
				continue
			if not by.has(run.kind):
				by[run.kind] = []
			var mid := (a + b) * 0.5
			var d := (b - a).normalized()
			by[run.kind].append([node.to_global(Vector3(mid.x, 0, mid.y)), Vector3(-d.y, 0, d.x), run.high])
	var here := player.global_position
	for kind: int in by:
		if only >= 0 and kind != only:
			continue
		var list: Array = by[kind]
		list.sort_custom(func(a, b): return a[0].distance_to(here) < b[0].distance_to(here))
		var tried := 0
		var over := 0
		var blocked := 0
		var shots := 0
		var high := 0.0
		for at: Array in list:
			if tried >= mini(count, 4):
				break
			var mid: Vector3 = at[0]
			var n: Vector3 = at[1]
			# Some reach a little into the next tile, which may only be there as seen from far: no ground to climb down to.
			if not _near(mid - n * 1.5) or not _near(mid + n * 1.5):
				continue
			mid.y = _ground(mid)
			if not _room(mid, n) or not _room(mid, -n) or not _stand(mid + n * 0.8, -n):
				continue
			tried += 1
			high = maxf(high, at[2])
			await _wait(0.2)
			await _walk(0.5)
			var stops: bool = (player.global_position - mid).dot(n) > 0.15
			blocked += 1 if stops else 0
			if not stops:
				print("  not stopped at %s in tile %s" % [node.to_local(mid), k])
			# A bullet at half its height.
			var y := Vector3.UP * float(at[2]) * 0.5
			var hit: Dictionary = main.bullets.ray(mid + n * 0.6 + y, mid - n * 0.6 + y, [player.get_rid()])
			var goes: bool = hit.is_empty() or (hit.collider as Node).is_in_group("boards")
			var right := goes == (kind in FenceKit.OPEN or kind in FenceKit.BOARDS)
			shots += 1 if right else 0
			if not right:
				print("  bullet wrong at %s in tile %s: %s" % [node.to_local(mid), k, hit])
			_stand(mid + n * 0.8, -n)
			await _wait(0.25)
			await _press(JOY_BUTTON_A)
			await _wait(1.7)
			var gone := (player.global_position - mid).dot(n) < -0.2 and player.is_on_floor() and not player.climbing()
			over += 1 if gone else 0
			if not gone and not kind in [FenceKit.RAZOR, FenceKit.RAMPART]:
				print("  not over at %s along %s in tile %s: %.2f before it, %.2f above the ground, climbing %s" % [node.to_local(mid), -n, k, (player.global_position - mid).dot(n),
					player.global_position.y - _ground(player.global_position), player.climbing()])
		if tried > 0:
			# (Nobody gets over those of a prison.)
			var can := 0 if kind in [FenceKit.RAZOR, FenceKit.RAMPART] else tried
			_say("fence of kind %d, %.1f m: %d of %d stop somebody walking, got over %d, bullets right %d" % [kind, high, blocked, tried, over, shots],
				blocked == tried and over == can and shots == tried)


# ------------------------------------------------------------------ on the ATV

## Ride from `from` towards `to` for s seconds, at 9 m/s to begin with. True if there was room for that.
func _dash(atv: Vehicle, from: Vector3, to: Vector3, s: float) -> bool:
	var dir := (to - from) * Vector3(1, 0, 1)
	var space := player.get_world_3d().direct_space_state
	for x: float in [-0.7, 0.0, 0.7]:
		var side := dir.normalized().cross(Vector3.UP) * x
		var a := from + side - dir.normalized() * 1.5
		var b := to + side - dir.normalized() * 0.4
		a.y = _ground(a) + 0.6
		b.y = _ground(b) + 0.6
		var q := PhysicsRayQueryParameters3D.create(a, b, 1 | FenceKit.OPEN_LAYER, [player.get_rid(), atv.get_rid()])
		q.hit_back_faces = true
		if not space.intersect_ray(q).is_empty():
			return false
	atv.place(world.to_world(from), atan2(-dir.x, -dir.z))
	atv.linear_velocity = -atv.global_basis.z * 9.0
	player.auto_move = Vector2(0, -1)
	await _wait(s)
	player.auto_move = Vector2.ZERO
	return true


func _ride() -> void:
	var k := world.tile_of(world.to_world(player.global_position))
	var tile := _tile(k)
	var node: Node3D = world._loaded[k].node
	var to3 := func(p: Vector2) -> Vector3: return node.to_global(Vector3(p.x, 0, p.y))
	if main.atv == null and not main.bring_atv():
		print("AUTOTEST fences: no room for the ATV here")
		return
	var atv: Vehicle = main.atv
	player.get_on(atv)
	await _wait(0.3)
	# Up a curb.
	var up := 0
	var tried := 0
	for run: Dictionary in tile.edges.runs:
		var st: Dictionary = run.at
		var q: int = st.s.size() / 2
		if tried >= 5 or st.low[q] < 1.0 or st.deep[q] < 1.4 or not st.in[q] or not Rect2(20, 20, 960, 960).has_point(st.p[q]):
			continue
		if not await _dash(atv, to3.call(st.p[q] - st.n[q] * 4.0), to3.call(st.p[q] + st.n[q] * 6.0), 0.8):
			continue
		tried += 1
		var over := (node.to_local(atv.global_position) - Vector3(st.p[q].x, 0, st.p[q].y)).dot(Vector3(st.n[q].x, 0, st.n[q].y))
		up += 1 if over > 1.0 and atv.global_basis.y.y > 0.85 else 0
	if tried > 0:
		_say("the ATV gets up %d of %d curbs" % [up, tried], up == tried)
	# Against fences.
	var by := {}
	for run: Dictionary in tile.yards.runs:
		if by.get(run.kind, [0, 0])[0] >= 2:
			continue
		for q in run.pts.size() - 1:
			var a: Vector2 = run.pts[q]
			var b: Vector2 = run.pts[q + 1]
			var mid := (a + b) * 0.5
			if a.distance_to(b) < 5.0 or not Rect2(20, 20, 960, 960).has_point(mid):
				continue
			var n := (b - a).normalized().orthogonal()
			if not await _dash(atv, to3.call(mid + n * 5.0), to3.call(mid), 1.2):
				continue
			var left := (Vector2(node.to_local(atv.global_position).x, node.to_local(atv.global_position).z) - mid).dot(n)
			by[run.kind] = [by.get(run.kind, [0, 0])[0] + 1, by.get(run.kind, [0, 0])[1] + (1 if left > 0.0 else 0)]
			break
	for kind: int in by:
		_say("fence of kind %d stops the ATV: %d of %d" % [kind, by[kind][1], by[kind][0]], by[kind][0] == by[kind][1])


# ------------------------------------------------------------------ from tile to tile

## Works out the curbs and fences of a tile once more.
func _tile(k: Vector2i) -> Dictionary:
	var t := WorldStreamer._source(world.catalog, k)
	if t.is_empty():
		return {}
	# As MapTileBuilder.build() does it.
	AllMart.level(t)
	AllMart.pave(t)
	t["layers"] = GroundPaint.layers(t, 1)
	AllMart.uncover(t)
	GasStations.clear(t)
	SelfStorage.prepare(t)
	TrailerParks.prepare(t)
	McFatface.prepare(t)
	AllMart.prepare(t)
	WeedShop.prepare(t)
	GunPawn.prepare(t)
	Dealer.prepare(t)
	Hospital.prepare(t)
	Justice.prepare(t)
	var buildings: Array = t.vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
	var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
	McFatface.rename(buildings, listings)
	AllMart.rename(buildings, listings)
	WeedShop.rename(buildings, listings)
	GunPawn.rename(buildings, listings)
	Dealer.rename(buildings, listings)
	SelfStorage.number(t)
	SelfStorage.rename(buildings, listings)
	Vulvalean.open_shops(t, grid, listings)
	var occ := InteriorBuilder.building_grid(buildings)
	var plans := []
	for bi in buildings.size():
		plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
	for bi in plans.size():              # it moves the doors
		Facade.plan(buildings[bi], t, plans[bi], bi, occ)
	GasStations.settle(t, occ, plans)
	CarSpots.new(t, occ, plans).drives()
	var t0 := Time.get_ticks_msec()
	var edges := StreetEdges.plan(t, occ)
	var t1 := Time.get_ticks_msec()
	t["decks"] = YardDecks.plan(t, plans).map(func(d): return d.way)
	var yards := YardFences.plan(t, occ, plans, edges)
	JusticeGrounds.enclose(t, yards)
	StorageExterior.enclose(t, yards)
	return {"t": t, "edges": edges, "yards": yards, "ms": [t1 - t0, Time.get_ticks_msec() - t1]}


func _border() -> void:
	var c := world.tile_of(world.to_world(player.global_position))
	var made := {}
	for k: Vector2i in [c, c + Vector2i(1, 0), c + Vector2i(0, 1)]:
		var tile := _tile(k)
		if tile.is_empty():
			continue
		var t3 := Time.get_ticks_msec()
		var yards: Dictionary = tile.yards
		var kit := FenceKit.build(yards.runs, yards.gates, tile.t)
		var panels := 0
		for p: Array in kit.panels:
			panels += p[1].instance_count
		var long := 0.0
		for run: Dictionary in yards.runs:
			for q in run.pts.size() - 1:
				long += run.pts[q].distance_to(run.pts[q + 1])
		print("AUTOTEST fences: tile %s: curbs %d ms, yards %d ms, panels %d ms: %.1f km of fence, %d panels, %d gates" % [k, tile.ms[0], tile.ms[1], Time.get_ticks_msec() - t3,
			long / 1000.0, panels, yards.gates.size()])
		made[k] = {"runs": yards.runs, "curbs": tile.edges.runs}
	for k: Vector2i in made:
		for by: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if made.has(k + by):
				_seam(made[k], made[k + by], by)


## Fences twice, and curbs that don't go on, along the edge between two tiles.
func _seam(a: Dictionary, b: Dictionary, by: Vector2i) -> void:
	var move := Vector2(by.x, -by.y) * 1000.0
	var twice := 0.0
	var all := 0.0
	var others := []
	for run: Dictionary in b.runs:
		for q in run.pts.size() - 1:
			others.append([run.pts[q] + move, run.pts[q + 1] + move])
	var near := func(p: Vector2) -> bool: return absf(p.x - 1000.0) < 40.0 if by.x == 1 else absf(p.y) < 40.0
	for run: Dictionary in a.runs:
		for q in run.pts.size() - 1:
			var p: Vector2 = run.pts[q]
			var r: Vector2 = run.pts[q + 1]
			if not near.call(p) or p.distance_to(r) < 1.0:
				continue
			all += p.distance_to(r)
			var d := (r - p).normalized()
			for o: Array in others:
				if absf((o[1] - o[0] as Vector2).normalized().dot(d)) > 0.97 and Geometry2D.get_closest_point_to_segment((p + r) * 0.5, o[0], o[1]).distance_to((p + r) * 0.5) < 0.8:
					twice += p.distance_to(r)
					break
	# Curbs: where one crosses the edge, the other tile has one at the same place.
	var ends := [[], []]
	for s in 2:
		for run: Dictionary in ([a, b][s] as Dictionary).curbs:
			var st: Dictionary = run.at
			for q in st.s.size() - 1:
				var p: Vector2 = st.p[q] + (move if s == 1 else Vector2.ZERO)
				var r: Vector2 = st.p[q + 1] + (move if s == 1 else Vector2.ZERO)
				var x0 := p.x - 1000.0 if by.x == 1 else p.y
				var x1 := r.x - 1000.0 if by.x == 1 else r.y
				if x0 * x1 < 0.0 or x0 == 0.0:
					ends[s].append([p.lerp(r, x0 / (x0 - x1) if x0 != x1 else 0.0), st.deep[q], st.low[q], st.walk[q]])
	var alone := 0
	for e: Array in ends[0]:
		if (e[0].x if by.y == 1 else e[0].y) < 0.0 or (e[0].x if by.y == 1 else e[0].y) > 1000.0:
			continue
		if not ends[1].any(func(o): return o[0].distance_to(e[0]) < 0.1 and absf(o[2] - e[2]) < 0.1 and o[3] == e[3]):
			alone += 1
			if OS.is_stdout_verbose():
				print("  no curb to go on at %s, deep %.2f: %s" % [e[0], e[1], ends[1].filter(func(o): return o[0].distance_to(e[0]) < 12.0)])
	_say("edge towards %s: %.0f m of fence near it, %.0f m of it twice; %d curbs cross it, %d don't go on" % [by, all, twice, ends[0].size(), alone],
		twice <= all * 0.03 and alone <= ends[0].size() * 0.1)
