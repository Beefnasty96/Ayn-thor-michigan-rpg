class_name FootingTest
extends Node
## Automated check of how loud steps are on each ground.
##   godot --headless --fixed-fps 60 -- --footing=1 --radius=0 --far=0 [--at=LON,LAT] [--sounds=out.wav]

var main: Node3D
var player: Player
var crowd: ZombieCrowd
var world: WorldStreamer
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	crowd = main.crowd
	world = main.streamer
	crowd.rng.seed = 4
	seed(4)
	player.set_flying(false)
	player.gun.put(false)
	await _wait(1.5)
	while world.pending_count() > 0 or world.interiors_pending() > 0:
		await _wait(0.2)
	_rules()
	if args.has("sounds"):
		_write(args.sounds)
	_places()
	_planks()
	await _walk()
	await _rooms()
	await _hears()
	print("AUTOTEST footing: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST footing %s: %s" % ["ok" if ok else "FAILED", what])


## The lists fit together, and everything gets louder with speed.
func _rules() -> void:
	var known := Footing.LOUD.keys()
	var lost := []
	for list: Dictionary in [Footing.GROUND, Footing.FLOORS, Footing.ROADS, Footing.DRIVES]:
		lost.append_array(list.values().filter(func(id): return not id in known))
	lost.append_array(known.filter(func(id): return not FootSound.KINDS.has(id)))
	var names := (load("res://scripts/ground_layers.gd") as Script).get_script_constant_map()
	lost.append_array(names.keys().filter(func(id): return names[id] is int and not Footing.GROUND.has(id)))
	_say("every ground has its loudness and its sound %s" % [lost], lost.is_empty())
	var wrong := []
	for id: String in known:
		var r := [Footing.reach(id, Player.SNEAK_SPEED, true), Footing.reach(id, 2.0), Footing.reach(id, Player.WALK_SPEED), Footing.reach(id, Player.SPRINT_SPEED)]
		print("FOOTING %-9s heard: sneaking %.1f m, slowly %.1f, walking %.1f, sprinting %.1f" % ([id] + r))
		if not (r[0] > 0.0 and r[0] < r[1] and r[1] < r[2] and r[2] < r[3]) or Footing.reach(id, 0.0) != 0.0:
			wrong.append(id)
	_say("the faster the louder, and nothing when standing %s" % [wrong], wrong.is_empty())
	var t := Time.get_ticks_usec()
	var quiet := []
	for id: String in known:
		if FootSound.make(id, 0).data.size() < 2000:
			quiet.append(id)
	_say("%d sounds made in %.0f ms %s" % [known.size(), (Time.get_ticks_usec() - t) / 1000.0, quiet], quiet.is_empty())


## What is where in this tile.
func _places() -> void:
	var k := world.tile_of(world.to_world(player.global_position))
	var data: Dictionary = world._loaded[k].data
	var ride: Dictionary = world._loaded[k].ride
	var found := {}
	var t := Time.get_ticks_usec()
	var n := 0
	for y in range(5, 1000, 10):
		for x in range(5, 1000, 10):
			var id := Footing.outdoors(data, ride, Vector2(x, y), 9999.0)
			found[id] = found.get(id, 0) + 1
			n += 1
	_say("grounds of this square kilometer: %s, %.0f µs each" % [found, float(Time.get_ticks_usec() - t) / n], found.size() >= 5 and found.has("asphalt") and found.has("concrete"))
	_say("each piece of road knows what it is", ride.ways.size() * RideSurface.STRIDE == ride.seg.size())


## Decks and wooden steps, from above.
func _planks() -> void:
	var here := player.global_position
	var k := world.tile_of(world.to_world(here))
	var heard := {}
	for way: PackedVector2Array in (world._loaded[k].data.get("planks", []) as Array).slice(0, 40):
		var c := Vector2.ZERO
		for p in way:
			c += p / way.size()
		var top := (world._loaded[k].node as Node3D).to_global(Vector3(c.x, 0.0, c.y))
		var s := world.surface_at(world.to_world(top), 9999.0)
		if s.is_empty():
			continue                     # (just over the edge of the tile)
		var g: float = s[0]
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(top.x, g + 3.0, top.z), Vector3(top.x, g - 1.0, top.z), 1, [player.get_rid()]))
		if hit.is_empty() or hit.position.y < g + 0.1:
			continue
		player.global_position = hit.position
		var id := player.footing.under_feet()
		heard[id] = heard.get(id, 0) + 1
	player.global_position = here
	var sum := 0
	for id: String in heard:
		sum += heard[id]
	_say("decks and wooden steps: %s" % heard, sum == 0 or heard.get("wood", 0) >= sum * 0.9)


