class_name DrivePose
extends RowPose
## Sits somebody behind a steering wheel with both hands around its rim.

var rim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]       ## where the hands hold it, in the space of `node`: left, right
var wheel := Transform3D.IDENTITY                            ## its middle, z towards the driver

const PALM := 0.07                   ## from the wrist to the middle of the palm
const CURL := [0.75, 1.15, 0.85]     ## how far the fingers bend at each joint


func _process_modification_with_delta(delta: float) -> void:
	for k in 2:
		var out := (rim[k] - wheel.origin).slide(wheel.basis.z).normalized()
		var wrist := rim[k] + wheel.basis.z * PALM + out * 0.028
		if k == 0:
			left = wrist
		else:
			right = wrist
	super(delta)
	if weight <= 0.0 or not is_instance_valid(node):
		return
	var sk := get_skeleton()
	var from := sk.global_transform.basis.inverse() * node.global_transform.basis
	for k in 2:
		_grip(sk, k, from)


## The palm on the outside of the rim, the thumb up along it, and the fingers over its far side.
func _grip(sk: Skeleton3D, k: int, from: Basis) -> void:
	var s := "_l" if k == 0 else "_r"
	var hand := sk.find_bone("hand" + s)
	var finger := sk.find_bone("middle_01" + s)
	if hand < 0 or finger < 0:
		return
	var mirror := -1.0 if k == 0 else 1.0
	var rest := sk.get_bone_global_rest(hand)
	# How the hand hangs down at rest: along the fingers, to the thumb (forward), and out of the palm (to the body).
	var f0 := (sk.get_bone_global_rest(finger).origin - rest.origin).normalized()
	var t0 := Vector3.BACK.slide(f0).normalized()
	var p0 := t0.cross(f0) * mirror
	var inward := (from * (wheel.origin - rim[k]).slide(wheel.basis.z)).normalized()
	var f := (from * -wheel.basis.z + inward * 0.25).normalized()
	var p := inward.slide(f).normalized()
	var t := f.cross(p) * mirror
	var b := Basis(f, p, t) * Basis(f0, p0, t0).inverse() * rest.basis
	sk.set_bone_global_pose(hand, Transform3D(b.orthonormalized(), sk.get_bone_global_pose(hand).origin))
	for q in 3:
		_turn_bone(sk, "middle_0%d%s" % [q + 1, s], Basis(t, CURL[q] * mirror))
