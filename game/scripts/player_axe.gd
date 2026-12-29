class_name PlayerAxe
extends Node3D
## The fire axe in the player's hands: swinging it, what it hits, and how it looks in first and third person.
## What a blow does to a body is worked out in ZombieShow.blow(). The shovel (player_shovel.gd) builds on this.
##   RT / left mouse   swing, and hold to keep swinging      LT / right mouse   overhead chop

const HEAD := Vector3(0, 0.415, -0.15)         ## the middle of the edge, from the right hand's place on the handle
## Joules. The axe weighs 2.7 kg; a swing across brings its head to about 9 m/s, one from overhead to 12.
const FORCE := {"axe_swing": 110.0, "axe_back": 110.0, "axe_chop": 195.0}
const LANDS := {"axe_swing": 0.46, "axe_back": 0.42, "axe_chop": 0.52}   ## how far through the move, as in moves.py
const NEXT := {"axe_swing": 0.72, "axe_back": 0.70, "axe_chop": 0.80}    ## when another may follow
const BREATH := {"axe_swing": 2.2, "axe_back": 2.2, "axe_chop": 3.4}      ## what each costs, of 100
const REACH := 1.75                  ## from the eyes, meters
const STOOP := 0.45                  ## and this much more when striking at the ground
## Which muscles a blow takes, and how much: see Player.strain().
const MUSCLES := {"upper_arm_l": 0.9, "upper_arm_r": 1.0, "forearm_l": 0.8, "forearm_r": 0.9, "chest": 0.25}
const CHOPS := {"upper_arm_l": 1.4, "upper_arm_r": 1.5, "forearm_l": 1.1, "forearm_r": 1.2, "chest": 0.8, "belly": 0.4}
const EYES := Vector3(0, 0.13, 0.02) ## from between the shoulders, right, up and back, for someone 1.75 m tall

## What the last blow did: ZombieShow.blow()'s report with the "skill" it took, or {"wall": true}.
signal landed(report: Dictionary)

var ready_move := "axe_ready"
var force := FORCE
var breath := BREATH
var skill := "axe"                   ## the one it takes, see Skills
var shove := "axe_shove"             ## the move that pushes a zombie away with it
var strains := 0.85                  ## what a blow takes out of the muscles
var sharp := true                    ## it cuts
var player: Player
var bullets: Bullets                 ## for puffs, noises and marks
var out := false                     ## in the hands
var blood := 0.0
var arms: Character                  ## first person
var _near: MeshInstance3D
var _far: MeshInstance3D             ## in third person
var _near_hold: HoldLayer
var _far_hold: HoldLayer
var _eyes := Vector3.ZERO            ## in the arms' own space
var _raise := 0.0
var _landed := true
var _pushing := false
var _time := 0.0
var _step := 0.0
var _kick := 0.0
var _sound: AudioStreamPlayer
static var _materials := {}


func setup(p: Player, b: Bullets) -> void:
	player = p
	bullets = b
	_taken(p)
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -8.0
	add_child(_sound)
	dress()


func _taken(p: Player) -> void:
	p.axe = self


static func material(in_hand: bool) -> ShaderMaterial:
	if not _materials.has(in_hand):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/axe.gdshader")
		m.set_shader_parameter("paint", preload("res://weapons/fire_axe_color.jpg"))
		m.set_shader_parameter("relief", preload("res://weapons/fire_axe_relief.png"))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[in_hand] = m
	return _materials[in_hand]


func _model() -> PackedScene:
	return preload("res://weapons/fire_axe.glb")


func _paint(in_hand: bool) -> ShaderMaterial:
	return material(in_hand)


## The axe in this character's hands. It hangs on the bone that is the magazine of the pistol: that one can move
## in the right hand, as an axe does during a swing.
func _give(c: Character, in_hand: bool) -> MeshInstance3D:
	var a := BoneAttachment3D.new()
	a.bone_name = "magazine"
	c.skeleton.add_child(a)
	var scene: Node = _model().instantiate()
	var g := MeshInstance3D.new()
	g.mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	g.material_override = _paint(in_hand)
	if in_hand:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.extra_cull_margin = 4.0
	a.add_child(g)
	return g


