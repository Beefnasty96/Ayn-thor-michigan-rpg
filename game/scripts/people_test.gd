class_name PeopleTest
extends Node
## Automated check that everybody the census counts is in the game as a zombie, once.
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --people=1 [--at=LON,LAT]   the player's surroundings
##   godot --headless -- --radius=0 --far=0 --people=sums         all files: do they add up to the state's population?
##   godot --headless --fixed-fps 60 -- --people=towns             a dozen places: who is there and what it costs
##   godot --headless --fixed-fps 60 -- --people=drive --at=-83.0497,42.3978       through a dense city at 56 mph: does the crowd keep up?
##   godot --fixed-fps 60 -- --people=views --shot=out.png [--at=LON,LAT] [--yaw=DEG]    pictures: the street, from above, the settings

const TOWNS := [["Detroit, downtown", -83.0466, 42.3316], ["Hamtramck", -83.0497, 42.3978], ["Lansing", -84.5525, 42.7337], ["East Lansing dormitories", -84.4935, 42.7265],
	["Troy, offices", -83.1836, 42.5620], ["Traverse City", -85.6206, 44.7631], ["Copemish", -85.9234, 44.4811], ["Jackson prison", -84.3936, 42.3010], ["a road in the Upper Peninsula", -88.35, 46.35]]

var main: Node3D
var player: Player
var world: WorldStreamer
var people: Residents
var _failed := false
var _walked := {}                    ## those who went somewhere: they may stop close to a table
var _known := {}                     ## who came -> how near they appeared, meters


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	world = main.streamer
	people = main.residents
	people.file = "user://people_test_%d.dat" % OS.get_process_id()
	player.health.safe = true
	if args.people == "sums":
		_sums()
	elif args.people == "towns":
		await _towns()
	elif args.people == "drive":
		await _drive()
	elif args.has("path"):
		await _views(args)
	else:
		await _check()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(people.file))
	print("AUTOTEST people: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST people %s: %s" % ["ok" if ok else "FAILED", what])


func _process(_dt: float) -> void:
	for who: Vector3i in people.live:
		if not _known.has(who) and is_instance_valid(people.live[who]):
			_known[who] = people.live[who].global_position.distance_to(player.global_position)
		if is_instance_valid(people.live[who]) and main.horde._roams(people.live[who]):
			_walked[people.live[who]] = true


func _settle() -> void:
	await _wait(0.7)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 150000 and (not world.has_surface(world.to_world(player.global_position)) or world.pending_count() > 0 or world.interiors_pending() > 0 or people._new):
		await get_tree().process_frame
	await _fill()


## Until everybody who should be here is.
func _fill() -> void:
	var t := Time.get_ticks_msec()
	await _wait(0.1)
	while people._new and Time.get_ticks_msec() - t < 15000:
		await get_tree().process_frame
	print("  %d after %.1f s" % [people.live.size(), (Time.get_ticks_msec() - t) * 0.001])


func _go(w: Vector2, up := 0.5) -> void:
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	player.global_position = world.to_scene(w, 420.0)
	await _settle()
	var g := world.surface_at(w, INF)
	player.global_position = world.to_scene(w, float(g[0]) + up)


