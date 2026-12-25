class_name LadderPose
extends SkeletonModifier3D
## Puts the hands and feet of somebody on a ladder on its rungs, one hand and the other foot at a time.

var on := false
var l := {}                          ## the ladder, see RoofAccess
var node: Node3D                     ## what its places are relative to
var y := 0.0                         ## height of the feet
var weight := 0.0


func _process_modification_with_delta(delta: float) -> void:
	weight = move_toward(weight, 1.0 if on else 0.0, delta * 5.0)
	if weight <= 0.0 or l.is_empty() or not is_instance_valid(node):
		return
	var sk := get_skeleton()
	var from := sk.global_transform.affine_inverse() * node.global_transform
	var inward := Vector3(l["in"].x, 0, l["in"].y)
	var right := inward.cross(Vector3.UP)
	var p := Vector3(l.p.x, 0, l.p.y)
	for side: Array in [["_l", -1.0], ["_r", 1.0]]:
		for hand: bool in [true, false]:
			var odd := (float(side[1]) > 0.0) == hand
			var h := _held(1.80 if hand else 0.42, 1.0 if odd else 0.0)
			var to := p + right * float(side[1]) * (0.17 if hand else 0.12) + Vector3.UP * h - inward * (0.05 if hand else 0.16)
			if not hand:
				to += Vector3.UP * 0.09                 # the ankle, over the rung
			var bend := (right * float(side[1]) * 0.8 - Vector3.UP * 0.6 - inward * 0.3) if hand else (inward + right * float(side[1]) * 0.5)
			_reach(sk, ("upperarm" if hand else "thigh") + String(side[0]), ("lowerarm" if hand else "calf") + String(side[0]),
				("hand" if hand else "foot") + String(side[0]), from * to, (from.basis * bend).normalized())


## Height of the rung that a hand or foot is on, or moving to.
func _held(reach: float, odd: float) -> float:
	var u := ((y + reach - float(l.first)) / float(l.rung) - odd) * 0.5
	var r := floorf(u) + smoothstep(0.55, 1.0, u - floorf(u))
	return float(l.first) + (2.0 * (r - 0.5) + odd) * float(l.rung)


## Bends a limb so that its end comes to `to`.
func _reach(sk: Skeleton3D, upper: String, lower: String, end: String, to: Vector3, bend: Vector3) -> void:
	var a := sk.find_bone(upper)
	var b := sk.find_bone(lower)
	var c := sk.find_bone(end)
	if a < 0 or b < 0 or c < 0:
		return
	var pa := sk.get_bone_global_pose(a)
	var pb := sk.get_bone_global_pose(b)
	var pc := sk.get_bone_global_pose(c)
	to = pc.origin.lerp(to, weight)
	var one := pa.origin.distance_to(pb.origin)
	var two := pb.origin.distance_to(pc.origin)
	var d := to - pa.origin
	var far := clampf(d.length(), absf(one - two) + 0.01, (one + two) * 0.995)
	d = d.normalized()
	var out := (bend - d * bend.dot(d)).normalized()
	var x := (one * one - two * two + far * far) / (2.0 * far)
	var joint := pa.origin + d * x + out * sqrt(maxf(one * one - x * x, 0.0))
	joint = pa.origin + (pb.origin.lerp(joint, weight) - pa.origin).normalized() * one
	var turn := _turn(pb.origin - pa.origin, joint - pa.origin)
	sk.set_bone_global_pose(a, Transform3D(turn * pa.basis, pa.origin))
	pb = sk.get_bone_global_pose(b)
	pc = sk.get_bone_global_pose(c)
	turn = _turn(pc.origin - pb.origin, pa.origin + d * far - pb.origin)
	sk.set_bone_global_pose(b, Transform3D(turn * pb.basis, pb.origin))


static func _turn(a: Vector3, b: Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(), b.normalized()))
