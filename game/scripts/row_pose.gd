class_name RowPose
extends LadderPose
## Sits somebody down in a boat and puts both hands on the paddle, or one hand on the rope they pull a boat by.
## All places are in the space of `node`, the boat.

enum { SIT, ROPE }

var mode := SIT
var left := Vector3.ZERO             ## where the hands are
var right := Vector3.ZERO
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var knees := 0.5                     ## how far they point out to the sides
var twist := 0.0                     ## of the upper body, radians to the left
var lean := 0.0                      ## forward
var tip := 0.0                       ## to the right
var hidden_feet := false             ## they are under the deck, and would stick out of it
var headless := false                ## in first person the eyes are where the head is


func _process_modification_with_delta(delta: float) -> void:
	weight = move_toward(weight, 1.0 if on else 0.0, delta * 6.0)
	if weight <= 0.0 or not is_instance_valid(node):
		return
	var sk := get_skeleton()
	var from := sk.global_transform.affine_inverse() * node.global_transform
	if mode == ROPE:
		_reach(sk, "upperarm_r", "lowerarm_r", "hand_r", from * right, from.basis * Vector3(0.5, -0.8, 0.4))
		return
	for side: Array in [["_l", -1.0, 0], ["_r", 1.0, 1]]:
		_reach(sk, "thigh" + String(side[0]), "calf" + String(side[0]), "foot" + String(side[0]), from * feet[side[2]],
			(from.basis * Vector3(float(side[1]) * knees, 1.0, 0.1)).normalized())
		if hidden_feet:
			_shrink(sk, "foot" + String(side[0]))
	# The back bends in three places, the head stays level.
	var turn := Basis.from_euler(Vector3(-lean, twist, -tip) / 3.0 * weight)
	for bone: String in ["spine_01", "spine_02", "spine_03"]:
		_turn_bone(sk, bone, from.basis * turn * from.basis.inverse())
	_turn_bone(sk, "neck_01", from.basis * Basis.from_euler(Vector3(lean * 0.8, -twist * 0.8, tip) * weight) * from.basis.inverse())
	if headless:
		_shrink(sk, "head")
	_reach(sk, "upperarm_l", "lowerarm_l", "hand_l", from * left, from.basis * Vector3(-0.8, -0.7, 0.2))
	_reach(sk, "upperarm_r", "lowerarm_r", "hand_r", from * right, from.basis * Vector3(0.8, -0.7, 0.2))


static func _turn_bone(sk: Skeleton3D, bone: String, by: Basis) -> void:
	var b := sk.find_bone(bone)
	if b < 0:
		return
	var p := sk.get_bone_global_pose(b)
	sk.set_bone_global_pose(b, Transform3D(by * p.basis, p.origin))


static func _shrink(sk: Skeleton3D, bone: String) -> void:
	var b := sk.find_bone(bone)
	var p := sk.get_bone_global_pose(b)
	sk.set_bone_global_pose(b, Transform3D(p.basis.scaled(Vector3.ONE * 0.01), p.origin))
