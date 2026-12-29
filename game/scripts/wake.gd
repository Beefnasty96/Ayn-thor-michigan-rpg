class_name Wake
extends MeshInstance3D
## The waves behind a boat: two long crests that run out from the bow and churned water behind the stern. One ribbon mesh,
## made again every frame from the last places of the boat (wake.gdshader).

const LIFE := 4.2                    ## seconds
const STEP := 0.45                   ## between two places, m
const MOST := 48

var _at: Array[Dictionary] = []      ## oldest first: {"bow", "stern", "right", "t", "fast", "way", "cut"}
var _now := 0.0
var _way := 0.0
var _mesh := ImmediateMesh.new()


func setup(noise: Texture2D) -> void:
	mesh = _mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wake.gdshader")
	m.set_shader_parameter("detail_noise", noise)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 20.0


## Every step while a boat moves through the water. `fast`: against the water, m/s; `wide`: half its width.
func trace(bow: Vector3, stern: Vector3, right: Vector3, fast: float, wide: float, current: Vector3) -> void:
	var here := {"bow": bow, "stern": stern, "right": right, "t": _now, "fast": fast, "wide": wide, "current": current, "way": _way, "cut": false}
	if not _at.is_empty():
		var gone: float = (_at[-1].bow as Vector3).distance_to(bow)
		if gone > 8.0:
			here.cut = true              # another boat, or it was put somewhere else
		elif _at.size() > 1 and (_at[-2].bow as Vector3).distance_to(bow) < STEP and not _at[-1].cut:
			_way = float(_at[-2].way) + (_at[-2].bow as Vector3).distance_to(bow)
			here.way = _way
			_at[-1] = here
			return
		_way += gone
		here.way = _way
	_at.append(here)
	if _at.size() > MOST:
		_at.pop_front()


func shift(by: Vector3) -> void:
	for p in _at:
		p.bow -= by
		p.stern -= by


func _process(delta: float) -> void:
	_now += delta
	while not _at.is_empty() and _now - float(_at[0].t) > LIFE:
		_at.pop_front()
	_mesh.clear_surfaces()
	if _at.size() < 2:
		if _at.is_empty():
			_now = 0.0
			_way = 0.0
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for ribbon in 3:
		var before := []
		for p in _at:
			var age := _now - float(p.t)
			var left := 1.0 - age / LIFE
			var drift: Vector3 = (p.current as Vector3) * age
			var strong := clampf((float(p.fast) - 0.6) / 4.0, 0.0, 1.0)
			var a: Vector3
			var b: Vector3
			var color: Color
			if ribbon < 2:
				var side: Vector3 = p.right * (1.0 if ribbon == 0 else -1.0)
				var out := 0.02 + float(p.fast) * 0.33 * age * (0.55 + 0.45 * left)
				var broad := 0.10 + 0.34 * minf(age, 2.2) * (0.5 + 0.5 * strong)
				a = p.bow + side * maxf(out - broad, 0.0) + drift
				b = p.bow + side * (out + 0.04) + drift
				color = Color(0, 0, 0, strong * 0.85 * left * smoothstep(0.0, 0.12, age))
			else:
				var broad := float(p.wide) * (0.30 + 0.28 * age)
				a = p.stern - p.right * broad + drift
				b = p.stern + p.right * broad + drift
				color = Color(1, 0, 0, strong * 0.8 * left * left)
			if p.cut:
				before = []
			if not before.is_empty():
				_quad(before, [a, b, color, float(p.way)])
				any = true
			before = [a, b, color, float(p.way)]
	if not any:
		_quad([Vector3.ZERO, Vector3.ZERO, Color(0, 0, 0, 0), 0.0], [Vector3.ZERO, Vector3.ZERO, Color(0, 0, 0, 0), 0.0])
	_mesh.surface_end()


func _quad(p: Array, q: Array) -> void:
	for v: Array in [[p, 0], [p, 1], [q, 1], [p, 0], [q, 1], [q, 0]]:
		_mesh.surface_set_color(v[0][2])
		_mesh.surface_set_uv(Vector2(v[1], v[0][3]))
		_mesh.surface_add_vertex(v[0][v[1]])
