class_name ZombieShow
extends Node3D
## The body of a zombie: its moves, as far as its injuries let it, and what blows, bullets, shoves and boots do to it.
## Only a destroyed brain stops it for good. What it wants is up to its ZombieMind; without one (in most automated tests)
## it stands where it is put and goes through its moves.

## [move, seconds]. Which list it follows depends on what still works.
const STANDING := [["idle", 4.4], ["walk", 5.1], ["idle", 2.2], ["attack", 1.5], ["run", 2.9]]
const LIMPING := [["limp", 7.6], ["idle", 2.2], ["attack", 1.5]]
const CRAWLING := [["crawl", 7.2], ["crawl_attack", 1.4], ["crawl", 3.6], ["crawl_attack", 1.4]]
const HELPLESS := [["lie", 6.4]]
const TOUGH := {"zombie_big": 1.35}  ## its joints and bones; the brain is no tougher than any other
const LIE := 600.0                   ## seconds a body stays. With many of them the oldest go sooner (Pockets.MOST).
const DOWN_FOR := [2.4, 4.6]         ## seconds on the ground before it tries to get up
const GET_UP := {"back": 2.1, "front": 1.9}
const SHADOW := 30.0                 ## meters: from here on it has none, and under a roof it never has
const TUMBLE := 1.3                  ## seconds over a sill or a fence

static var _camera: Camera3D         ## looked up once a frame, and with it ...
static var _seen_in := -1
static var _eye := Vector3.ZERO      ## ... where it is, ...
static var _ahead := Vector3.FORWARD  ## ... where it looks to, ...
static var bodies: Object            ## NativeBodies, or null where the library is missing: the twin of _process for the plain ones
static var _wide := 0.0              ## ... and the cosine of the angle from the middle of the picture to its corner (and a body more)

var _shaded := true
var _roofed := false
var _look_up := 0                    ## when it looks again whether there is a roof over it
var actor: Character
var streamer: WorldStreamer
var injuries: Injuries
var dead := false:
	set(v):
		dead = v
		if _plain:
			_wake()
var down := false:                   ## on the ground, for good
	set(v):
		down = v
		if _plain:
			_wake()
var lying := "":                     ## "back" or "front" while it is knocked down. It gets up again.
	set(v):
		lying = v
		if _plain:
			_wake()
var mind: ZombieMind:
	set(v):
		mind = v
		if _plain:
			_wake()
var who := Vector3i(0, 0, -1)        ## which of the residents it was (Residents), z is -1 for nobody in particular
var has: Array = []                  ## what it has on it, once it is dead (Pockets)
var stuck := {}                      ## what sticks out of it: {"it": item, "on": its model}
var pockets: Pockets
var _met := false                    ## has somebody looked whether something sticks out of it?
var _rise := 0.0                     ## seconds until it tries to get up
var _rising := 0.0                   ## seconds until it stands
var _reel := 0.0:                    ## seconds it staggers
	set(v):
		_reel = v
		if _plain:
			_wake()
var _push := Vector3.ZERO:           ## and where to, m/s
	set(v):
		_push = v
		if _plain:
			_wake()
var _over := {}:                     ## going over a sill or a fence, see tumble()
	set(v):
		_over = v
		if _plain:
			_wake()
var _act := -1
var _left := 0.0:
	set(v):
		_left = v
		if _plain:
			_wake()
var _gone := 0.0
var _wounds: Array[Vector4] = []
var _behind := 0.0                   ## seconds that have passed and it hasn't moved yet
var _moves_behind := 0.0             ## and its bones
var _every := 0.0                    ## it moves in steps of so many seconds
var _bones_every := 0.0
var _paced := 0.0                    ## seconds until it looks again how far away it is and whether it is in the picture
var _plain := false                  ## nothing special happens to it: C++ moves it (bodies), not _process. See _hand_over().
var _held := false
var _showed := false                 ## its mind moved it in this frame, and nothing else did
var by_script := false               ## for tests: never C++
var _facing := INF:                  ## the way it turns to, while it goes for somebody
	set(v):
		_facing = v
		if _plain:
			_wake()


