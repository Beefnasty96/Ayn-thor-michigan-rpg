class_name PlayerShovel
extends PlayerAxe
## The shovel in the player's hands: digging holes and tunnels, putting the dirt back, and hitting zombies with the
## flat of it. The ground itself is in digs.gd.
##   RT / left mouse   dig, or hit a zombie that is in the way      LT / right mouse   put dirt down

const TIMES := {"shovel_dig": 0.30, "shovel_fill": 0.60, "shovel_hit": 0.46}      ## when it lands, as in moves.py
const AFTER := {"shovel_dig": 0.80, "shovel_fill": 0.80, "shovel_hit": 0.72}      ## when another may follow
const ARMS := 2.5                    ## how far from the eyes the blade reaches, meters
const BITE := 0.68                   ## the ball of dirt that comes out with a shovelful
const WIDER := 0.10                  ## it is larger in the wall of a hole: a tunnel must be as tall as a person
const DEPTH := 0.40                  ## and how far the blade goes in
const LOAD := 0.25                   ## cubic meters that count as one shovelful of dirt
const MOST := 200                    ## shovelfuls: what is dug after that is thrown aside
const SMACK := 92.0                  ## joules, blunt
const COSTS := {"shovel_dig": 1.3, "shovel_fill": 0.9, "shovel_hit": 2.0}         ## breath, of 100
const DUST := Color(0.27, 0.19, 0.12)

## Something to tell the player.
signal said(what: String)

var dirt := 0.0                      ## what was dug and not put down yet, in shovelfuls
var _heaps := []                     ## dirt lying on the blade, in first and third person
var _digging := false                ## waiting for what came loose
var _told := 0.0


func setup(p: Player, b: Bullets) -> void:
	ready_move = "shovel_ready"
	skill = "long_blunt"
	super(p, b)
	b.streamer.digs.changed.connect(_on_changed)


func _taken(p: Player) -> void:
	p.shovel = self
	shove = "shovel_shove"


func _model() -> PackedScene:
	return preload("res://weapons/shovel.glb")


func _paint(in_hand: bool) -> ShaderMaterial:
	return paint_of(in_hand)


static func paint_of(in_hand: bool) -> ShaderMaterial:
	var key := "shovel in hand" if in_hand else "shovel"
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/axe.gdshader")
		m.set_shader_parameter("paint", preload("res://weapons/shovel_color.jpg"))
		m.set_shader_parameter("relief", preload("res://weapons/shovel_relief.png"))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[key] = m
	return _materials[key]


func dress() -> void:
	super()
	_heaps = [_heap(_near, true), _heap(_far, false)]


## A lump of dirt on the blade.
func _heap(on: MeshInstance3D, in_hand: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 7
	var around := 12
	for r in rows:
		for q in around + 1:
			var a := TAU * q / around
			var t := float(r) / (rows - 1)
			var lump := 1.0 + 0.16 * sin(a * 3.0 + r * 1.9) + 0.10 * sin(a * 5.0 - r * 2.7)
			# Out of the hollow face (-z here), wide at the blade.
			st.set_uv(Vector2(0.44 + 0.05 * cos(a) * t, 0.18 + 0.05 * sin(a) * t))
			st.add_vertex(Vector3(cos(a) * 0.088 * t * lump, 0.79 + sin(a) * 0.105 * t * lump, 0.006 - 0.075 * (1.0 - t * t) * lump))
	for r in rows - 1:
		for q in around:
			var a := r * (around + 1) + q
			for i: int in [a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1]:
				st.add_index(i)
	st.generate_normals()
	var g := MeshInstance3D.new()
	g.mesh = st.commit()
	g.material_override = _soil(in_hand)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visible = false
	on.add_child(g)
	return g


static func _soil(in_hand: bool) -> ShaderMaterial:
	var key := "soil in hand" if in_hand else "soil"
	if not _materials.has(key):
		var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for y in 64:
			for x in 64:
				im.set_pixel(x, y, Color(0.30, 0.215, 0.14) * rng.randf_range(0.6, 1.12))
		im.generate_mipmaps()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/character.gdshader")
		m.set_shader_parameter("skin", ImageTexture.create_from_image(im))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[key] = m
	return _materials[key]


## Start a move. False if it can't be done now.
func swing(move: String) -> bool:
	if not out or not usable() or _pushing or _raise < 0.9 or (swinging() and _through() < AFTER[_near_hold.move]):
		return false
	_landed = false
	_digging = false
	var over := 0.14 if swinging() else 0.08
	_near_hold.hold(move, over, true)
	_far_hold.hold(move, over, true)
	if move == "shovel_hit":
		_effort(COSTS[move] * player.able.swing_cost(skill), player.able.swing_rate(skill))
		player.strain(0.75, MUSCLES, skill)
	else:
		_effort(COSTS[move], player.able.work_rate())
	return true


func _act(can: bool) -> void:
	if out and can:
		if Input.is_action_pressed("fire"):
			swing("shovel_hit" if _zombie_ahead() else "shovel_dig")
		elif Input.is_action_pressed("aim"):
			if dirt >= 0.5:
				swing("shovel_fill")
			elif not swinging():
				_tell("No dirt to put down. Dig some first.")
	elif swinging():
		_rest(0.2)
	if swinging():
		var move := _near_hold.move
		var t := _through()
		if move != "shovel_dig" and not _landed and t >= float(TIMES[move]) - 0.12 and not _sound.playing:
			_sound.stream = GunSound.get_sound("swish")
			_sound.pitch_scale = randf_range(0.80, 0.92)
			_sound.play()
		if not _landed and t >= TIMES[move]:
			_landed = true
			match move:
				"shovel_hit": _smack()
				"shovel_dig": _dig()
				"shovel_fill": _fill()
		elif t >= 0.999:
			_rest(0.12)
	var t := _through() if swinging() else 0.0
	var on := (_near_hold.move == "shovel_dig" and _digging and t > 0.36 and t < 0.74) or (_near_hold.move == "shovel_fill" and t > 0.20 and t < 0.62)
	for g: MeshInstance3D in _heaps:
		g.visible = on


func _process(delta: float) -> void:
	_told = maxf(_told - delta, 0.0)
	super(delta)


func _tell(what: String) -> void:
	if _told <= 0.0:
		_told = 1.0
		said.emit(what)


func _look() -> Vector3:
	if player.third_person:
		return (player.gun.aim_point() - player.eyes()).normalized()
	return -player.camera.global_basis.z


func _zombie_ahead() -> bool:
	var eye := player.eyes()
	var to := eye + _look() * 1.9
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		if not z.dead and not z.passes(eye, to).is_empty():
			var wall := bullets.sight(eye, to, [player.get_rid()])
			return wall.is_empty() or eye.distance_to(wall.position) > eye.distance_to(z.passes(eye, to)[0].enter)
	return false


func _ids() -> Array:
	return Gear.DIGS


func _smack() -> void:
	var cam := player.camera.global_basis
	var eye := player.eyes()
	var look := _look()
	var side := (-cam.x - cam.y * 0.2).normalized()
	var across := look.cross(side).normalized()
	for off: Vector2 in [Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -7), Vector2(0, 7), Vector2(-13, 0), Vector2(13, 0)]:
		var way := look.rotated(across, deg_to_rad(off.x)).rotated(side, deg_to_rad(off.y))
		if _hit_body(eye, way, side, 1.95, SMACK * player.able.blow(skill) * _good() * randf_range(0.93, 1.07), false):
			_wear()
			return


