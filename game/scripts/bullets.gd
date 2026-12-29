class_name Bullets
extends Node3D
## Every bullet in the air, what it hits, and what that leaves behind. Bullets are not instant: they fly at their
## real speed (see ballistics.gd), so far shots drop and take time to arrive.

const LIFE := 6.0                    ## seconds
const HOLES := 90                    ## bullet holes kept
const BOARD_SLOWS := 0.9             ## how much of its speed a bullet keeps through the boards of a fence
const WATER_STOP := 0.03             ## how much of its speed a bullet keeps when it meets water

## What the last bullet that hit a body did, for the HUD and the tests. See Zombie.shot().
signal body_hit(report: Dictionary)
signal car_hit(collider: Object, at: Vector3, way: Vector3, hard: float)     ## see Cars.shot()

var streamer: WorldStreamer
var last_ground := {}                ## the last hit on anything else: {at, speed, distance}
var _flying: Array[Dictionary] = []
var _cases: Array[Dictionary] = []
var _holes: Array[Node3D] = []
var _case_mesh: Mesh
var _shard: Mesh                     ## a bit of window glass
static var _dots := {}


func setup(world: WorldStreamer) -> void:
	streamer = world
	add_to_group("effects")
	_case_mesh = PistolModel.piece("casing")
	GunModel._read()
	streamer.origin_shifted.connect(func(shift: Vector3):
		for b in _flying:
			b.p -= shift
			b.from -= shift
		for c in _cases:
			c.floor -= shift.y
		for n in get_children():
			(n as Node3D).global_position -= shift)


## load_: one of Guns.LOADS. loud: how far zombies and animals hear it, 1.0 is an ordinary pistol.
func fire(from: Vector3, velocity: Vector3, shooter: CollisionObject3D, load_ := Ballistics.COMMON, loud := 1.0) -> void:
	volley(from, [velocity], shooter, load_, loud)


## Everything one shot sends out at once: a bullet, or many pellets.
func volley(from: Vector3, velocities: Array, shooter: CollisionObject3D, load_: String, loud: float) -> void:
	for v: Vector3 in velocities:
		_flying.append({"p": from, "v": v, "from": from, "age": 0.0, "load": load_, "many": velocities.size(), "skip": [shooter.get_rid()] if shooter != null else []})
	get_tree().call_group("ears", "hear", from, loud)


func in_air() -> int:
	return _flying.size()