func setup(world: WorldStreamer, kind: String) -> void:
	streamer = world
	actor = Character.create(kind)
	add_child(actor)
	actor.set_process(false)             # its bones are moved from here
	_behind = randf() * 0.1
	injuries = Injuries.new(TOUGH.get(kind, 1.0))
	add_to_group("zombies")
	actor.brain = BodyHits.of(actor).brain   # also works the body out now, not at the first shot
	if BoneView.shown:                   # (otherwise when somebody wants to see them)
		BoneView.on(self)
	streamer.origin_shifted.connect(_shift)
	pockets = get_tree().get_first_node_in_group("pockets")
	var crowd: ZombieCrowd = get_tree().get_first_node_in_group("crowd")
	if crowd != null and crowd.live:
		crowd.adopt(self)


func _shift(shift: Vector3) -> void:
	global_position -= shift
	if not _over.is_empty():
		_over.path = (_over.path as Array).map(func(p): return p - shift)
	if mind != null:
		mind.shift(shift)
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
	if mind != null:
		mind.stand()


## Start somewhere in the middle of its moves, so that a crowd doesn't move as one.
func join_in(rng: RandomNumberGenerator) -> void:
	if mind != null:
		actor.moves.seek(rng.randf() * 4.0, true)
		return
	_act = rng.randi() % STANDING.size()
	_left = rng.randf() * float(STANDING[_act][1])
	var move: String = STANDING[_act][0]
	actor.play(move if move in Character.LOOPS else "idle", 0.0)
	actor.moves.seek(rng.randf(), true)


func _process(delta: float) -> void:
	_behind += delta
	if _behind < _every:
		return
	delta = _behind
	_behind = 0.0
	_paced -= delta
	if _paced <= 0.0:
		_pace_itself()
	_showed = false
	_act_on(delta)
	_moves_behind += delta
	if _moves_behind >= _bones_every:
		actor.advance(_moves_behind)
		_moves_behind = 0.0
	if _showed and bodies != null and not (dead or down or by_script) and lying == "" and _reel <= 0.0 and _push == Vector3.ZERO \
			and _over.is_empty() and actor.limp == null and is_inside_tree():
		_hand_over()


## TWIN: native/src/bodies.cpp does what _process does for a zombie that only stands, walks and turns as its mind says, for all
## of them in one go (ZombieBodies calls it). Whatever else happens to it brings it back here: the setters above and _wake().
## Whoever changes _process, _pace_itself or ZombieMind.show changes that too; `--zombies=bodies` compares the two.
func _hand_over() -> void:
	bodies.add(self, actor, actor.moves, [_behind, _every, _moves_behind, _bones_every, _paced, _shaded, _roofed, _look_up])
	_plain = true
	set_process(false)
	mind.tell()


## For C++: its mind took a step since it last moved, so its moves may be others now.
func _body_moves() -> void:
	mind._move_body()


func _wake() -> void:
	if not _plain:
		return
	_plain = false
	var s: Array = bodies.take(self)
	if s.size() == 9:
		_behind = s[0]
		_every = s[1]
		_moves_behind = s[2]
		_bones_every = s[3]
		_paced = s[4]
		_shaded = s[5]
		_roofed = s[6]
		_look_up = s[7]
		if mind != null:
			mind._t = s[8]
	set_process(not _held)


func _exit_tree() -> void:
	_wake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _plain and bodies != null:
		bodies.take(self)


## Where the camera is and what it sees, looked up once a frame for all of them.
static func sight(of: Node) -> void:
	if Engine.get_process_frames() == _seen_in:
		return
	_seen_in = Engine.get_process_frames()
	_camera = of.get_viewport().get_camera_3d()
	if _camera != null:
		_eye = _camera.global_position
		_ahead = -_camera.global_basis.z
		var size := of.get_viewport().get_visible_rect().size
		var corner := atan(tan(deg_to_rad(_camera.fov) * 0.5) * Vector2(size.x / maxf(size.y, 1.0), 1.0).length())
		_wide = cos(minf(corner + 0.08, PI * 0.5))


## For tests: it does nothing by itself but the move it is in.
func hold(on := true) -> void:
	_wake()
	_held = on
	set_process(not on)
	actor.set_process(on)