## Get the arms and the body to hold the axe, again after the player changed bodies.
func dress() -> void:
	if arms != null:
		arms.queue_free()
	arms = Character.create(player.body.kind, player.body.outfit)
	arms.only_arms()
	add_child(arms)
	arms.top_level = true
	arms.visible = false
	_near_hold = HoldLayer.on(arms)
	_near_hold.weight = 1.0
	_near_hold.hold(ready_move)
	_near = _give(arms, true)
	var in_arms := arms.global_transform.affine_inverse() * arms.skeleton.global_transform
	_eyes = in_arms * _near_hold.place_in(ready_move, "upperarm_l").origin.lerp(_near_hold.place_in(ready_move, "upperarm_r").origin, 0.5) + EYES * arms.tall()
	_far_hold = HoldLayer.on(player.body)
	_far_hold.hold(ready_move)
	_far = _give(player.body, false)
	_far.visible = false
	_landed = true


func usable() -> bool:
	return player.vehicle == null and player.hauling == null and not player.flying and not player.climbing() and not player.placing


func swinging() -> bool:
	return _near_hold.move != ready_move


## Take it out or put it away.
func put(in_hands: bool) -> void:
	out = in_hands
	if not out:
		_rest(0.2)


func _rest(over: float) -> void:
	_landed = true
	_near_hold.hold(ready_move, over)
	_far_hold.hold(ready_move, over)
	_pace(1.0)


func _pace(rate: float) -> void:
	_near_hold.rate = rate
	_far_hold.rate = rate


## Pushes with it, see PlayerHands.
func push(rate: float) -> void:
	_landed = true
	_pushing = true
	_near_hold.hold(shove, 0.07, true)
	_far_hold.hold(shove, 0.07, true)
	_pace(rate)


## Pays for a move with breath, and makes it as fast as the player can.
func _effort(cost: float, rate: float) -> void:
	_pace(rate)
	player.exert(cost, cost * 6.0, cost * 5.0)


## Start a swing: "axe_swing" from the right, "axe_back" from the left or "axe_chop" from overhead.
func swing(move: String) -> bool:
	if not out or not usable() or _pushing or _raise < 0.9 or (swinging() and _through() < NEXT[_near_hold.move]):
		return false
	_landed = false
	var over := 0.16 if swinging() else 0.08
	_near_hold.hold(move, over, true)
	_far_hold.hold(move, over, true)
	_effort(breath[move] * player.able.swing_cost(skill), player.able.swing_rate(skill))
	player.strain(strains, CHOPS if move == "axe_chop" else MUSCLES, skill)
	return true


func _through() -> float:
	return _near_hold.time / _near_hold.length()


func _process(delta: float) -> void:
	_time += delta
	var can := usable()
	_raise = move_toward(_raise, 1.0 if out and can else 0.0, delta * 4.5)
	if _pushing:
		if not out or not can or _through() >= 0.999:
			_pushing = false
			_rest(0.12)
	else:
		_act(can)
	if blood > 0.0 and player.swimming():
		blood = maxf(blood - delta * 0.5, 0.0)
		_paint_blood()
	_show(can, delta)


## The triggers, and the moment a blow lands.
func _act(can: bool) -> void:
	if out and can:
		var chop := Input.is_action_pressed("aim")
		if chop or Input.is_action_pressed("fire"):
			swing("axe_chop" if chop else ("axe_back" if _near_hold.move == "axe_swing" else "axe_swing"))
	elif swinging():
		_rest(0.2)
	if swinging():
		var t := _through()
		if not _landed and t >= float(LANDS[_near_hold.move]) - 0.10 and not _sound.playing:
			_sound.stream = GunSound.get_sound("swish")
			_sound.pitch_scale = randf_range(0.92, 1.08) * (0.85 if _near_hold.move == "axe_chop" else 1.0)
			_sound.play()
		if not _landed and t >= LANDS[_near_hold.move]:
			_landed = true
			_strike(_near_hold.move)
		elif t >= 0.999:
			_rest(0.1)


func _show(can: bool, delta: float) -> void:
	# First person.
	arms.visible = can and not player.third_person and _raise > 0.02
	if arms.visible:
		var moving := Vector2(player.velocity.x, player.velocity.z).length() if player.is_on_floor() else 0.0
		_step += moving * delta * 1.9
		var bob := clampf(moving / Player.SPRINT_SPEED, 0.0, 1.0) * (0.3 if swinging() else 1.0)
		var up := smoothstep(0.0, 1.0, _raise)
		var at := Vector3(sin(_step) * 0.014, -absf(cos(_step)) * 0.018 - 0.7 * (1.0 - up), 0) + Vector3(sin(_time * 0.9), sin(_time * 1.3), 0) * 0.003
		var turn := Vector3(-0.5 * (1.0 - up), 0, sin(_step) * 0.02 * bob)
		at.x *= bob
		arms.global_transform = player.camera.global_transform * Transform3D(Basis.from_euler(turn), at) * Transform3D(Basis.IDENTITY, -_eyes)
	if out:
		_kick = lerpf(_kick, 0.0, 1.0 - exp(-delta * 12.0))
		player.view_kick = _kick

	# Third person.
	_far.visible = out and not player.ladder_hands()
	_far_hold.weight = move_toward(_far_hold.weight, 1.0 if out and can else 0.0, delta * 6.0)
	_far_hold.pitch = lerpf(_far_hold.pitch, player.look_pitch() * 0.7 if swinging() else 0.0, 1.0 - exp(-delta * 12.0))