func _physics_process(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		if not _advance(_flying[i], delta):
			_flying.remove_at(i)
	for i in range(_cases.size() - 1, -1, -1):
		if not _fall(_cases[i], delta):
			_cases[i].node.queue_free()
			_cases.remove_at(i)


## Moves one bullet on. False when it is done.
func _advance(b: Dictionary, delta: float) -> bool:
	b.age += delta
	var load_: String = b.load
	var few: bool = b.many < 4
	var s := Ballistics.step(b.p, b.v, delta, load_)
	var a: Vector3 = b.p
	var to: Vector3 = s[0]
	var tree := streamer.trees.trunk_hit(a, to)          # far away trees have no bodies
	if not tree.is_empty():
		to = tree.position
	var wall := ray(a, to, b.skip)
	# Windows: through holes, and through the glass, which breaks if the bullet gets that far.
	var panes := []
	var boards := 0
	while not wall.is_empty() and panes.size() + boards < 12:
		if (wall.collider as Node).is_in_group("boards"):
			# Through the boards of a fence.
			boards += 1
			b.v = (b.v as Vector3) * BOARD_SLOWS
			s[1] = (s[1] as Vector3) * BOARD_SLOWS
			puff(wall.position, wall.normal, Color(0.55, 0.42, 0.28), 8 if few else 2, 1.8)
			if few or randf() < 0.15:
				noise("wall", wall.position, -8.0)
			wall = ray(wall.position + (b.v as Vector3).normalized() * 0.02, to, b.skip)
			continue
		var pane := streamer.openings.pane_at(wall.position)
		if pane.is_empty():
			break
		panes.append([a.distance_to(wall.position), pane, wall.position])
		wall = ray(wall.position + (b.v as Vector3).normalized() * 0.02, to, b.skip)
	if wall.is_empty():
		wall = tree
	if not wall.is_empty():
		to = wall.position
	# Bodies in the way, nearest first. A bullet that comes out the other side flies on.
	var bodies := []
	for z: Node in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("wildlife"):
		for part in z.passes(a, to):
			bodies.append([a.distance_to(part.enter), z, part])
	bodies.sort_custom(func(x, y): return x[0] < y[0])
	b.v = s[1]
	var stop := INF
	for hit in bodies:
		var z: Node = hit[1]
		var part: Dictionary = hit[2]
		var speed: float = b.v.length()
		var left := Ballistics.through_flesh(speed, (part.enter as Vector3).distance_to(part.exit), load_)
		part["load"] = load_
		part["count"] = (Guns.LOADS[load_].get("pellets", [1, 1]) as Array)[1]
		if left <= 0.0:                  # it only does harm as far as it gets
			var deep := Ballistics.depth(speed, load_)
			if part.has("bone") and BodyHits.part_of(part.bone) == "head" and speed < float(Guns.LOADS[load_].skull) * Ballistics.FPS:
				deep = 0.005             # stopped by the skull
			part["exit"] = (part.enter as Vector3).lerp(part.exit, clampf(deep / maxf((part.enter as Vector3).distance_to(part.exit), 0.001), 0.0, 1.0))
		var far: float = (b.from as Vector3).distance_to(part.enter)
		puff(part.enter, part.normal, Color(0.30, 0.02, 0.02), 9 if few else 3, 1.4)
		if left > 0.0 and few:
			puff(part.exit, (b.v as Vector3) / speed, Color(0.30, 0.02, 0.02), 14, 2.6)
		if few or randf() < 0.2:
			noise("flesh", part.enter, 0.0)
		var report: Dictionary = z.shot(part, speed, left)
		report["distance"] = far
		report["seconds"] = b.age - delta + hit[0] / speed
		body_hit.emit(report)
		if left <= 0.0:
			stop = hit[0]
			break
		b.v = (b.v as Vector3) / speed * left
	for p: Array in panes:
		if p[1].part == "glass" and p[0] < stop:
			smash(p[1].window, p[2], (b.v as Vector3).normalized() * 2.5)
	if stop < INF:
		return false
	if not wall.is_empty():
		_strike(wall, b)
		return false
	var water := streamer.water_at(streamer.to_world(to))
	if not water.is_empty() and to.y < float(water[0]) and a.y >= float(water[0]):
		var at := a.lerp(to, (a.y - float(water[0])) / maxf(a.y - to.y, 0.001))
		puff(at, Vector3.UP, Color(0.85, 0.9, 0.95), 12, 3.5)
		return false
	b.p = to
	return b.age < LIFE and not is_nan(streamer.height_at(streamer.to_world(to)))


func ray(a: Vector3, b: Vector3, skip: Array) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | Cars.TIRES)
	q.exclude.assign(skip)
	q.hit_back_faces = true
	var except: Array[RID] = []
	except.assign(skip)
	q.exclude = except
	return get_world_3d().direct_space_state.intersect_ray(q)


## As ray(), but looking through the holes in broken and open windows.
func sight(a: Vector3, b: Vector3, skip: Array) -> Dictionary:
	var r := ray(a, b, skip)
	for _n in 6:
		if r.is_empty() or streamer.openings.pane_at(r.position).get("part", "") != "hole":
			break
		r = ray(r.position + (b - a).normalized() * 0.02, b, skip)
	return r


## Break a window. `at`: where it was hit, `push`: which way the glass flies.
func smash(window: Dictionary, at: Vector3, push: Vector3) -> void:
	get_tree().call_group("ears", "hear", at, 0.25)
	if not streamer.openings.smash(window):
		return
	noise("glass", at, 0.0)
	var size: Vector3 = window.size
	var middle := streamer.openings.place(window, 0.0, (size.y + size.z) * 0.5)
	if _shard == null:
		_shard = _make_shard()
	# The pane comes down, most of it the way it was pushed.
	for part: Array in [[44, 1.0], [16, -0.35]]:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.97
		p.amount = part[0]
		p.lifetime = 1.1
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(size.x * 0.5 - 0.06, (size.z - size.y) * 0.5 - 0.06, 0.01)
		p.direction = Vector3(0, 0.1, -1)
		p.spread = 35.0
		var speed: float = push.length() * float(part[1])
		p.initial_velocity_min = minf(speed * 0.15, speed)
		p.initial_velocity_max = maxf(speed * 0.15, speed)
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.angle_max = 360.0
		p.particle_flag_rotate_y = true
		p.gravity = Vector3(0, -9.0, 0)
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.6
		p.mesh = _shard
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.finished.connect(p.queue_free)
		var out := Vector3(window.in.x, 0, window.in.y)
		if out.dot(push) < 0.0:
			out = -out
		p.transform = global_transform.affine_inverse() * Transform3D(Basis.looking_at(out), middle)
		add_child(p)
		p.emitting = true