## Hundreds of them: the farther away, the coarser the steps it moves in, and coarser still where nobody looks. Each step of
## the bones is work for the processor and, to bend the skin, for the graphics chip. Far away it has no shadow either.
func _pace_itself() -> void:
	sight(self)
	if _camera == null:
		return
	var here := global_position
	var to := here + Vector3.UP - _eye
	var d := to.length()
	# (A cone round the picture instead of asking the camera: that works out all its edges anew for each one who asks.)
	var in_view := to.dot(_ahead) > d * _wide
	_paced = (0.2 if in_view else 0.12) + randf() * 0.04      # (who is out of the picture may be in it after a quick turn)
	if d < 8.0:
		_every = 0.0
		_bones_every = 0.0
	elif not in_view:
		_every = 0.0 if d < 14.0 else 0.10 if d < 40.0 else 0.2
		_bones_every = 0.25 if d < 40.0 else 0.5
	else:
		_every = 0.0 if d < 25.0 else 0.03 if d < 50.0 else 0.06
		_bones_every = 0.0 if d < 14.0 else 0.04 if d < 25.0 else 0.07 if d < 50.0 else 0.12 if d < 90.0 else 0.2
	if d >= 14.0 and FramePace.strain > 0.0:         # the frame is full: larger steps out there
		_every = maxf(_every, 0.03) * (1.0 + FramePace.strain)
		_bones_every = maxf(_bones_every, 0.04) * (1.0 + 1.5 * FramePace.strain)
	if d < SHADOW:
		var now := Time.get_ticks_msec()
		if now > _look_up:
			_look_up = now + 700 + randi() % 600
			var q := PhysicsRayQueryParameters3D.create(here + Vector3.UP * 1.9, here + Vector3.UP * 30.0, 1)
			q.hit_back_faces = true
			_roofed = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var shaded := not _roofed and d < (SHADOW if _shaded else SHADOW - 3.0)
	if shaded != _shaded:
		_shaded = shaded
		actor.cast_shadows(shaded)


func _act_on(delta: float) -> void:
	if not _met:
		_met = true
		if pockets != null:
			pockets.stick(self)
	if dead:
		_gone += delta
		if _gone > LIE:
			queue_free()
		return
	if _fallen(delta):
		return
	_left -= delta
	if _facing != INF and absf(angle_difference(rotation.y, _facing)) > 0.0005:
		rotation.y = rotate_toward(rotation.y, _facing, delta * (2.0 if down else 7.0))
	if _left > 0.0:
		return
	_facing = INF
	if mind != null:
		mind.show(delta)
		_showed = true
		return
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


## Is it on the ground, dead or alive?
func low() -> bool:
	return dead or down or lying != ""


## Is its body doing something its mind has no say in: falling, lying, getting up, staggering, grabbing?
func busy() -> bool:
	return dead or lying != "" or _reel > 0.0 or not _over.is_empty() or _left > 0.0


## Falls, lies there, gets up, staggers. False when it is over all that.
func _fallen(delta: float) -> bool:
	if (low() or not _over.is_empty()) and actor.position != Vector3.ZERO:    # (it leaned away from a wall)
		actor.position = actor.position.move_toward(Vector3.ZERO, delta * 1.5)
	if not _over.is_empty():
		_over.t = float(_over.t) + delta / TUMBLE
		var t := clampf(_over.t, 0.0, 1.0)
		var path: Array = _over.path
		var p: Vector3 = (path[0] as Vector3).lerp(path[1], smoothstep(0.0, 0.50, t)) if t < 0.5 else (path[1] as Vector3).lerp(path[2], smoothstep(0.55, 1.0, t))
		var y0: float = path[0].y
		p.y = lerpf(y0, _over.low, smoothstep(0.22, 0.50, t)) if t < 0.55 else lerpf(_over.low, path[2].y, smoothstep(0.55, 0.92, t))
		global_position = p
		if t >= 1.0:
			_over = {}
			_lie("front", randf_range(0.8, 2.2))
		return true
	if _reel > 0.0 or _push != Vector3.ZERO:
		_reel -= delta
		_slide(delta)
		if lying == "":
			if _reel <= 0.0:
				_push = Vector3.ZERO
				_reel = 0.0
				if mind != null:
					mind.stand()
			return true
	if lying == "":
		return false
	if _rising > 0.0:
		_rising -= delta
		if _rising <= 0.0:
			lying = ""
			_act = -1
			_left = 0.0
			if mind != null:
				mind.stand()
		return true
	_rise -= delta
	if not actor.moves.is_playing():
		actor.play("lie_back" if lying == "back" else "lie", 0.25)
	if _rise <= 0.0:
		_rising = GET_UP[lying]
		actor.act("get_up_" + lying, 0.2)
	return true


