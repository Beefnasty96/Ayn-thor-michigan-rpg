extends SceneTree
## What hits do to bodies (body_hits.gd, injuries.gd, zombie_show.gd), how arms hold things (hold_layer.gd) and how the player's clothes are sewn (wardrobe.gd),
## for the Unity game to do the same: fight.bytes, JSON packed with gzip. Places are as there: z turned around.

class Dummy extends ZombieShow:
	var cut_off := []
	func _sever(bone: String, at: Vector3, _way: Vector3) -> String:
		var side := bone.right(2) if bone != "neck_01" else ""
		var next: String = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot", "neck_01": "head"}.get(bone.trim_suffix(side), "")
		var along := 0.5
		if next == "":
			bone = ("lowerarm" if bone.begins_with("hand") else "calf") + side
			next = ("hand" if bone.begins_with("lowerarm") else "foot")
			along = 0.92
		elif side != "":
			var p := actor.bone_place(bone).origin
			var q := actor.bone_place(next + side).origin
			along = clampf((at - p).dot(q - p) / (q - p).length_squared(), 0.3 if bone.begins_with("thigh") else 0.2, 0.92)
		var piece := LimbCut.cut(actor, bone, next + side, along)
		injuries.sever(bone)
		cut_off = [bone, along, _v(piece.at), _v(piece.tip)]
		return bone
	func react(_destroyed: bool) -> void:
		dead = injuries.dead()
	static func _v(p: Vector3) -> Array:
		return [p.x, p.y, -p.z]


func _init() -> void:
	process_frame.connect(_work, CONNECT_ONE_SHOT)


func _v(p: Vector3) -> Array:
	return [p.x, p.y, -p.z]


func _pose(c: Character, move: String, frame: int) -> void:
	c.moves.stop()
	c.moves.play(move, 0.0)
	c.moves.seek(minf(frame / 30.0, c.moves.get_animation(move).length), true)
	c.moves.advance(0.0)


func _some(c: Character, rng: RandomNumberGenerator, low: bool) -> Array:
	# A line through or near some bone.
	var sk := c.skeleton
	var b := rng.randi() % sk.get_bone_count()
	var p := (sk.global_transform * sk.get_bone_global_pose(b)).origin + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.09, 0.14), rng.randf_range(-0.09, 0.09))
	var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5) - (0.8 if low else 0.0), rng.randf_range(-1, 1)).normalized()
	return [p - way * 1.1, p + way * 0.9]