func _sums() -> void:
	var all := PeopleData.places()
	var state := int(all.state)
	var by_place := {}
	var total := 0
	for f in DirAccess.get_files_at(PeopleData.DIR):
		if not f.ends_with(".bin"):
			continue
		var a := f.get_basename().split("_")
		for y in PeopleData.REGION:
			for x in PeopleData.REGION:
				var k := Vector2i(int(a[0]), int(a[1])) * PeopleData.REGION + Vector2i(x, y)
				for part: PackedInt32Array in PeopleData.counts(k):
					for c in PeopleData.CELLS:
						if part[c] > 0:
							total += part[c]
							var p := Residents.lived_in(Vector3i(k.x, k.y, PeopleData.number(c, 0, 0)))
							by_place[p] = by_place.get(p, 0) + part[c]
	_say("%s people in the files, %s in the state" % [PeopleData.say(total), PeopleData.say(state)], total == state)
	var listed := 0
	var counties := {}
	for p: Array in all.places:
		listed += int(p[3])
		counties[int(p[2])] = counties.get(int(p[2]), 0) + int(p[3])
	_say("%d cities, villages and townships have %s" % [all.places.size(), PeopleData.say(listed)], listed == state)
	_say("%d counties are the sum of their places" % all.counties.size(), range(all.counties.size()).all(func(c): return counties[c] == int(all.counties[c][1])) and all.counties.size() == 83)
	var off := 0
	for q in all.places.size():
		off += absi(by_place.get(q, 0) - int(all.places[q][3]))
	_say("where a border cuts through 50 m: %.2f %% count for the neighbor" % (50.0 * off / state), 50.0 * off / state < 2.0)
	for name_: String in ["Detroit", "Lansing", "Traverse City"]:
		for q in all.places.size():
			if all.places[q][0] == name_ and all.places[q][1] == "city":
				print("  %s, %s: %s on the map" % [Residents.welcome(q), all.places[q][1], PeopleData.say(by_place.get(q, 0))])


## Is everybody in a tile's plan once?
func _plans() -> void:
	for k: Vector2i in world._loaded:
		var plan: Dictionary = world._loaded[k].people
		if plan.is_empty():
			continue
		var ids := {}
		var inside := 0
		for bi: int in plan["in"]:
			for id: int in plan["in"][bi]:
				ids[id] = true
				inside += 1
		for c: int in plan.out:
			for id: int in plan.out[c]:
				ids[id] = true
		var n := 0
		for part: PackedInt32Array in PeopleData.counts(k):
			for v in part:
				n += v
		var wet := (plan.at as Dictionary).values().filter(func(p): return InteriorBuilder._inside_other(world._loaded[k].occ, p, -1) or not RideSurface.water_at(world._loaded[k].ride, p.x, p.y).is_empty()).size()
		var road := (plan.at as Dictionary).values().filter(func(p): return RideSurface.on_road(world._loaded[k].ride, p)).size()
		_say("tile %s: %d people, %d in %d buildings, %d outside, %d of them in the street, %d in walls or water" % [k, n, inside, plan["in"].size(), plan.at.size(), road, wet],
			ids.size() == n and plan.count == n and inside + plan.at.size() == n and wet <= n * 0.03)


## Does everybody who hasn't walked off have room, inside if they are inside? (Where furniture came late they step aside a moment later.)
func _stand_well(when: String) -> void:
	var bad := {}
	for round_ in 2:
		if round_ == 1:
			await _wait(6.0)
		for who: Vector3i in people.live:
			var z: ZombieShow = people.live[who]
			if not is_instance_valid(z) or z.dead or not main.horde._all.has(z) or _walked.has(z):
				continue
			var key: String = main.horde._all[z].key
			var wrong: bool = main.horde.in_building(world.to_world(z.global_position)) != (key != "") or key != "" and not people._homeless(z) and not main.horde._stands_free(z)
			if wrong and round_ == 0:
				bad[who] = z.global_position
			elif bad.has(who) and not (wrong and z.global_position.distance_to(bad[who]) < 0.02):
				bad.erase(who)
	_say("%s: %d stand well, in something: %s" % [when, people.live.size() - bad.size(), bad], bad.size() <= people.live.size() * 0.01)


func _kill(z: ZombieShow) -> void:
	z.injuries.hurt("brain", 1000.0)
	z.react(true)