## Pushed along the ground, as far as there is room.
func _slide(delta: float) -> void:
	var d := _push * delta
	_push *= exp(-delta * 5.0)
	if _push.length() < 0.15:
		_push = Vector3.ZERO
	if d.length() < 0.0005:
		return
	var from := global_position
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.6, from + Vector3.UP * 0.6 + d + d.normalized() * 0.3, 1 | FenceKit.OPEN_LAYER)
	q.hit_back_faces = true
	var space := get_world_3d().direct_space_state
	if not space.intersect_ray(q).is_empty():
		_push = Vector3.ZERO
		return
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + d + Vector3.UP * 0.6, from + d + Vector3.DOWN * 1.5, 1))
	if under.is_empty():
		return
	var y: float = under.position.y
	var s := streamer.surface_at(streamer.to_world(from + d), y + 0.5)
	if not s.is_empty() and absf(float(s[0]) - y) < 0.3:
		y = maxf(y, float(s[0]))
	global_position = Vector3(from.x + d.x, move_toward(from.y, y, delta * 5.0), from.z + d.z)


## Somebody pushes it: `way` is where to, `fast` in m/s. It staggers, or `falls`.
func shoved(way: Vector3, fast: float, falls: bool) -> void:
	if dead or not _over.is_empty():
		return
	way = Vector3(way.x, 0, way.z).normalized()
	_facing = INF
	_push = way * fast
	if low():
		_push *= 0.25
		_rise = maxf(_rise, 0.6)
		return
	var from_behind := way.dot(-global_basis.z) > 0.25
	if falls:
		fall(way, from_behind)
		return
	_left = 0.0
	_act = -1
	_reel = 0.85 if from_behind else 0.8
	actor.act("stumble" if from_behind else "stagger", 0.07)
	if mind != null:
		mind.stand()


## Knocks it off its feet. With `forward` it lands on its face.
func fall(way: Vector3, forward: bool) -> void:
	if low():
		return
	way.y = 0.0
	if way.length() > 0.1:
		var yaw := atan2(-way.x, -way.z) + (0.0 if forward else PI)
		rotation.y = rotate_toward(rotation.y, yaw, 0.7)
	# Room to lie down: not with the head in the wall behind it.
	var back := global_basis.z * (-1.0 if forward else 1.0)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.UP * 0.5 + back * 1.75, 1)
	q.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_push = -back * minf(1.75 - global_position.distance_to(hit.position), 1.0) * 5.0
	_lie("front" if forward else "back", randf_range(DOWN_FOR[0], DOWN_FOR[1]) + 1.0)
	actor.act("fall_down" if forward else "knock_back", 0.08)


func _lie(side: String, seconds: float) -> void:
	lying = side
	_rise = seconds
	_rising = 0.0
	_reel = 0.0
	_left = 0.0
	_act = -1
	_facing = INF


## Hangs over a sill or a fence and falls down behind it: `edge` is on top of it, `feet` on the ground behind.
func tumble(edge: Vector3, feet: Vector3) -> void:
	var way := Vector3(feet.x - edge.x, 0, feet.z - edge.z).normalized()
	rotation.y = atan2(-way.x, -way.z)
	# It comes to lie with its feet clear of the wall, if there is room ahead of it.
	var on := 0.45
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.4, feet + Vector3.UP * 0.4 + way * (on + 1.0), 1)
	q.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		on = clampf(feet.distance_to(hit.position) - 1.0, -0.25, on)
	_over = {"t": 0.0, "low": edge.y - 0.12, "path": [global_position, edge - way * 0.55, feet + way * on]}
	actor.act("tumble", 0.15)