## The ground under the crosshair within reach: ray()'s answer with "why" nothing can be dug there, or {}.
func _ground() -> Dictionary:
	var eye := player.eyes()
	var hit := bullets.sight(eye, eye + _look() * ARMS, [player.get_rid()])
	if hit.is_empty():
		return hit
	var n: Vector3 = hit.normal
	if n.dot(_look()) > 0.0:
		hit.normal = -n
	hit["why"] = bullets.streamer.digs.refusal_of(hit)
	return hit


func _dig() -> void:
	var digs := bullets.streamer.digs
	var hit := _ground()
	if hit.is_empty():
		return
	if hit.why != "":
		_clang(hit)
		_tell(hit.why)
		return
	var n: Vector3 = hit.normal
	# Into the ground from its surface, and a little the way the player looks: that is how a tunnel gets longer.
	var back := (n * 1.4 - _look()).normalized()
	# A better shovel gets more out of the ground at once: that much more dirt, not that much more across.
	var r := (BITE + WIDER * smoothstep(0.7, 0.2, n.y)) * pow(_good(), 0.4)
	if not digs.dig(hit.position + back * (r - DEPTH), r):
		_tell("Not here")
		return
	_digging = true
	_wear()
	_kick = -0.015
	_near_hold.pause = 0.05
	_far_hold.pause = 0.05
	bullets.noise("dig", hit.position, -2.0)
	bullets.puff(hit.position, n, DUST, 10, 2.2)


func _fill() -> void:
	var digs := bullets.streamer.digs
	var hit := _ground()
	if hit.is_empty():
		_tell("Too far away")
		return
	if hit.why != "" and hit.why != Digs.WET and hit.why != Digs.ROCK:
		_tell(hit.why if hit.why != Digs.PAVED else "Dirt doesn't stay on the pavement")
		return
	var at: Vector3 = hit.position - hit.normal * (BITE - DEPTH)
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if v.global_position.distance_to(at) < BITE / Digs.SPREAD + 1.1:
			_tell("Something is in the way")
			return
	# Whoever puts dirt under their own feet comes up with it, if there is room above.
	var feet := player.global_position
	if Vector2(at.x - feet.x, at.z - feet.z).length() < BITE / Digs.SPREAD + 0.2 and not player.room_above(0.6):
		_tell("There is no room for more dirt")
		return
	if not digs.dig(at, BITE, true):
		_tell("Not here")
		return
	bullets.noise("dirt", hit.position, -3.0)
	bullets.puff(hit.position + hit.normal * 0.2, hit.normal, DUST, 12, 1.6)


func _clang(hit: Dictionary) -> void:
	_kick = -0.02
	_near_hold.pause = 0.05
	_far_hold.pause = 0.05
	_rest(0.35)
	bullets.noise("clang", hit.position, -4.0)
	bullets.puff(hit.position, hit.normal, Color(0.55, 0.53, 0.50), 8, 1.8)


## The ground has changed (a moment after the shovel, on another thread).
func _on_changed(at: Vector3, volume: float, added: bool) -> void:
	if added:
		dirt = maxf(dirt - maxf(volume / LOAD, 0.5), 0.0)
		if volume < 0.01:
			_tell("It can't be piled any higher here")
		player.lift_out()
	else:
		dirt = minf(dirt + volume / LOAD, MOST)
		if volume < 0.012 and _digging:
			_tell("Nothing comes loose here: roots, rock or a wall")
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		if z.global_position.distance_to(at) < 3.0:
			z.stand(z.global_position + Vector3.UP * (0.6 if added else 0.0), z.rotation.y)
