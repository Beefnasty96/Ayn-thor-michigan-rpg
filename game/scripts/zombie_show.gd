class_name ZombieShow
extends Node3D
## A zombie to shoot at: stands where it is put and goes through its moves, as far as its injuries let it. Only a
## destroyed brain stops it for good. It doesn't hunt yet, but it goes for whoever comes within reach (ZombieGrabs).

## [move, seconds]. Which list it follows depends on what still works.
const STANDING := [["idle", 4.4], ["walk", 5.1], ["idle", 2.2], ["attack", 1.5], ["run", 2.9]]
const LIMPING := [["limp", 7.6], ["idle", 2.2], ["attack", 1.5]]
const CRAWLING := [["crawl", 7.2], ["crawl_attack", 1.4], ["crawl", 3.6], ["crawl_attack", 1.4]]
const HELPLESS := [["lie", 6.4]]
const TOUGH := {"zombie_big": 1.35}  ## its joints and bones; the brain is no tougher than any other
const LIE := 45.0                    ## seconds a body stays

var actor: Character
var streamer: WorldStreamer
var injuries: Injuries
var dead := false
var down := false                    ## on the ground, for good
var _act := -1
var _left := 0.0
var _gone := 0.0
var _wounds: Array[Vector4] = []
var _facing := INF                   ## the way it turns to, while it goes for somebody


func setup(world: WorldStreamer, kind: String) -> void:
	streamer = world
	actor = Character.create(kind)
	add_child(actor)
	injuries = Injuries.new(TOUGH.get(kind, 1.0))
	add_to_group("zombies")
	actor.brain = BodyHits.of(actor).brain   # also works the body out now, not at the first shot
	BoneView.on(self)
	streamer.origin_shifted.connect(_shift)


func _shift(shift: Vector3) -> void:
	global_position -= shift
	if actor.limp != null:
		actor.limp.shift(shift)


func stand(at: Vector3, yaw: float) -> void:
	var s := streamer.surface_at(streamer.to_world(at), at.y + 1.0)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at.y = hit.position.y            # a floor or the ground
	if not s.is_empty() and absf(float(s[0]) - at.y) < 0.3:
		at.y = maxf(at.y, float(s[0]))   # the road drawn just above it
	global_position = at
	rotation.y = yaw


## Start somewhere in the middle of its moves, so that a crowd doesn't move as one.
func join_in(rng: RandomNumberGenerator) -> void:
	_act = rng.randi() % STANDING.size()
	_left = rng.randf() * float(STANDING[_act][1])
	var move: String = STANDING[_act][0]
	actor.play(move if move in Character.LOOPS else "idle", 0.0)
	actor.moves.seek(rng.randf(), true)


func _process(delta: float) -> void:
	if dead:
		_gone += delta
		if _gone > LIE:
			queue_free()
		return
	_left -= delta
	if _facing != INF:
		rotation.y = rotate_toward(rotation.y, _facing, delta * (2.0 if down else 7.0))
	if _left > 0.0:
		return
	_facing = INF
	var acts := _acts()
	_act = (_act + 1) % acts.size()
	_left = acts[_act][1]
	var move: String = acts[_act][0]
	if move == "limp":
		move = "limp_l" if not injuries.works("ankle", "l") else "limp_r"
	elif move == "crawl_attack":
		move = "crawl_attack_r" if injuries.arm_works("r") else "crawl_attack_l"
	if move in Character.LOOPS:
		actor.play(move, 0.3)
	else:
		actor.act(move)


## Goes for somebody within reach who stands at `at`. Returns the seconds until its hands get there.
func lunge(at: Vector3) -> float:
	_facing = atan2(global_position.x - at.x, global_position.z - at.z)
	_act = -1
	if down:
		actor.act("crawl_attack_r" if injuries.arm_works("r") else "crawl_attack_l")
		_left = 1.4
		return 0.71
	actor.act("attack", 0.08)
	_left = 1.35
	return 0.63


## Is it still at it? A blow or a shot stops it.
func lunging() -> bool:
	return not dead and _facing != INF and String(actor.moves.assigned_animation) in ["attack", "crawl_attack_l", "crawl_attack_r"]


## The stretches of this body a bullet flying from a to b goes through.
func passes(a: Vector3, b: Vector3) -> Array:
	var mid := global_position + Vector3.UP * 0.9
	if Geometry3D.get_closest_point_to_segment(mid, a, b).distance_to(mid) > 2.2:
		return []
	return BodyHits.of(actor).trace(actor, a, b)


func _acts() -> Array:
	if down:
		return CRAWLING if injuries.arm_works("l") or injuries.arm_works("r") else HELPLESS
	return STANDING if injuries.works("ankle", "l") and injuries.works("ankle", "r") else LIMPING


## A bullet went through: `part` is from passes(), and the speeds are before and after. Returns what it did.
func shot(part: Dictionary, speed: float, left: float) -> Dictionary:
	var joules := Ballistics.energy(speed) - Ballistics.energy(left)
	var was_dead := dead
	var did := injuries.strike(actor, part.bone, part.enter, part.exit, joules)
	if not injuries.dead() and Injuries.through_head(part.bone, part.enter, part.exit):
		# In the face, below the brain itself: what a bullet does in there reaches it.
		var enough: float = injuries.left["brain"]
		did = {"part": "brain", "damage": enough, "destroyed": injuries.hurt("brain", enough)}
	_mark(part.uv, part.uv_scale, 0.075 if did.destroyed else 0.028)
	if left > 0.0:
		_mark(part.uv_out, part.uv_scale, 0.09 if did.destroyed else 0.04)
	react(did.destroyed)
	return {"kind": actor.kind, "flesh": part.part, "part": did.part, "damage": did.damage, "destroyed": did.destroyed,
		"left": injuries.left[did.part] if did.part != "" else 0.0, "killed": dead and not was_dead, "corpse": was_dead,
		"speed": speed, "speed_out": left, "joules": joules}