## The edge arrives. It goes where the crosshair is, or to whatever is nearest to that in the way of the swing.
## Which things these hands hold: the best of them that the player carries.
func _ids() -> Array:
	return ["fire_axe"]


## How well it works, and one blow, scoop or push more for it.
func _good() -> float:
	return Stars.good(player.tool(_ids()))


func _wear(times := 1.0) -> void:
	var it := player.tool(_ids())
	var before := Stars.worn_out(it) if not it.is_empty() else true
	Stars.use(it, times)
	if not before and Stars.worn_out(it):
		player.said.emit("Your %s is worn out." % Items.low(Items.title(it)))


func _strike(move: String) -> void:
	var cam := player.camera.global_basis
	var eye := player.eyes()
	var look := -cam.z
	if player.third_person:
		look = (player.gun.aim_point() - eye).normalized()
	var side: Vector3 = {"axe_swing": -cam.x - cam.y * 0.25, "axe_back": cam.x - cam.y * 0.2, "axe_chop": -cam.y}[move].normalized()
	var reach := REACH + STOOP * clampf(-look.y * 1.4, 0.0, 1.0)
	var across := look.cross(side).normalized()
	for off: Vector2 in [Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -7), Vector2(0, 7), Vector2(-13, 0), Vector2(13, 0), Vector2(-21, 0), Vector2(21, 0)]:
		var way := look.rotated(across, deg_to_rad(off.x)).rotated(side, deg_to_rad(off.y))
		if _hit_body(eye, way, side, reach, force[move] * player.able.blow(skill) * _good() * randf_range(0.93, 1.07), sharp):
			_wear()
			return
	var wall := bullets.sight(eye, eye + look * reach, [player.get_rid()])
	var pane: Dictionary = {} if wall.is_empty() else bullets.streamer.openings.pane_at(wall.position)
	if not pane.is_empty():
		# Through the glass, and on.
		bullets.smash(pane.window, wall.position, look * 3.0)
		_kick = -0.012
		landed.emit({"wall": true, "glass": true})
	elif not wall.is_empty():
		bullets.chop_mark(wall, side, look * force[move] * 0.2)
		_wear()
		get_tree().call_group("ears", "hear", wall.position, 0.2)
		_kick = -0.02
		_near_hold.pause = 0.05
		_far_hold.pause = 0.05
		_rest(0.35)                      # it bounces back
		landed.emit({"wall": true})
	elif move == "axe_chop":
		_kick = -0.012


func _hit_body(eye: Vector3, way: Vector3, side: Vector3, reach: float, joules: float, cuts := true) -> bool:
	var to := eye + way * reach
	var wall := bullets.sight(eye, to, [player.get_rid()])
	if not wall.is_empty():
		to = wall.position
	var who: Node = null
	var where := {}
	var at := to
	for z: Node in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("wildlife"):
		for part in z.passes(eye, to):
			if eye.distance_to(part.enter) < eye.distance_to(at) or who == null:
				who = z
				where = part
				at = part.enter
	if who == null:
		return false
	# The edge comes in from the side it is swung from, and from the front.
	var p := at + way * 0.02
	var edge := (side * 0.75 + way * 0.65).normalized()
	var report: Dictionary = who.strike(where, joules, cuts) if who is Wildlife else who.blow(p - edge * 0.12, p + edge * 0.45, joules, cuts)
	if report.is_empty() and who is ZombieShow:
		report = who.blow(eye, p + way * 0.4, joules, cuts)
	if report.is_empty():
		return false
	bullets.puff(at, -way + side * 0.5, Color(0.30, 0.02, 0.02), 14, 2.0)
	bullets.noise("chop" if cuts else "clang", at, 0.0)
	blood = minf(blood + 0.2, 1.0)
	_paint_blood()
	_kick = -0.025
	_near_hold.pause = 0.07              # it bites
	_far_hold.pause = 0.07
	report["skill"] = skill
	landed.emit(report)
	return true


func _paint_blood() -> void:
	for m in [true, false]:
		_paint(m).set_shader_parameter("blood", blood)
