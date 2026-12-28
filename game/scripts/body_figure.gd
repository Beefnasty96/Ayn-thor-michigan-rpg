class_name BodyFigure
extends Control
## The player's body from the front, every part in the color of its damage, with bandages and splints: large on the health
## page, small in the corner of the screen. It is drawn from the triangles of the real model, flat, in one go.
## Their left is on the right, as when they stand before you.

const WELL := Color(0.62, 0.66, 0.62)
## Health of a part -> color.
const COLORS := [[0.0, Color(0.20, 0.02, 0.02)], [20.0, Color(0.55, 0.05, 0.04)], [50.0, Color(0.86, 0.20, 0.08)], [75.0, Color(0.95, 0.52, 0.12)],
	[92.0, Color(0.93, 0.80, 0.30)], [99.0, WELL]]
const ARMS_OUT := 0.20               ## radians: how far the arms are held from the body
const TALL := 1.86                   ## meters that fit into the height

var health: BodyHealth
var kind := "man"
var picked := ""                     ## the part that is marked
var marks := true                    ## drops where it bleeds
var _paint := ShaderMaterial.new()
var _over: Control
var _time := 0.0
static var _spots := {}
static var _made := {}               ## kind -> [mesh, {part: its middle}]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = preload("res://shaders/body_figure.gdshader")
	material = _paint
	_over = Control.new()                # without the paint
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_marks)
	add_child(_over)
	resized.connect(queue_redraw)


static func color_of(left: float) -> Color:
	for k in range(COLORS.size() - 1, 0, -1):
		if left >= float(COLORS[k - 1][0]):
			return (COLORS[k - 1][1] as Color).lerp(COLORS[k][1], clampf(inverse_lerp(COLORS[k - 1][0], COLORS[k][0], left), 0.0, 1.0))
	return COLORS[0][1]


## Meters to pixels in here.
func _place() -> Transform2D:
	var s := minf(size.y / TALL, size.x / 0.86)
	return Transform2D(0.0, Vector2(s, s), 0.0, Vector2(size.x * 0.5, size.y - (size.y - s * TALL) * 0.5 - s * 0.03))


## Where the middle of a part is, in this control.
func middle(part: String) -> Vector2:
	return _place() * (figure(kind)[1][part] as Vector2)


## Shows how the body is now.
func update() -> void:
	if health == null:
		return
	var tint := PackedColorArray()
	var dress := PackedVector4Array()
	for id: String in health.parts:
		var p: BodyHealth.Part = health.parts[id]
		tint.append(color_of(p.left))
		dress.append(Vector4(0.0 if not p.bandaged else 0.5 if p.dirty() else 1.0, 1.0 if p.wounds.any(func(w): return w.splinted) else 0.0,
			p.wounds.reduce(func(most, w): return maxf(most, w.germs), 0.0), 1.0 if id == picked else 0.0))
	_paint.set_shader_parameter("tint", tint)
	_paint.set_shader_parameter("dress", dress)
	_over.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_paint.set_shader_parameter("beat", 0.5 + 0.5 * sin(_time * 5.0))
	if marks and health != null and health.bleeding() > BodyHealth.SEEPS:
		_over.queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(_place())
	draw_mesh(figure(kind)[0], null)


func _draw_marks() -> void:
	if health == null or not marks:
		return
	var r := size.y * 0.021
	for id: String in health.parts:
		if health.bleeding_of(id) < BodyHealth.SEEPS:
			continue
		var at := middle(id) + Vector2(0, sin(_time * 4.0) * r * 0.25)
		for ring: Array in [[1.28, Color(0.08, 0, 0)], [1.0, Color(0.90, 0.06, 0.05)]]:
			var s: float = r * float(ring[0])
			var drop := PackedVector2Array([at + Vector2(0, -s * 2.0)])
			for k in 13:
				var a := lerpf(-0.45, PI + 0.45, k / 12.0)
				drop.append(at + Vector2(cos(a), sin(a)) * s)
			_over.draw_colored_polygon(drop, ring[1])