## A boot comes down on it, on the bone nearest to `at`. Returns what blow() returns, or {} if it got away.
func stomped(at: Vector3, joules: float) -> Dictionary:
	if not low():
		return {}
	var best := ""
	var best_d := 0.42
	for bone: String in ["head", "neck_01", "spine_03", "spine_01", "pelvis", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r",
			"thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]:
		var i := actor.skeleton.find_bone(bone)
		if not actor.has_bone(i):
			continue
		var p := middle_of(bone)
		var d := Vector2(p.x - at.x, p.z - at.z).length() - (0.12 if bone == "head" else 0.0)
		if d < best_d:
			best_d = d
			best = bone
	if best == "":
		return {}
	var p := middle_of(best)
	var was_dead := dead
	var did := injuries.strike(actor, best, p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.3, joules)
	for part: Dictionary in passes(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.3).slice(0, 1):
		_mark(part.uv, part.uv_scale, 0.05)
	react(did.destroyed)
	if not dead:
		_rise = maxf(_rise, 1.1)
		if _rising > 0.0:
			_rising = 0.0                # back down
	return {"part": did.part, "damage": did.damage, "destroyed": did.destroyed, "severed": "", "killed": dead and not was_dead, "corpse": was_dead,
		"bone": best, "at": p}


## The middle of what a bone carries, in the world.
func middle_of(bone: String) -> Vector3:
	if bone == "head":
		return actor.bone_place("head") * actor.brain
	var side := bone.right(2) if bone.ends_with("_l") or bone.ends_with("_r") else ""
	var next: String = {"upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf", "calf": "foot", "foot": "ball",
		"neck_01": "head", "spine_03": "neck_01", "spine_01": "spine_02", "pelvis": "spine_01"}[bone.trim_suffix(side) if side != "" else bone]
	return actor.bone_place(bone).origin.lerp(actor.bone_place(next + side).origin, 0.5)


## Goes for somebody within reach who stands at `at`. Returns the seconds until its hands get there.
func lunge(at: Vector3) -> float:
	_facing = atan2(global_position.x - at.x, global_position.z - at.z)
	_act = -1
	if down:
		actor.act("crawl_attack_r" if injuries.arm_works("r") else "crawl_attack_l")
		_left = 1.4
		return 0.71
	actor.act("bite" if mind != null and randf() < 0.4 else "attack", 0.08)
	_left = 1.35
	return 0.63


## Is it still at it? A blow or a shot stops it.
func lunging() -> bool:
	return not dead and _facing != INF and String(actor.moves.assigned_animation) in ["attack", "bite", "crawl_attack_l", "crawl_attack_r"]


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
	var load_: String = part.get("load", Ballistics.COMMON)
	var joules := (Ballistics.energy(speed, load_) - Ballistics.energy(left, load_)) * float(part.get("count", 1))
	var was_dead := dead
	var did := injuries.strike(actor, part.bone, part.enter, part.exit, joules)
	if not injuries.dead() and Injuries.through_head(part.bone, part.enter, part.exit):
		# In the face, below the brain itself: what a bullet does in there reaches it.
		var enough: float = injuries.left["brain"]
		did = {"part": "brain", "damage": enough, "destroyed": injuries.hurt("brain", enough)}
	_mark(part.uv, part.uv_scale, 0.075 if did.destroyed else 0.028 if Guns.LOADS[load_].mm > 4.0 else 0.05)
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
	# Live ones are knocked off their feet by a hard blow now and then.
	if mind != null and not low() and randf() < clampf((joules - 70.0) / 450.0, 0.0, 0.4):
		var way := b - a
		fall(way, way.dot(-global_basis.z) > 0.2)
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
	_wake()
	if destroyed:
		if actor.limp == null and not injuries.limp().is_empty():
			actor.limp = LimpLayer.on(actor)
		if actor.limp != null:
			actor.limp.hang(injuries.limp())
	if dead:
		return
	if injuries.dead():
		dead = true
		_over = {}
		var back := lying == "back" and _rising < 1.2
		actor.act("die_back" if back else "die_down" if down or (lying == "front" and _rising < 1.0) else "die")
		if mind != null:
			mind.gone()
		if pockets != null:
			pockets.fell(self)
	elif not down and not injuries.can_stand():
		down = true
		_act = -1
		_left = 1.5
		_reel = 0.0
		if lying != "":
			_left = 0.3                  # it won't get up any more
			lying = ""
			_rising = 0.0
			if mind != null:
				mind.stand()
			return
		actor.act("fall_down")
	elif lying != "":
		if _rising <= 0.0:
			actor.act("jolt_" + lying, 0.05)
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
