class_name GunHands
extends SkeletonModifier3D
## Holds a long gun: puts it to the shoulder and both hands where they belong on it, whatever gun it is and whatever is on it. The arms
## bend for that by themselves (two bones and a hand each), so nothing about it is recorded as a move. Runs after HoldLayer, which
## has the chest and the look up and down.

## A hand in its own axes, at rest beside the body: where the fingers point, where the palm looks, and where the thumb is.
const REST := {"l": [Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)], "r": [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]}
const PALM := 0.072                  ## from the wrist to the middle of the palm
const THICK := 0.021                 ## and from there to its skin
## How far the finger bones bend.
const CURLS := {"under": [0.45, 0.75, 0.5], "fist": [1.1, 1.25, 0.8], "round": [0.7, 0.9, 0.6], "flat": [0.25, 0.3, 0.2]}

var hold: HoldLayer
var weight := 0.0
var raised := 1.0                    ## 0: carried low, 1: at the shoulder
var gun := Transform3D.IDENTITY      ## where the gun is at the shoulder, in the skeleton, when the chest stands as in "pistol_aim"
var low := Transform3D.IDENTITY      ## the same when it is carried
var moved := Transform3D.IDENTITY    ## how reloading tilts it, in its own space
var grip := Transform3D.IDENTITY     ## how the right hand holds it, see GunModel.right
var left := Transform3D.IDENTITY     ## the left hand in the gun's space
var left_curl := "under"
var left_on := 1.0                   ## 0: as the move has it
var right := Transform3D.IDENTITY    ## the right hand in the gun's space, if it is somewhere else ...
var right_away := 0.0                ## ... by so much
var model: Node3D                    ## follows the gun
var now := Transform3D.IDENTITY      ## where the gun is, in the skeleton
var _arm := {}
var _chest := -1
var _chest_was := Transform3D.IDENTITY
var _weapon := Transform3D.IDENTITY  ## from the right hand to what it holds
var _rest := {}                      ## bone -> its place at rest


static func on(c: Character, hold_: HoldLayer) -> GunHands:
	var h := GunHands.new()
	h.hold = hold_
	c.skeleton.add_child(h)
	h._setup()
	return h


func _setup() -> void:
	var sk := get_skeleton()
	_chest = sk.find_bone("spine_03")
	for side: String in ["l", "r"]:
		_arm[side] = ["upperarm_", "lowerarm_", "hand_", "middle_01_", "middle_02_", "middle_03_"].map(func(b): return sk.find_bone(b + side))
		for b: int in _arm[side]:
			_rest[b] = sk.get_bone_global_rest(b)
	_weapon = sk.get_bone_global_rest(_arm.r[2]).affine_inverse() * sk.get_bone_global_rest(sk.find_bone("weapon_r"))
	_chest_was = hold.place_in("pistol_aim", "spine_03")


## The shoulder a butt goes to, in the skeleton.
func shoulder() -> Vector3:
	var sk := get_skeleton()
	return hold.place_in("pistol_aim", "spine_03") * (sk.get_bone_global_rest(_chest).affine_inverse() * sk.get_bone_global_rest(_arm.r[0]).origin)


## A hand whose fingers point along f and whose palm looks along n, with the middle of its palm at p. Everything in the gun's space.
func hand(side: String, p: Vector3, f: Vector3, n: Vector3) -> Transform3D:
	n = n.normalized()
	f = (f - n * f.dot(n)).normalized()
	var t := n.cross(f) if side == "l" else f.cross(n)
	var r: Array = REST[side]
	var turn := Basis(f, n, t) * Basis(r[0], r[1], r[2]).transposed()
	return Transform3D(turn * (_rest[_arm[side][2]] as Transform3D).basis.orthonormalized(), p - f * PALM - n * THICK)


## Where the right hand is that holds the gun, in the gun's space.
func at_grip() -> Transform3D:
	return grip * _weapon.affine_inverse()


func _process_modification_with_delta(_delta: float) -> void:
	if weight <= 0.0 or model == null:
		return
	var sk := get_skeleton()
	var chest := sk.get_bone_global_pose(_chest)
	var way := chest * _chest_was.affine_inverse()
	var rel := low.interpolate_with(gun, smoothstep(0.0, 1.0, raised))
	now = way * rel * moved
	model.transform = now
	var r := at_grip()
	if right_away > 0.0:
		r = r.interpolate_with(right, right_away)
	_reach("r", now * r, Vector3(-0.75, -0.75, -0.25))
	if left_on > 0.0:
		_reach("l", now * left, Vector3(0.45, -1.0, 0.0), left_on)
		_bend("l", CURLS[left_curl], left_on)


## Shoulder, elbow and wrist: the hand comes to `to`, the elbow points along `pole`.
func _reach(side: String, to: Transform3D, pole: Vector3, much := 1.0) -> void:
	var sk := get_skeleton()
	much *= weight
	var b: Array = _arm[side]
	var up := sk.get_bone_global_pose(b[0])
	var low_ := sk.get_bone_global_pose(b[1])
	var wrist := sk.get_bone_global_pose(b[2])
	var a := up.origin.distance_to(low_.origin)
	var c := low_.origin.distance_to(wrist.origin)
	var goal := wrist.origin.lerp(to.origin, much)
	var line := goal - up.origin
	var d := clampf(line.length(), absf(a - c) + 0.01, a + c - 0.002)
	line = line.normalized()
	var out := (pole - line * pole.dot(line)).normalized()
	var along := (a * a - c * c + d * d) / (2.0 * d)
	var elbow := up.origin + line * along + out * sqrt(maxf(a * a - along * along, 0.0))
	var end := up.origin + line * d
	if much < 1.0:
		elbow = up.origin + (low_.origin.lerp(elbow, much) - up.origin).normalized() * a
	var turn := Quaternion((low_.origin - up.origin).normalized(), (elbow - up.origin).normalized())
	sk.set_bone_global_pose(b[0], Transform3D(Basis(turn) * up.basis, up.origin))
	low_ = sk.get_bone_global_pose(b[1])
	wrist = sk.get_bone_global_pose(b[2])
	var way := (end - elbow).normalized()
	var fore := Basis(Quaternion((wrist.origin - low_.origin).normalized(), way)) * low_.basis
	var goal_basis := Basis(wrist.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), much))
	# The forearm turns along with the hand.
	var natural := fore * low_.basis.inverse() * wrist.basis
	var q := (goal_basis * natural.inverse()).get_rotation_quaternion()
	var twist := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(way), q.w)
	fore = Basis(way, wrapf(twist, -PI, PI) * 0.6) * fore
	sk.set_bone_global_pose(b[1], Transform3D(fore, low_.origin))
	sk.set_bone_global_pose(b[2], Transform3D(goal_basis, sk.get_bone_global_pose(b[2]).origin))


func _bend(side: String, curls: Array, much: float) -> void:
	var sk := get_skeleton()
	var r: Array = REST[side]
	var axis := (r[0] as Vector3).cross(r[1])
	for k in 3:
		var b: int = _arm[side][3 + k]
		var own := ((_rest[b] as Transform3D).basis.inverse() * axis).normalized()
		var q := sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(own, curls[k])
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(q, much * weight))