## The flat picture of a body: [mesh, middles of the parts], in meters, feet at 0.
static func figure(of: String) -> Array:
	if _made.has(of):
		return _made[of]
	var body := Wardrobe._shape("body")
	var c := Wardrobe.catalog()
	var points: PackedVector3Array = body.points[c.kinds.find(of)]
	var names: Array = c.bones
	# The arms a little out from the sides: everything on them turns around the shoulder.
	var arm := {}
	for k in names.size():
		var part := BodyHealth.part_of_bone(names[k])
		if part.begins_with("upper_arm") or part.begins_with("forearm") or part.begins_with("hand"):
			arm[k] = 1.0 if part.ends_with("_l") else -1.0
	var parts := ClothesGuard.parts_of_body()
	var shoulder := _shoulder(body, points, parts)
	var now := _hang(body, points, arm, shoulder)
	var ids := BodyHealth.PARTS.keys()
	var order := []
	var sum := {}
	for t in parts.size():
		var a := now[body.index[t * 3]]
		var b := now[body.index[t * 3 + 1]]
		var d := now[body.index[t * 3 + 2]]
		var n := (b - a).cross(d - a)
		if n.z <= 0.0:
			continue                     # seen from behind
		order.append([a.z + b.z + d.z, t, n.normalized()])
		var weight := n.z
		var was: Array = sum.get(parts[t], [Vector2.ZERO, 0.0])
		var mid := (a + b + d) / 3.0
		sum[parts[t]] = [was[0] + Vector2(mid.x, -mid.y) * weight, was[1] + weight]
	order.sort_custom(func(x, y): return x[0] < y[0])
	var v := PackedVector2Array()
	var color := PackedColorArray()
	var sun := Vector3(-0.35, 0.55, 0.76).normalized()
	for o: Array in order:
		var look := Color(ids.find(parts[o[1]]) / 255.0, clampf((o[2] as Vector3).dot(sun) * 0.62 + 0.38, 0.0, 1.0), 0.0)
		for k in 3:
			var p := now[body.index[o[1] * 3 + k]]
			v.append(Vector2(p.x, -p.y))
			color.append(look)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = color
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var middles := {}
	for id: String in ids:
		middles[id] = sum[id][0] / sum[id][1] if sum.has(id) else Vector2.ZERO
	_made[of] = [mesh, middles]
	return _made[of]


## A place on a part where a wound shows well, from the front and to those who look at their own arms: where it is on the
## skin's picture, and how much of that picture a meter is. As Character.show_wounds() wants it.
static func spot(of: String, part: String) -> Vector3:
	var key := of + part
	if not _spots.has(key):
		var body := Wardrobe._shape("body")
		var points: PackedVector3Array = body.points[Wardrobe.catalog().kinds.find(of)]
		var parts := ClothesGuard.parts_of_body()
		var mid := Vector3.ZERO
		var n := 0
		for t in parts.size():
			if parts[t] == part:
				mid += (points[body.index[t * 3]] + points[body.index[t * 3 + 1]] + points[body.index[t * 3 + 2]]) / 3.0
				n += 1
		mid /= maxf(n, 1.0)
		var out := signf(mid.x) * (1.8 if part.contains("forearm") or part.contains("hand") else 0.55 if part.contains("arm") else 0.0)
		var best := -INF
		for t in parts.size():
			if parts[t] != part:
				continue
			var a := points[body.index[t * 3]]
			var b := points[body.index[t * 3 + 1]]
			var c := points[body.index[t * 3 + 2]]
			var side := (b - a).cross(c - a)
			var good := side.normalized().dot(Vector3(out, 0.0, 1.0).normalized()) * 0.12 - Vector2((a.x + b.x + c.x) / 3.0 - mid.x, (a.y + b.y + c.y) / 3.0 - mid.y).length()
			if good > best and side.length() > 1e-6:
				best = good
				var p := body.uv[body.index[t * 3]]
				var q := body.uv[body.index[t * 3 + 1]]
				var r := body.uv[body.index[t * 3 + 2]]
				var middle_ := (p + q + r) / 3.0
				_spots[key] = Vector3(middle_.x, middle_.y, clampf(sqrt(absf((q - p).cross(r - p)) / side.length()), 0.15, 1.5))
	return _spots[key]


## The left shoulder: the inner end of the upper arm.
static func _shoulder(body: Wardrobe.Shape, points: PackedVector3Array, parts: PackedStringArray) -> Vector3:
	var in_ := INF
	var sum := Vector3.ZERO
	var n := 0
	for round_ in 2:
		for t in parts.size():
			if parts[t] == "upper_arm_l":
				var p := points[body.index[t * 3]]
				if round_ == 0:
					in_ = minf(in_, absf(p.x))
				elif absf(p.x) < in_ + 0.05:
					sum += p
					n += 1
	return sum / maxf(n, 1.0)


static func _hang(body: Wardrobe.Shape, points: PackedVector3Array, arm: Dictionary, shoulder: Vector3) -> PackedVector3Array:
	# How the arm stands in the model: from the shoulder to the far end of the hand.
	var far := shoulder
	for v in points.size():
		if points[v].x * signf(shoulder.x) > far.x * signf(shoulder.x):
			far = points[v]
	var is_out := atan2(absf(far.x - shoulder.x), shoulder.y - far.y)
	var turn := ARMS_OUT - is_out
	var out := points.duplicate()
	for v in points.size():
		var w := 0.0
		var side := 0.0
		for k in 4:
			var b := body.bones[v * 4 + k]
			if arm.has(b):
				w += body.weights[v * 4 + k]
				side = arm[b]
		if w <= 0.0:
			continue
		var s := Vector3(absf(shoulder.x) * side, shoulder.y, shoulder.z)
		out[v] = s + (points[v] - s).rotated(Vector3.BACK, turn * side * w)
	return out