func _check() -> void:
	player.set_flying(false)
	await _settle()
	_plans()
	await _wait(1.5)
	print("  ", people.report())
	print("  ", Residents.welcome(people.here))
	_say("%d are here, %d of them inside" % [people.live.size(), main.horde.count_inside()], people.live.size() > 20 and people.live.size() <= people.most)
	var close: float = _known.values().min() if _known else 0.0
	_say("nobody appears beside the player at the start: %.1f m" % close, close > Residents.NOT_CLOSER_IN - 1.0)
	await _stand_well("at the start")
	# One dies.
	var who: Vector3i = people.live.keys()[0]
	var before: Array = people.numbers(people.lived_in(who)).place
	_kill(people.live[who])
	await _wait(0.8)
	var after: Dictionary = people.numbers(people.lived_in(who))
	_say("one dies: %s, %s, %s left" % [PeopleData.say(after.place[2]), PeopleData.say(after.county[2]), PeopleData.say(after.state[2])],
		people.is_dead(who) and int(after.place[2]) == int(before[2]) - 1 and int(after.county[1]) - int(after.county[2]) == 1 and int(after.state[1]) - int(after.state[2]) == 1)
	# Another one is led away, and everything is written down.
	var other: Vector3i = people.live.keys().filter(func(w): return people.world._loaded[Vector2i(w.x, w.y)].people.at.has(w.z))[0]
	var z: ZombieShow = people.live[other]
	var spot: Dictionary = main.horde.spot_near(player.global_position, 25.0, 40.0)
	z.stand(spot.at, 0.0)
	var where := world.to_world(z.global_position)
	people.save()
	var home := world.to_world(player.global_position)
	await _go(home + Vector2(2600.0, 0.0))
	_say("far away: %d of those from before are still here" % people.live.keys().filter(func(w): return w == who or w == other).size(), not people.live.has(other))
	people.dead.clear()
	people.fallen.clear()
	people.strayed.clear()
	people.restore()
	_say("read again from the disk", people.is_dead(who) and people.strayed.has(other) and int(people.numbers(people.lived_in(who)).place[2]) == int(before[2]) - 1)
	await _go(home)
	player.set_flying(false)
	await _wait(1.5)
	_say("back again: the dead one stays dead, the other one is where they went", not people.live.has(who) and people.live.has(other) and world.to_world(people.live[other].global_position).distance_to(where) < 12.0)
	await _stand_well("back again")
	# Nobody appears in plain sight while one walks and looks around.
	var known := people.live.duplicate()
	var bad := []
	var fresh := 0
	var start := world.to_world(player.global_position)
	for f in 60 * 25:
		var a := f / 60.0 * 0.5
		var w := start + Vector2(f * 0.06, 0.0)
		var g := world.surface_at(w, INF)
		if not g.is_empty():
			player.global_position = world.to_scene(w, float(g[0]) + 0.1)
		player.set_look(a, 0.0)
		await get_tree().process_frame
		for w_: Vector3i in people.live:
			if not known.has(w_) and is_instance_valid(people.live[w_]):
				fresh += 1
				var at: Vector3 = people.live[w_].global_position
				var d := at.distance_to(player.global_position)
				if d < 5.0 or d < Residents.FAR - 3.0 and people._seen(at):
					bad.append("%.0f m" % d)
		known = people.live.duplicate()
	_say("90 m on, %d came; in plain sight: %s" % [fresh, bad], bad.size() <= fresh * 0.03)
	# Fewer at once, nobody, and back.
	main.performance.put("zombies", 25.0)
	player.set_look(0.0, -1.5)
	await _wait(2.0)
	_say("25 at once: %d" % people.live.size(), people.live.size() <= 60)
	main.performance.put("zombies", 200.0)
	people.send_away_or_back()
	main.horde.clear()
	await _wait(1.0)
	_say("sent away: %d" % main.horde.count(), main.horde.count() == 0 and people.away)
	people.send_away_or_back()
	await _fill()
	_say("and back: %d" % people.live.size(), people.live.size() > 20 and not people.is_dead(Vector3i.ZERO))
	var were := people.live.size()
	var came: int = main.horde.come(14, player.global_position)
	await _wait(0.1)
	_say("an alarm draws %d more of them, and nobody new" % came, came > 0 and people.live.size() >= were and main.horde.settled.size() == main.horde.count())


