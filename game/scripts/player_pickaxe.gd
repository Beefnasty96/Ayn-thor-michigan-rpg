class_name PlayerPickaxe
extends PlayerAxe
## The pickaxe in the player's hands. It digs like the shovel, slower but much deeper, down through rock that no shovel gets into; it breaks
## through the brick and concrete of sewers, bunkers and basements (Breach), from inside and from outside; and it is a weapon.
##   RT / left mouse   dig, or hit a zombie that is in the way      LT / right mouse   hit from overhead

const HITS := {"axe_swing": 105.0, "axe_back": 105.0, "axe_chop": 205.0}      ## joules: it weighs 3.4 kg, and all of that sits behind a point
const ARMS := 2.4                    ## how far from the eyes it reaches into walls and ground, meters
const BITE := 0.60                   ## the ball of earth that comes loose
const IN_ROCK := 0.57                ## ... below where a shovel gets
const WIDER := 0.12                  ## larger in the wall of a hole, as with the shovel
const DEPTH := 0.38
const DIGS := {"axe_swing": 2.4, "axe_back": 2.4, "axe_chop": 2.6}            ## breath, of 100
const DUST := {"brick": Color(0.50, 0.30, 0.22), "concrete": Color(0.60, 0.59, 0.56), "earth": Color(0.27, 0.19, 0.12), "rock": Color(0.44, 0.43, 0.41)}

## Something to tell the player.
signal said(what: String)

var _told := 0.0
var _digging := false                ## waiting for what came loose
var _marks := []                     ## [mark on a wall, where]


func setup(p: Player, b: Bullets) -> void:
	super(p, b)
	b.streamer.digs.changed.connect(_on_changed)
	b.streamer.breach.broken.connect(_on_broken)


func _taken(p: Player) -> void:
	p.pickaxe = self
	force = HITS
	sharp = true
	strains = 1.0
	breath = {"axe_swing": 2.6, "axe_back": 2.6, "axe_chop": 3.8}
	skill = "axe"


func _ids() -> Array:
	return ["pickaxe"]


func _model() -> PackedScene:
	return preload("res://weapons/pickaxe.glb")


func _paint(in_hand: bool) -> ShaderMaterial:
	return paint_of(in_hand)


static func paint_of(in_hand: bool) -> ShaderMaterial:
	var key := "pickaxe in hand" if in_hand else "pickaxe"
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/axe.gdshader")
		m.set_shader_parameter("paint", preload("res://weapons/pickaxe_color.jpg"))
		m.set_shader_parameter("relief", preload("res://weapons/pickaxe_relief.png"))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[key] = m
	return _materials[key]


func _tell(what: String) -> void:
	if _told <= 0.0:
		_told = 1.0
		said.emit(what)


func _process(delta: float) -> void:
	_told = maxf(_told - delta, 0.0)
	super(delta)


func _look() -> Vector3:
	if player.third_person:
		return (player.gun.aim_point() - player.eyes()).normalized()
	return -player.camera.global_basis.z


## A pick comes down from overhead: also with the first trigger, unless somebody is in the way.
func _act(can: bool) -> void:
	if out and can and Input.is_action_pressed("fire") and not Input.is_action_pressed("aim") and not _body_ahead():
		swing("axe_chop")
		_blow(can)
		return
	super(can)


## What PlayerAxe._act() does once a swing is under way.
func _blow(_can: bool) -> void:
	if not swinging():
		return
	var t := _through()
	if not _landed and t >= float(LANDS[_near_hold.move]) - 0.10 and not _sound.playing:
		_sound.stream = GunSound.get_sound("swish")
		_sound.pitch_scale = randf_range(0.78, 0.88)
		_sound.play()
	if not _landed and t >= LANDS[_near_hold.move]:
		_landed = true
		_strike(_near_hold.move)
	elif t >= 0.999:
		_rest(0.1)


func _body_ahead() -> bool:
	var eye := player.eyes()
	var to := eye + _look() * 1.95
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		if not z.dead and not z.passes(eye, to).is_empty():
			var wall := bullets.sight(eye, to, [player.get_rid()])
			return wall.is_empty() or eye.distance_to(wall.position) > eye.distance_to(z.passes(eye, to)[0].enter)
	return false


func _strike(move: String) -> void:
	if move == "axe_chop" and not _body_ahead():
		var eye := player.eyes()
		var look := _look()
		var hit := bullets.sight(eye, eye + look * ARMS, [player.get_rid()])
		if not hit.is_empty() and _pick(hit, look):
			return
	super(move)