static func _make_shard() -> Mesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.035, -0.02, 0), Vector3(0.03, -0.035, 0), Vector3(0.012, 0.05, 0.004)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.80, 0.90, 0.92, 0.65)
	m.surface_set_material(0, look)
	return m


## Take away the holes and cuts round a place, such as a door that swings open.
func forget_marks(at: Vector3, within: float) -> void:
	for h: Node3D in _holes.duplicate():
		if h.global_position.distance_to(at) < within:
			_holes.erase(h)
			h.queue_free()


func _strike(wall: Dictionary, b: Dictionary) -> void:
	var v: Vector3 = b.v
	var n: Vector3 = wall.normal
	if n.dot(v) > 0.0:
		n = -n
	last_ground = {"at": wall.position, "speed": v.length(), "distance": (b.from as Vector3).distance_to(wall.position), "seconds": b.age}
	if wall.collider is RigidBody3D:
		var body: RigidBody3D = wall.collider
		body.apply_impulse(v * Ballistics.mass(b.load) * float((Guns.LOADS[b.load].get("pellets", [1, 1]) as Array)[1]), wall.position - body.global_position)
	var ground := n.y > 0.7
	var few: bool = b.many < 4
	puff(wall.position, n, Color(0.42, 0.36, 0.28) if ground else Color(0.62, 0.60, 0.57), 10 if few else 2, 2.2)
	if few or randf() < 0.15:
		noise("wall", wall.position, -4.0)
	if Cars.id_of(wall.collider) != "":
		if few or randf() < 4.0 / float(b.many):
			car_hit.emit(wall.collider, wall.position, v, 1.0 if few else 0.5)
	elif not ground and not wall.collider is RigidBody3D:
		_hole(wall.position, n, Vector3.ZERO, clampf(float(Guns.LOADS[b.load].mm) / 11.5, 0.35, 1.5))


## An axe hits something that isn't a body: `wall` is from ray(), `side` the way the edge moves across it.
func chop_mark(wall: Dictionary, side: Vector3, push: Vector3) -> void:
	var n: Vector3 = wall.normal
	if n.dot(push) > 0.0:
		n = -n
	var ground := n.y > 0.7
	puff(wall.position, n, Color(0.42, 0.36, 0.28) if ground else Color(0.62, 0.60, 0.57), 12, 2.0)
	noise("knock", wall.position, -2.0)
	if wall.collider is RigidBody3D:
		var body: RigidBody3D = wall.collider
		body.apply_impulse(push, wall.position - body.global_position)
	if Cars.id_of(wall.collider) != "":
		car_hit.emit(wall.collider, wall.position, push, 0.8)
	elif not ground and not wall.collider is RigidBody3D:
		_hole(wall.position, n, side)


## `edge`: the cut of an axe instead of a bullet hole, lying across the way the edge moved.
func _hole(at: Vector3, n: Vector3, edge := Vector3.ZERO, big := 1.0) -> Node3D:
	var g := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07) * big if edge == Vector3.ZERO else Vector2(0.05, 0.20)
	quad.material = _dot("hole")
	g.mesh = quad
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = 60.0
	add_child(g)
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	if edge != Vector3.ZERO:
		var long := n.cross(edge)
		if long.length() > 0.1:
			up = long
		g.global_transform = Transform3D(Basis.looking_at(-n, up), at + n * 0.004)
	else:
		g.global_transform = Transform3D(Basis.looking_at(-n, up).rotated(n, randf() * TAU), at + n * 0.004)
	_holes.append(g)
	if _holes.size() > HOLES:
		var old: Variant = _holes.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	return g


