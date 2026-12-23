class_name SeveredLimb
extends MeshInstance3D
## A limb that was cut off: falls, tumbles, and lies there a while. Two joined points are all it needs.

const LIE := 45.0                    ## seconds
const STEP := 1.0 / 90.0

var _a: Vector3                      ## the cut end
var _b: Vector3                      ## the far end
var _a_was: Vector3
var _b_was: Vector3
var _way: Vector3                    ## from one to the other when it was cut
var _thick := 0.045
var _floor := -INF
var _age := 0.0
var _left_over := 0.0


## `piece` is from LimbCut.cut(). `push` is how fast the blow sends it off.
static func drop(parent: Node, streamer: WorldStreamer, piece: Dictionary, push: Vector3, thick: float) -> SeveredLimb:
	var l := SeveredLimb.new()
	l.mesh = piece.mesh
	parent.add_child(l)
	for i in piece.materials.size():
		l.set_surface_override_material(i, piece.materials[i])
	l._thick = thick
	l._a = piece.at
	l._b = piece.tip
	l._way = l._b - l._a
	l._a_was = l._a - (push + Vector3.UP * 0.8) * STEP
	l._b_was = l._b - push * 0.4 * STEP
	l.global_position = l._a
	l._find_floor(streamer)
	streamer.origin_shifted.connect(l._shift)
	return l


func _find_floor(streamer: WorldStreamer) -> void:
	var q := PhysicsRayQueryParameters3D.create(_a + Vector3.UP * 0.2, _a + Vector3.DOWN * 8.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_floor = hit.position.y if not hit.is_empty() else _a.y - 8.0
	var s := streamer.surface_at(streamer.to_world(_a), _a.y)
	if not s.is_empty() and absf(float(s[0]) - _floor) < 0.3:
		_floor = maxf(_floor, float(s[0]))   # the road drawn just above the ground


func _shift(by: Vector3) -> void:
	_a -= by
	_b -= by
	_a_was -= by
	_b_was -= by
	_floor -= by.y
	global_position -= by


func resting() -> bool:
	return maxf(_a.distance_to(_a_was), _b.distance_to(_b_was)) < 0.0004 and _age > 0.5


func _process(delta: float) -> void:
	_age += delta
	if _age > LIE:
		queue_free()
		return
	if resting():
		return
	_left_over = minf(_left_over + delta, 0.1)
	while _left_over >= STEP:
		_left_over -= STEP
		var a := _a + (_a - _a_was) * 0.997 + Vector3.DOWN * Ballistics.GRAVITY * STEP * STEP
		var b := _b + (_b - _b_was) * 0.997 + Vector3.DOWN * Ballistics.GRAVITY * STEP * STEP
		_a_was = _a
		_b_was = _b
		var off := (b - a) * (1.0 - _way.length() / maxf((b - a).length(), 0.001)) * 0.5
		_a = a + off
		_b = b - off
		if _a.y < _floor + _thick:
			_a.y = _floor + _thick
			_a_was = _a - (_a - _a_was) * Vector3(0.7, 0.0, 0.7)
		if _b.y < _floor + _thick:
			_b.y = _floor + _thick
			_b_was = _b - (_b - _b_was) * Vector3(0.7, 0.0, 0.7)
		if absf(_a.y - _b.y) > _way.length() * 0.6 and minf(_a.y, _b.y) <= _floor + _thick:
			# Nothing stays standing on its end.
			var upper := Vector3(_way.z, 0, -_way.x).normalized() if Vector2(_way.x, _way.z).length() > 0.01 else Vector3.RIGHT
			if _a.y > _b.y:
				_a += upper * 0.0006
			else:
				_b += upper * 0.0006
	var now := (_b - _a).normalized()
	var was := _way.normalized()
	if was.dot(now) > -0.9999:
		global_transform = Transform3D(Basis(Quaternion(was, now)), _a)