func _work() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270102
	var all := {"traces": [], "blows": [], "stomps": [], "shots": [], "holds": [], "sewn": [], "brain": {}}
	for kind: String in Character.ZOMBIES:
		var c := Character.create(kind, {})
		root.add_child(c)
		c.set_process(false)
		all.brain[kind] = _v(c.skeleton.global_transform * c.skeleton.get_bone_global_rest(c.skeleton.find_bone("head")) * BodyHits.of(c).brain)
		for pose: Array in [["idle", 0], ["walk", 12], ["hunt", 7], ["lurch", 20], ["attack", 14], ["crawl", 30], ["lie_back", 40], ["lie", 50], ["stagger", 9], ["run", 5]]:
			_pose(c, pose[0], pose[1])
			for q in 14:
				var l := _some(c, rng, pose[0] in ["crawl", "lie_back", "lie"])
				var hits := []
				for h: Dictionary in BodyHits.of(c).trace(c, l[0], l[1]):
					hits.append({"in": _v(h.enter), "out": _v(h.exit), "n": _v(h.normal), "bone": h.bone, "part": h.part, "uv": [h.uv.x, h.uv.y], "uv2": [h.uv_out.x, h.uv_out.y], "scale": h.uv_scale})
				all.traces.append({"kind": kind, "move": pose[0], "frame": pose[1], "a": _v(l[0]), "b": _v(l[1]), "hits": hits})
		c.queue_free()
		# Blows one after the other until it is down.
		for life in 16:
			var z := Dummy.new()
			root.add_child(z)
			z.set_process(false)
			z.actor = Character.create(kind, {})
			z.add_child(z.actor)
			z.actor.set_process(false)
			z.actor.brain = BodyHits.of(z.actor).brain
			z.injuries = Injuries.new(ZombieShow.TOUGH.get(kind, 1.0))
			z.down = life % 4 == 3
			var steps := []
			for n in 26:
				var poses: Array = [["crawl", 54], ["lie_back", 84], ["lie", 96]] if z.down else [["idle", 130], ["walk", 50], ["hunt", 26], ["attack", 37]]
				var pose: Array = poses[rng.randi() % poses.size()]
				var f := rng.randi() % int(pose[1])
				_pose(z.actor, pose[0], f)
				var s := {"move": pose[0], "frame": f}
				var r := {}
				var joules := rng.randf_range(20.0, 210.0)
				z.cut_off = []
				if z.down and n % 3 == 2:
					var b := rng.randi() % z.actor.skeleton.get_bone_count()
					var at := z.actor.bone_place(z.actor.skeleton.get_bone_name(b)).origin + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
					joules = rng.randf_range(15.0, 70.0)
					s.merge({"do": "stomp", "a": _v(at), "joules": joules})
					r = z.stomped(at, joules)
				elif n % 5 == 4:
					var l := _some(z.actor, rng, z.down)
					var parts := z.passes(l[0], l[1])
					var load_: String = Guns.LOADS.keys()[rng.randi() % Guns.LOADS.size()]
					var fast := rng.randf_range(120.0, 900.0)
					var slow := fast * rng.randf_range(0.0, 0.9) if rng.randf() < 0.6 else 0.0
					s.merge({"do": "shot", "a": _v(l[0]), "b": _v(l[1]), "load": load_, "speed": fast, "left": slow})
					if not parts.is_empty():
						parts[0]["load"] = load_
						r = z.shot(parts[0], fast, slow)
				else:
					var l := _some(z.actor, rng, z.down)
					var sharp := rng.randf() < 0.6
					s.merge({"do": "blow", "a": _v(l[0]), "b": _v(l[1]), "joules": joules, "sharp": sharp})
					r = z.blow(l[0], l[1], joules, sharp)
				if not r.is_empty():
					s["r"] = {"part": r.part, "damage": r.damage, "destroyed": r.destroyed, "killed": r.killed, "severed": r.get("severed", ""), "bone": r.get("bone", ""), "joules": r.get("joules", 0.0)}
				if not z.cut_off.is_empty():
					s["cut"] = z.cut_off
				s["left_now"] = z.injuries.left.duplicate()
				s["limp"] = z.injuries.limp()
				s["stands"] = z.injuries.can_stand()
				s["arms"] = [z.injuries.arm_works("l"), z.injuries.arm_works("r")]
				s["wounds"] = z._wounds.map(func(w): return [w.x, w.y, w.z, w.w])
				steps.append(s)
				if z.dead:
					break
			all.blows.append({"kind": kind, "down": z.down, "steps": steps})
			z.queue_free()
	_holds(all.holds)
	_sewn(all.sewn, rng)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("fight.bytes"), FileAccess.WRITE)
	f.store_buffer(JSON.stringify(all, "", true, true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	print("GOLDEN fight ok: %d traces, %d lives, %d holds, %d sewn, %d bytes" % [all.traces.size(), all.blows.size(), all.holds.size(), all.sewn.size(), f.get_length()])
	f.close()
	quit()


## Arms over legs: where the bones are after some moves of both.
func _holds(to: Array) -> void:
	for kind: String in Character.PEOPLE:
		var c := Character.create(kind)
		root.add_child(c)
		var l := HoldLayer.on(c)
		l.set_process(false)
		for job: Array in [["idle", 10, "axe_ready", "axe_swing", 1.0, 0.0], ["walk", 8, "axe_swing", "axe_back", 1.0, 0.4], ["run", 11, "axe_ready", "axe_chop", 1.0, -0.5], ["idle", 60, "shovel_ready", "shovel_hit", 0.5, 0.0],
				["walk", 22, "shove", "struck", 1.0, 0.2], ["sneak", 5, "axe_ready", "axe_shove", 1.0, 0.0], ["run", 3, "axe_chop", "axe_ready", 1.0, 0.0]]:
			l.move = ""
			l._now = {}
			l._was = {}
			l.pitch = job[5]
			l.weight = job[4]
			var spots := []
			for part in 2:
				l.hold(job[2 + part], 0.2, true)
				for step: float in [0.0, 1.0 / 15.0, 1.0 / 15.0, 7.0 / 30.0, 0.5]:
					if step > 0.0:
						l._process(step)
					_pose(c, job[0], job[1])
					l._process_modification_with_delta(step)
					var at := []
					for b: String in ["head", "hand_l", "hand_r", "middle_03_r", "magazine", "foot_l", "lowerarm_l"]:
						at.append(_v((c.skeleton.global_transform * c.skeleton.get_bone_global_pose(c.skeleton.find_bone(b))).origin))
					var m := c.skeleton.global_transform * c.skeleton.get_bone_global_pose(c.skeleton.find_bone("magazine"))
					at.append(_v(m * Vector3(0.1, 0.415, -0.15)))
					spots.append([step, at])
			to.append({"kind": kind, "legs": job[0], "frame": job[1], "first": job[2], "then": job[3], "weight": job[4], "pitch": job[5], "at": spots, "eyes": _v(c.skeleton.global_transform * l.place_in(job[2], "upperarm_l").origin)})
		c.queue_free()


func _sewn(to: Array, rng: RandomNumberGenerator) -> void:
	var jobs := []
	for kind: String in Character.PEOPLE:
		jobs.append([kind, Wardrobe.START[kind]])
		for q in 12:
			jobs.append([kind, Wardrobe.random_outfit(kind, rng)])
	for j: Array in jobs:
		var m := Wardrobe._sew(j[0], j[1], 0.0, 0)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var sum := Vector3.ZERO
		var area := 0.0
		var layers := {}
		for t in range(0, index.size(), 3):
			var p := v[index[t]]
			var q := v[index[t + 1]]
			var r := v[index[t + 2]]
			var w := (q - p).cross(r - p).length() * 0.5
			area += w
			sum += (p + q + r) / 3.0 * w
			var co := color[index[t]]
			var l := "%d %d %d" % [roundi(co.r * 255.0) + (roundi(co.g * 255.0) & 15) * 256, (roundi(co.g * 255.0) >> 4) & 1, roundi(co.a * 255.0)]
			layers[l] = layers.get(l, 0) + 1
		var u := 0.0
		for i in index:
			u += uv2[i].x + 2.0 * uv2[i].y
		to.append({"kind": j[0], "outfit": j[1], "tris": index.size() / 3, "area": area, "middle": [-sum.x / area, sum.y / area, sum.z / area], "layers": layers, "uv": u})
