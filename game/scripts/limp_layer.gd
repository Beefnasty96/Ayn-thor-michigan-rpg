class_name LimpLayer
extends SkeletonModifier3D
## Lets the limbs with a destroyed joint hang: below that joint nothing follows the animation any more. The bones
## swing, fall and drag over the ground by their own weight.

const CHAINS := {"arm": ["upperarm", "lowerarm", "hand", "middle_01"], "leg": ["thigh", "calf", "foot", "ball"]}
const FIRST := {"shoulder": 0, "elbow": 1, "wrist": 2, "hip": 0, "knee": 1, "ankle": 2}
const STEP := 1.0 / 90.0
const THICK := 0.045                 ## the middle of a limb stays this far above the ground
const TRUNK := 0.15                  ## and this far from the middle of the body

var _limbs := {}                     ## "leg_l" -> {bones, tip, at, was: PackedVector3Array}
var places: Array[Transform3D] = []  ## every bone as it is drawn, in the skeleton's space
var _left_over := 0.0


static func on(c: Character) -> LimpLayer:
	var l := LimpLayer.new()
	c.skeleton.add_child(l)
	return l


## From Injuries.limp().
func hang(limp: Dictionary) -> void:
	var sk := get_skeleton()
	for limb: String in limp:
		var side := limb.right(2)
		var names: Array = CHAINS[limb.left(-2)].slice(FIRST[limp[limb]])
		if _limbs.has(limb) and _limbs[limb].bones.size() == names.size() - 1:
			continue
		var bones := PackedInt32Array()
		for n: String in names:
			bones.append(sk.find_bone(n + side))
		var at := PackedVector3Array()
		for b in bones:
			at.append(sk.global_transform * (places[b] if not places.is_empty() else sk.get_bone_global_pose(b)).origin)
		var tip := bones[-1]
		bones.resize(bones.size() - 1)
		_limbs[limb] = {"bones": bones, "tip": tip, "at": at, "was": at.duplicate()}


func is_limp(limb: String) -> bool:
	return _limbs.has(limb)


## The world moved under us (see WorldStreamer.origin_shifted).
func shift(by: Vector3) -> void:
	for limb: Dictionary in _limbs.values():
		for i in limb.at.size():
			limb.at[i] -= by
			limb.was[i] -= by


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	_left_over = minf(_left_over + delta, 0.1)
	var steps := int(_left_over / STEP)
	_left_over -= steps * STEP
	for limb: Dictionary in _limbs.values():
		_swing(sk, limb, steps)
		_pose(sk, limb)
	places.resize(sk.get_bone_count())
	for b in places.size():
		places[b] = sk.get_bone_global_pose(b)


func _swing(sk: Skeleton3D, limb: Dictionary, steps: int) -> void:
	var world := sk.global_transform
	var ground := world.origin.y + THICK
	var at: PackedVector3Array = limb.at
	var was: PackedVector3Array = limb.was
	var root := world * sk.get_bone_global_pose(limb.bones[0]).origin
	if at[0].distance_to(root) > 1.5:    # put somewhere else
		var by := root - at[0]
		for i in at.size():
			at[i] += by
			was[i] += by
	var low := world * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
	var high := world * sk.get_bone_global_pose(sk.find_bone("spine_03")).origin
	var from := at[0]
	for k in steps:
		at[0] = from.lerp(root, float(k + 1) / steps)
		for i in range(1, at.size()):
			var v := (at[i] - was[i]) * 0.985
			was[i] = at[i]
			at[i] += v + Vector3.DOWN * Ballistics.GRAVITY * STEP * STEP
		for _pass in 4:
			for i in range(1, at.size()):
				# Keep every bone its length. The upper end gives way less, or the limb would pull the body along.
				var length := _length(sk, limb, i)
				var d := at[i] - at[i - 1]
				var off := d * (1.0 - length / maxf(d.length(), 0.001))
				if i == 1:
					at[i] -= off
				else:
					at[i - 1] += off * 0.35
					at[i] -= off * 0.65
				var mid := Geometry3D.get_closest_point_to_segment(at[i], low, high)
				var out := at[i] - mid
				if out.length() < TRUNK:
					at[i] = mid + out.normalized() * TRUNK
				if at[i].y < ground:
					at[i].y = ground
					was[i] = was[i].lerp(at[i], 0.35)    # it drags
	if steps == 0:
		at[0] = from
	limb.at = at
	limb.was = was


func _length(sk: Skeleton3D, limb: Dictionary, i: int) -> float:
	var b: int = limb.bones[i] if i < limb.bones.size() else limb.tip
	return sk.get_bone_rest(b).origin.length()


func _pose(sk: Skeleton3D, limb: Dictionary) -> void:
	var back := sk.global_transform.affine_inverse()
	for i in limb.bones.size():
		var b: int = limb.bones[i]
		var next: int = limb.bones[i + 1] if i + 1 < limb.bones.size() else limb.tip
		var up := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
		var own := sk.get_bone_pose_rotation(b) if i == 0 else sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var q := up * own
		var now := (q * sk.get_bone_rest(next).origin).normalized()
		var want: Vector3 = (back.basis * (limb.at[i + 1] - limb.at[i])).normalized()
		if want.length() > 0.5 and now.dot(want) > -0.9999:
			q = Quaternion(now, want) * q
		sk.set_bone_pose_rotation(b, up.inverse() * q)