## The point meets a wall or the ground. False if it is nothing that a pickaxe gets through.
func _pick(hit: Dictionary, look: Vector3) -> bool:
	if (hit.normal as Vector3).dot(look) > 0.0:
		hit.normal = -hit.normal
	var breach := bullets.streamer.breach
	var wall := breach.wall_of(hit, look)
	if not wall.is_empty():
		_wall(hit, wall, look)
		return true
	var digs := bullets.streamer.digs
	if not (hit.collider as Node).is_in_group("ground") and hit.collider.name != "Collision":
		return false
	var why := digs.refusal_of(hit, true)
	if why != "":
		if hit.collider.name == "Collision" and why == "That is too hard to dig":
			return false                 # a building, a pole: it leaves a mark, as an axe does
		_stopped(hit, "rock", 0.5)
		_tell(why)
		return true
	var n: Vector3 = hit.normal
	var rock := _below(hit.position) > Digs.DEEPEST
	var r := ((IN_ROCK if rock else BITE) + WIDER * smoothstep(0.7, 0.2, n.y)) * pow(_good(), 0.3)
	var back := (n * 1.4 - look).normalized()
	if not digs.dig(hit.position + back * (r - DEPTH), r, false, Digs.PICKAXE):
		_tell("Not here")
		return true
	_wear(2.0 if rock else 1.0)
	_digging = true
	_kick = -0.02
	_near_hold.pause = 0.05
	_far_hold.pause = 0.05
	bullets.noise("knock" if rock else "dig", hit.position, -2.0)
	bullets.puff(hit.position, n, DUST.rock if rock else DUST.earth, 12, 2.2)
	get_tree().call_group("ears", "hear", hit.position, 0.12)
	landed.emit({"wall": true, "dug": true})
	return true


## How far a place is below the untouched ground.
func _below(at: Vector3) -> float:
	var z := bullets.streamer.height_at(bullets.streamer.to_world(at))
	return 0.0 if is_nan(z) else z - at.y


func _wall(hit: Dictionary, wall: Dictionary, look: Vector3) -> void:
	var name := "bricks" if wall.what == "brick" else "concrete"
	_stopped(hit, wall.what, 1.0)
	if wall.why != "":
		_tell(wall.why)
		return
	bullets.puff(hit.position, (hit.normal - look * 0.3).normalized(), Color(DUST[wall.what]).darkened(0.35), 8, 3.4)
	var r := bullets.streamer.breach.strike(wall, clampf(player.able.blow(skill) * _good(), 0.6, 1.8))
	_wear(2.0)
	if r.broke:
		_tell("The %s" % ("bricks give way" if wall.what == "brick" else "concrete gives way"))
	else:
		_marks.append([bullets._hole(hit.position, hit.normal, player.camera.global_basis.x.rotated(look, randf_range(0.0, PI)), 2.6), hit.position])
		_tell("The %s: %s" % [name, "one more blow" if r.left == 1 else "%d more blows" % r.left])


## It bounces back.
func _stopped(hit: Dictionary, what: String, loud: float) -> void:
	_kick = -0.03
	_near_hold.pause = 0.05
	_far_hold.pause = 0.05
	_rest(0.3)
	bullets.noise("knock", hit.position, 0.0)
	bullets.noise("clang", hit.position, -12.0)
	bullets.puff(hit.position, hit.normal, DUST[what], 14, 2.2)
	get_tree().call_group("ears", "hear", hit.position, 0.3 * loud)
	landed.emit({"wall": true})


func _on_broken(at: Vector3) -> void:
	bullets.noise("chop", at, 0.0)
	bullets.noise("dirt", at, 2.0)
	for q in 3:
		bullets.puff(at + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)), Vector3.UP, DUST.brick.lerp(DUST.concrete, q * 0.4), 16, 2.6)
	get_tree().call_group("ears", "hear", at, 0.45)
	for m: Array in _marks:
		if is_instance_valid(m[0]) and at.distance_to(m[1]) < 1.0:
			bullets._holes.erase(m[0])
			m[0].queue_free()
	_marks = _marks.filter(func(m): return is_instance_valid(m[0]) and not m[0].is_queued_for_deletion())


func _on_changed(_at: Vector3, volume: float, added: bool) -> void:
	if not added and _digging and volume < 0.008:
		_tell("Nothing comes loose here: roots, or something is built behind it")
	_digging = false
