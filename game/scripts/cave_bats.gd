class_name CaveBats
extends MultiMeshInstance3D
## The bats of a cave: they hang from the ceiling of its big room until somebody comes near or makes noise, then all fly out through
## the mouth, over the heads of whoever stands in the way. After a while they are back.

const MANY := 16
const NEAR := 2.5                    ## this close to their room they notice somebody
const SPEED := 6.5
const BACK := 240.0                  ## seconds until they are back
const OUT := 45.0                    ## so far on from the mouth they are gone

static var _mesh: ArrayMesh
static var _paint: ShaderMaterial

var away := false
var _spec := {}
var _way := PackedVector3Array()
var _marks := PackedFloat32Array()   ## how far along it each of its points is
var _long := 0.0
var _hang: Array[Transform3D] = []
var _bats: Array[Dictionary] = []    ## {"wait", "d": how far it has flown, "off", "beat", "fast"}
var _time := 0.0
var _cries := 0


func start(c: Dictionary) -> void:
	_spec = c
	var rng := RandomNumberGenerator.new()
	rng.seed = c.seed + 5
	rng.randf()
	_way = Caves.way_out(c, c.bats)
	var d: Vector2 = c.dir
	_way.append(_way[-1] + Vector3(-d.x * 12.0, 7.0, -d.y * 12.0))
	_way.append(_way[-1] + Vector3(-d.x * 25.0, 16.0, -d.y * 25.0))
	for q in _way.size():
		_long += _way[q].distance_to(_way[q - 1]) if q > 0 else 0.0
		_marks.append(_long)
	if _mesh == null:
		_mesh = _shape()
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/bat.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = MANY
	var bb: AABB = c.bb
	mm.custom_aabb = bb.grow(OUT)
	multimesh = mm
	material_override = _paint
	layers = Underground.LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group("ears")
	var s: Caves.Spot = c.spots[c.bats]
	var mid := s.p + Vector2.from_angle(rng.randf() * TAU) * s.r * 0.25
	for q in MANY:
		# Close together.
		var p := mid + Vector2.from_angle(rng.randf() * TAU) * 1.3 * sqrt(rng.randf())
		var y := Caves.roof_at(c, p)
		if y == -INF:
			p = s.p
			y = Caves.roof_at(c, p)
		_hang.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, y - 0.03, p.y)))
		_bats.append({"wait": rng.randf_range(0.0, 2.6), "d": 0.0, "off": Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.25, 0.3), rng.randf_range(-0.55, 0.55)), "beat": rng.randf() * TAU, "fast": rng.randf_range(0.85, 1.2)})
	_settle()


func _settle() -> void:
	away = false
	visible = true
	for q in MANY:
		_bats[q].d = 0.0
		multimesh.set_instance_transform(q, _hang[q])
		multimesh.set_instance_custom_data(q, Color(0.0, _bats[q].beat, _day(_hang[q].origin), 0.0))


func _day(p: Vector3) -> float:
	return Caves.day_at(Caves.from_mouth(_spec, p))


## Somebody or something was loud (group "ears").
func hear(place: Vector3, loud: float) -> void:
	if not away and is_inside_tree() and place.distance_to(global_transform * _hang[0].origin) < 60.0 * loud:
		scare()


func scare() -> void:
	away = true
	_time = 0.0
	_cries = 0


func update(player: Node3D, delta: float) -> void:
	if not is_inside_tree():
		return
	var at := (get_parent() as Node3D).to_local(player.global_position)
	var s: Caves.Spot = _spec.spots[_spec.bats]
	if not away:
		if Vector2(at.x, at.z).distance_to(s.p) < s.r * 0.7 + NEAR and absf(at.y - s.z) < 5.0:
			scare()
		return
	_time += delta
	if _time > BACK and Vector2(at.x, at.z).distance_to(s.p) > 40.0:
		_settle()
	if not visible:
		return
	if _cries < 6 and _time > _cries * 0.35 and player is Player and (player as Player).gun != null:
		_cries += 1
		(player as Player).gun.bullets.noise("squeak", global_transform * _place(_time * SPEED), -9.0)
	var left := false
	for q in MANY:
		var b := _bats[q]
		if _time < b.wait:
			left = true
			continue
		b.d += delta * SPEED * b.fast
		if b.d > _long:
			multimesh.set_instance_transform(q, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _way[-1]))
			continue
		left = true
		var from := _hang[q].origin
		var sway: Vector3 = b.off * minf(b.d * 0.4, 1.0) + Vector3(sin(_time * 5.0 + b.beat), sin(_time * 7.3 + b.beat * 2.0), cos(_time * 4.1 + b.beat)) * 0.16
		var p := from.lerp(_place(b.d), smoothstep(0.0, 4.0, b.d)) + sway
		var ahead := from.lerp(_place(b.d + 0.6), smoothstep(0.0, 4.0, b.d + 0.6)) + sway - p
		if ahead.length_squared() < 0.0001 or absf(ahead.normalized().y) > 0.98:
			ahead = Vector3(ahead.x, 0.0, ahead.z) + Vector3(0.01, 0.0, 0.0)
		multimesh.set_instance_transform(q, Transform3D(Basis.looking_at(ahead), p))
		multimesh.set_instance_custom_data(q, Color(1.0, b.beat, _day(p), 0.0))
	visible = left


## So far along the way out.
func _place(d: float) -> Vector3:
	for q in range(1, _way.size()):
		if d < _marks[q]:
			return _way[q - 1].lerp(_way[q], (d - _marks[q - 1]) / maxf(_marks[q] - _marks[q - 1], 0.01))
	return _way[-1]


## Its head toward -z. COLOR.r: how far out on a wing.
static func _shape() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for p: Vector3 in [a, b, c]:
			st.set_color(Color(col.r, col.g, col.b, clampf((absf(p.x) - 0.02) / 0.16, 0.0, 1.0)))
			st.add_vertex(p)
	var fur := Color(0.21, 0.15, 0.11)
	var skin := Color(0.12, 0.09, 0.08)
	var nose := Vector3(0, 0, -0.065)
	var tail := Vector3(0, 0, 0.055)
	var ring := []
	for q in 6:
		ring.append(Vector3(cos(TAU * q / 6.0) * 0.024, sin(TAU * q / 6.0) * 0.021, -0.008))
	for q in 6:
		tri.call(nose, ring[(q + 1) % 6], ring[q], fur)
		tri.call(tail, ring[q], ring[(q + 1) % 6], fur)
	for s: float in [-1.0, 1.0]:
		tri.call(Vector3(s * 0.006, 0.012, -0.045), Vector3(s * 0.020, 0.010, -0.040), Vector3(s * 0.017, 0.040, -0.044), skin)
		var a := Vector3(s * 0.018, 0, -0.030)
		var b := Vector3(s * 0.018, 0, 0.040)
		var wrist := Vector3(s * 0.085, 0, -0.050)
		var mid := Vector3(s * 0.090, 0, 0.030)
		var tip := Vector3(s * 0.185, 0, -0.005)
		tri.call(a, wrist, b, skin)
		tri.call(b, wrist, mid, skin)
		tri.call(mid, wrist, tip, skin)
	st.generate_normals()
	return st.commit()