## Soft round pictures for holes and puffs, drawn once.
static func _dot(which: String) -> StandardMaterial3D:
	if not _dots.has(which):
		var im := Image.create(48, 48, true, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var p := Vector2(x - 23.5, y - 23.5) / 24.0
				var r := p.length() * (1.0 + 0.12 * sin(p.angle() * 5.0) + 0.07 * sin(p.angle() * 11.0 + 1.0))
				if which == "hole":
					var core := 1.0 - smoothstep(0.17, 0.24, r)
					var chip := (1.0 - smoothstep(0.4, 0.75, r)) * 0.55
					im.set_pixel(x, y, Color(0.45, 0.43, 0.40).lerp(Color(0.02, 0.02, 0.02), core) * Color(1, 1, 1, maxf(core, chip)))
				else:
					im.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.2, 0.95, r)))
		im.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = ImageTexture.create_from_image(im)
		if which != "hole":
			m.vertex_color_use_as_albedo = true
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_dots[which] = m
	return _dots[which]


func puff(at: Vector3, way: Vector3, color: Color, amount: int, speed: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.55
	p.direction = way
	p.spread = 28.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color, 0.85))
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	quad.material = _dot("puff")
	p.mesh = quad
	p.finished.connect(p.queue_free)
	# In place before it is added: the first particles come out right then, at the wrong end of the world.
	p.position = to_local(at)
	add_child(p)
	p.emitting = true


## A sound out in the world. It takes its time to get here, like the real thing.
func noise(which: String, at: Vector3, db: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var wait := cam.global_position.distance_to(at) / Ballistics.SOUND if cam != null else 0.0
	var s := AudioStreamPlayer3D.new()
	s.stream = GunSound.get_sound(which)
	s.volume_db = db
	s.unit_size = 12.0
	s.finished.connect(s.queue_free)
	add_child(s)
	s.global_position = at
	if wait > 0.02:
		await get_tree().create_timer(wait).timeout
	if is_instance_valid(s):
		s.play()


## An empty case out of a gun: falls, bounces and lies there a while. which: its mesh in guns.glb, "" is that of the 1911.
func eject(from: Transform3D, carry: Vector3, which := "") -> void:
	var g := MeshInstance3D.new()
	g.mesh = _case_mesh if which == "" else GunModel.piece(which)
	g.material_override = PistolModel.material(false) if which == "" else GunModel.material(false)
	while _cases.size() >= 60:
		_cases.pop_front().node.queue_free()
	g.visibility_range_end = 30.0
	add_child(g)
	g.global_transform = from
	var under := ray(from.origin, from.origin + Vector3.DOWN * 6.0, [])
	var floor_y: float = under.position.y if not under.is_empty() else from.origin.y - 6.0
	var s := streamer.surface_at(streamer.to_world(from.origin), from.origin.y)
	if not s.is_empty() and absf(float(s[0]) - floor_y) < 0.3:
		floor_y = maxf(floor_y, float(s[0]))
	var v := from.basis * Vector3(randf_range(1.8, 2.6), randf_range(1.4, 2.1), randf_range(0.5, 1.1))
	_cases.append({"node": g, "v": v + carry, "spin": Vector3(randf_range(-20, 20), randf_range(-25, 25), randf_range(-20, 20)), "floor": floor_y + 0.006, "left": 20.0})


func _fall(c: Dictionary, delta: float) -> bool:
	c.left -= delta
	var g: Node3D = c.node
	if c.v == Vector3.ZERO:
		return c.left > 0.0
	c.v.y -= Ballistics.GRAVITY * delta
	g.global_position += c.v * delta
	var spin: Vector3 = c.spin
	if spin.length() > 0.1:
		g.global_basis = Basis(spin.normalized(), spin.length() * delta) * g.global_basis
	if g.global_position.y < c.floor and c.v.y < 0.0:
		g.global_position.y = c.floor
		c.v = Vector3(c.v.x * 0.45, -c.v.y * 0.32, c.v.z * 0.45)
		c.spin = spin * 0.5
		if c.v.length() < 0.35:
			c.v = Vector3.ZERO
			var flat := g.global_basis.z
			flat.y = 0.0
			if flat.length() > 0.05:
				g.global_basis = Basis.looking_at(flat.normalized())
	return c.left > 0.0