## Four steps on each ground in a row, as a file to listen to: walking over it, as loud as in the game against each other.
func _write(path: String) -> void:
	var all := PackedByteArray()
	for id: String in Footing.LOUD:
		var part := PackedFloat32Array()
		part.resize(int(GunSound.RATE * 1.9))
		for n in 4:
			var data := FootSound.make(id, n % FootSound.EACH).data
			var loud := db_to_linear(FootSound.loudness(Footing.reach(id, Player.WALK_SPEED)) + 10.0)
			var from := int(GunSound.RATE * n * 0.34)
			for q in data.size() / 2:
				part[from + q] += data.decode_s16(q * 2) * loud
		for v in part:
			var at := all.size()
			all.resize(at + 2)
			all.encode_s16(at, clampi(int(v), -32000, 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = GunSound.RATE
	wav.data = all
	wav.save_to_wav(path)


## Steps while walking, crouched and sprinting, and a landing.
func _walk() -> void:
	crowd.paths.space = player.get_world_3d().direct_space_state
	var here := player.global_position
	var before := -1.0
	# The way that is free the farthest.
	var most := 0.0
	for q in 32:
		var way := Vector3.FORWARD.rotated(Vector3.UP, q * TAU / 32.0)
		var hit := crowd.paths.space.intersect_ray(PhysicsRayQueryParameters3D.create(here + Vector3.UP * 0.5, here + Vector3.UP * 0.5 + way * 30.0, player.collision_mask, [player.get_rid()]))
		var free := 30.0 if hit.is_empty() else here.distance_to(hit.position)
		if free > most:
			most = free
			player.set_look(q * TAU / 32.0, 0.0)
	for how: String in ["sneaking", "walking", "sprinting"]:
		player.global_position = here
		player.stamina.left = 100.0
		player.sneak(how == "sneaking")
		if how == "sprinting":
			Input.action_press("sprint")
		player.auto_move = Vector2(0, -1)
		await _wait(0.6)
		var n := player.footing.steps
		var far := 0.0                   # the most: it may end at a wall
		for _q in 90:
			await get_tree().physics_frame
			far = maxf(far, player.footing.heard())
		_say("%s on %s: %d steps in 1.5 s, heard %.1f m away, %.0f dB" % [how, player.footing.on, player.footing.steps - n, far, player.footing.sound.last_db], far > before and player.footing.steps > n)
		before = far
		player.auto_move = Vector2.ZERO
		Input.action_release("sprint")
		await _wait(0.3)
	player.sneak(false)
	_say("standing still: %.1f m" % player.footing.heard(), player.footing.heard() == 0.0)
	player.global_position = here + Vector3.UP * 1.0
	player.velocity = Vector3.ZERO
	player.footing.sound.last = ""
	await _wait(1.0)
	_say("coming down makes a noise on %s" % player.footing.sound.last, player.footing.sound.last != "")
	player.global_position = here


## Floors of the houses around.
func _rooms() -> void:
	var here := player.global_position
	var floors := {}
	var good := 0
	var all := 0
	for key: String in world._interiors:
		var it: Dictionary = world._interiors[key]
		if it.get("node") == null or not is_instance_valid(it.node):
			continue
		for m: Node in it.node.get_children():
			if not m is MeshInstance3D or not (m as MeshInstance3D).mesh.has_meta("treads"):
				continue
			var treads: Array = (m as MeshInstance3D).mesh.get_meta("treads")
			for q in range(0, mini(treads.size(), 60), 3):
				var tri := InteriorBuilder.triangles(treads[q + 2])
				if tri.size() < 3:
					continue
				var c: Vector2 = (treads[q + 2][tri[0]] + treads[q + 2][tri[1]] + treads[q + 2][tri[2]]) / 3.0
				player.global_position = (world._loaded[it.k].node as Node3D).to_global(Vector3(c.x, float(treads[q]) + 0.01, c.y))
				var id := player.footing.under_feet()
				floors[id] = floors.get(id, 0) + 1
				all += 1
				if id == Footing._floors.get(int(treads[q + 1]), "tile") or id == "wood":
					good += 1
	player.global_position = here
	_say("%d of %d floors are what they look like: %s" % [good, all, floors], all > 0 and good >= all * 0.95)
	await _wait(0.2)


## One with its back to the player hears them on gravel and not on a carpet.
func _hears() -> void:
	crowd.paths.space = player.get_world_3d().direct_space_state
	var here := player.global_position
	var heard := {}
	for id: String in ["carpet", "asphalt", "gravel"]:
		for z: Node in get_tree().get_nodes_in_group("zombies"):
			z.free()
		var z := ZombieShow.new()
		main.add_child(z)
		z.setup(world, "zombie_man")
		z.stand(here - player.global_basis.z * 9.0, player.rotation.y)
		z.mind._wait = 60.0
		player.footing.on = id
		player.velocity = -player.global_basis.z * Player.WALK_SPEED
		heard[id] = 0
		for _n in 40:
			z.mind.state = ZombieMind.IDLE
			crowd.present = true
			crowd.prey = here
			crowd.eyes = player.eyes()
			crowd.listen(z.mind)
			heard[id] += 1 if z.mind.state == ZombieMind.SEEK else 0
		z.free()
	player.velocity = Vector3.ZERO
	print("FOOTING on the floor: %s" % player.is_on_floor())
	_say("walking 9 m behind one, 40 chances to hear it: %s" % heard, heard.carpet == 0 and heard.asphalt == 0 and heard.gravel > 5)