## A melee weapon swings through from a to b (points in the world, a on the side it comes from). `joules` is how hard:
## a good swing has about 100. A sharp edge cuts limbs off where it hits them, a blunt one only breaks what is inside.
## Returns {} for a miss, or what it did: {part, damage, destroyed, severed (the bone it cut through, or ""), killed}.
func blow(a: Vector3, b: Vector3, joules: float, sharp: bool) -> Dictionary:
	var all := passes(a, b)
	if all.is_empty():
		return {}
	var hit: Dictionary = all[0]
	var was_dead := dead
	var ends_at: Vector3 = hit.exit
	if not sharp and BodyHits.part_of(hit.bone) == "head":
		ends_at = hit.enter - hit.normal * 0.2       # a blunt blow to the skull is felt straight behind where it lands
	var did := injuries.strike(actor, hit.bone, hit.enter, ends_at, joules)
	_mark(hit.uv, hit.uv_scale, 0.07 if sharp else 0.04)
	var off := ""
	if sharp:
		var bone: String = hit.bone
		var part_of := BodyHits.part_of(bone)
		var side := bone.right(2)
		if part_of == "hand":
			bone = "hand" + side
		elif part_of == "foot":
			bone = "foot" + side
		elif part_of in ["head", "torso"] and did.part != "brain":
			# Under the chin and just above the collar the edge goes on into the neck.
			var low := actor.bone_place("neck_01").origin
			var high := actor.bone_place("head").origin
			var ends := Geometry3D.get_closest_points_between_segments(hit.enter, hit.enter + (b - a).normalized() * 0.16, low, high)
			var through := ends[0].distance_to(ends[1]) < 0.045 and ends[1].distance_to(low) > 0.1 * low.distance_to(high)
			# They hunch: from the front the jaw covers the neck, and a long edge takes both.
			var jaw: bool = part_of == "head" and (hit.enter as Vector3).distance_to(low.lerp(high, 0.5)) < 0.22 * actor.tall()
			if through or jaw:
				bone = "neck_01"
		if injuries.chop(bone, joules):
			off = _sever(bone, hit.enter.lerp(hit.exit, 0.5), (b - a).normalized())
	react(did.destroyed or off != "")
	return {"part": did.part, "damage": did.damage, "destroyed": did.destroyed, "severed": off, "killed": dead and not was_dead, "corpse": was_dead}


## Takes a limb off across the bone, as near to `at` as makes sense.
func _sever(bone: String, at: Vector3, way: Vector3) -> String:
	var side := bone.right(2) if bone != "neck_01" else ""
	var next: String = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot", "neck_01": "head"}.get(bone.trim_suffix(side), "")
	var along := 0.5
	if next == "":                       # hands and feet come off just above the joint
		bone = ("lowerarm" if bone.begins_with("hand") else "calf") + side
		next = ("hand" if bone.begins_with("lowerarm") else "foot")
		along = 0.92
	elif side != "":
		var p := actor.bone_place(bone).origin
		var q := actor.bone_place(next + side).origin
		along = clampf((at - p).dot(q - p) / (q - p).length_squared(), 0.3 if bone.begins_with("thigh") else 0.2, 0.92)
	var piece := LimbCut.cut(actor, bone, next + side, along)
	injuries.sever(bone)
	SeveredLimb.drop(get_parent(), streamer, piece, way * 1.6, 0.075 if side == "" else 0.045)
	var fx: Bullets = get_tree().get_first_node_in_group("effects")
	if fx != null:
		fx.puff(piece.at, Vector3.UP, Color(0.30, 0.02, 0.02), 22, 2.2)
		fx.puff(piece.at, way, Color(0.30, 0.02, 0.02), 16, 3.0)
	return bone


## Show what changed in `injuries`: call it after hurting any part.
func react(destroyed: bool) -> void:
	if destroyed:
		if actor.limp == null and not injuries.limp().is_empty():
			actor.limp = LimpLayer.on(actor)
		if actor.limp != null:
			actor.limp.hang(injuries.limp())
	if dead:
		return
	if injuries.dead():
		dead = true
		actor.act("die_down" if down else "die")
	elif not down and not injuries.can_stand():
		down = true
		_act = -1
		_left = 1.5
		actor.act("fall_down")
	elif destroyed:
		_act = -1                        # it may have to move another way now
		_left = 0.55 if not down else 0.0
		if not down:
			actor.act("hit", 0.06)
	elif not down:
		actor.act("hit", 0.06)
		_left = 0.55


## A hole and a stain on the skin.
func _mark(uv: Vector2, uv_scale: float, size: float) -> void:
	_wounds.append(Vector4(uv.x, uv.y, clampf(uv_scale, 0.15, 1.5), size))
	if _wounds.size() > 12:
		_wounds.pop_front()
	actor.show_wounds(_wounds)