func _towns() -> void:
	for t: Array in TOWNS:
		await _go(main._lonlat_to_world(Vector2(t[1], t[2])), 25.0)
		await _wait(2.5)
		var w := world.to_world(player.global_position)
		var k := world.tile_of(w)
		var plan: Dictionary = world._loaded[k].people
		var took := 0
		for _q in 10:
			var a := Time.get_ticks_usec()
			people._look()
			took += Time.get_ticks_usec() - a
		var again := Time.get_ticks_usec()
		PeopleData.plan(world._loaded[k].data, world._loaded[k].ride, world._loaded[k].occ, world._loaded[k].doors)
		again = Time.get_ticks_usec() - again
		var near := people.live.values().filter(func(z): return z.global_position.distance_to(player.global_position) < 100.0).size()
		print("TOWN %s: %s | %d on this km², %d outside | here %d, within 100 m %d, inside %d, waiting %d | look %.1f ms, plan %.0f ms" % [t[0], Residents.welcome(people.here) if people.here >= 0 else "?",
			plan.get("count", 0), plan.get("at", {}).size(), people.live.size(), near, main.horde.count_inside(), people._queue.size(), took / 10000.0, again / 1000.0])
		_say("%s has people, or is the wilderness" % t[0], (plan.get("count", 0) > 0) != String(t[0]).contains("Upper"))


func _drive() -> void:
	await _settle()
	await _wait(2.0)
	player.set_flying(true)
	var start := world.to_world(player.global_position)
	var most := 0
	var slow := 0                        # frames in which it took more than 8 ms
	var sum := 0
	var frames := 60 * 36
	var least := 1000
	var close := []
	var had := people.live.duplicate()
	var came := 0
	for f in frames:
		var w := start + Vector2(0.0, 25.0 * f / 60.0)
		var g := world.surface_at(w, INF)
		if not g.is_empty():
			player.global_position = world.to_scene(w, float(g[0]) + 0.5)
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		people._bring()
		t = Time.get_ticks_usec() - t
		most = maxi(most, t)
		slow += 1 if t > 8000 else 0
		sum += t
		for who: Vector3i in people.live:
			if not had.has(who):
				came += 1
				var d: float = people.live[who].global_position.distance_to(player.global_position)
				if d < Residents.FAR - 2.0 and people._seen(people.live[who].global_position):
					close.append(roundi(d))
		had = people.live.duplicate()
		if f % 60 == 0:
			least = mini(least, people.live.size())
	_say("900 m in 36 s: %d came, at least %d around; %.2f ms a frame, %.1f at most, more than 8 in %d frames; in plain sight nearer than %.0f m: %s" % [came, least, sum / 1000.0 / frames, most / 1000.0, slow, Residents.FAR, close],
		least > 80 and close.size() < came * 0.03)


func _views(args: Dictionary) -> void:
	player.set_flying(false)
	RenderingServer.render_loop_enabled = false      # nobody sees these frames. Needs --fixed-fps 60.
	await _settle()
	main.gun.put(false)
	player.set_look(-deg_to_rad(float(args.get("yaw", "0"))), -0.03)
	await _wait(4.0)
	await _shoot(args.path.replace(".png", "_street.png"))
	player.set_flying(true)
	player.global_position.y += 28.0
	player.set_look(player.rotation.y, -0.5)
	await _wait(1.0)
	await _shoot(args.path.replace(".png", "_above.png"))
	player.set_flying(false)
	main.survivor.screen.open(CharacterScreen.PERFORMANCE)
	main.survivor.screen.performance_page.picked = PerformanceSettings.LIST.size() - 1
	main.survivor.screen.performance_page.paint()
	await _wait(0.4)
	await _shoot(args.path.replace(".png", "_settings.png"))


func _shoot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _f in 5:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path, "   ", people.report(), "   ", people.live.size())
