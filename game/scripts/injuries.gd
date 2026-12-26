class_name Injuries
extends RefCounted
## What is hurt on a zombie and what still works. Only a destroyed brain kills, and a bullet anywhere through the head destroys it. Every joint and every long bone
## takes its own damage; once it is used up, that joint carries nothing any more and hangs loose (see limp_layer.gd).
## Bullets and blows come in through strike(), sharp edges also through chop(). See ZombieShow.shot() and blow().

## Name -> how much it takes. Bullets do as much as the joules they leave behind times how squarely they hit.
const TOUGH := {"brain": 60.0, "neck": 110.0, "spine": 130.0,
	"shoulder": 85.0, "elbow": 50.0, "wrist": 35.0, "hip": 130.0, "knee": 65.0, "ankle": 50.0,
	"upper arm": 80.0, "forearm": 65.0, "thigh": 130.0, "shin": 90.0}
## Joint -> the bone it moves, and how near its middle a bullet has to pass to hit it squarely, meters.
const JOINTS := {"shoulder": ["upperarm", 0.045], "elbow": ["lowerarm", 0.036], "wrist": ["hand", 0.030],
	"hip": ["thigh", 0.050], "knee": ["calf", 0.050], "ankle": ["foot", 0.040]}
## Long bone -> from where to where, and the joint that hangs loose when it is broken.
const SHAFTS := {"upper arm": ["upperarm", "lowerarm", "shoulder"], "forearm": ["lowerarm", "hand", "elbow"],
	"thigh": ["thigh", "calf", "hip"], "shin": ["calf", "foot", "knee"]}
const BONE := 0.017                  ## how near the middle of a limb the bone itself is hit, meters
const BONE_SHARE := 0.75             ## of the energy, when a bullet breaks through bone
const FLESH_SHARE := 0.22            ## and through flesh alone
const CORD := 0.024                  ## how near the spine
const THROUGH_HEAD := 0.03           ## a bullet that goes this far through the head, face and jaw too, kills. Less is a graze.
const BRAIN := 0.066                 ## the brain's radius for someone 1.75 m tall

## Joules of a sharp edge it takes to cut through, blow after blow on the same bone. Half of it once the bone is broken.
## A good swing of an axe or a sword has about 100.
const CUT := {"upperarm": 110.0, "lowerarm": 75.0, "hand": 45.0, "thigh": 190.0, "calf": 120.0, "foot": 70.0, "neck_01": 120.0}
const CUT_ORDER := {"arm": ["upperarm", "lowerarm"], "leg": ["thigh", "calf"]}

var toughness := 1.0
var left := {}                       ## "knee_l" -> what it can still take
var broken := {}                     ## the ones used up
var gashes := {}                     ## bone -> joules of sharp edge it has taken
var severed := {}                    ## "arm_l" -> the bone it was cut through, or "head"


func _init(tough := 1.0) -> void:
	toughness = tough
	for part: String in TOUGH:
		if part in ["brain", "neck", "spine"]:
			left[part] = TOUGH[part] * (tough if part != "brain" else 1.0)
		else:
			for s: String in ["_l", "_r"]:
				left[part + s] = TOUGH[part] * tough


## "knee_l" -> "Left knee"
static func say(part: String) -> String:
	if part.ends_with("_l") or part.ends_with("_r"):
		return ("Left " if part.ends_with("_l") else "Right ") + part.left(-2)
	return part.capitalize()


## 0 as new, 1 destroyed.
func damage_of(part: String) -> float:
	var full: float = TOUGH[part.trim_suffix("_l").trim_suffix("_r")] * (toughness if part != "brain" else 1.0)
	return 1.0 - left[part] / full


## Hurts one part. True if that destroyed it just now.
func hurt(part: String, amount: float) -> bool:
	if broken.has(part):
		return false
	left[part] = maxf(left[part] - amount, 0.0)
	if left[part] > 0.0:
		return false
	broken[part] = true
	return true


func dead() -> bool:
	return broken.has("brain") or severed.has("head")


## A sharp edge hit this bone. True if that cut it through. The caller then takes the limb off with sever().
func chop(bone: String, joules: float) -> bool:
	var side := bone.right(2) if bone.ends_with("_l") or bone.ends_with("_r") else ""
	var base := bone.trim_suffix(side) if side != "" else bone
	if not CUT.has(base):
		return false
	gashes[bone] = gashes.get(bone, 0.0) + joules
	var need: float = CUT[base] * toughness
	for shaft: String in SHAFTS:
		if SHAFTS[shaft][0] == base and broken.has(shaft + side):
			need *= 0.5
	return gashes[bone] >= need


func sever(bone: String) -> void:
	if bone == "neck_01":
		severed["head"] = bone
		return
	severed[("arm" if BodyHits.part_of(bone) == "arm" else "leg") + bone.right(2)] = bone


## Is this joint still there?
func attached(joint: String, side: String) -> bool:
	var limb := "arm" if joint in ["shoulder", "elbow", "wrist"] else "leg"
	if not severed.has(limb + "_" + side):
		return true
	return (JOINTS.keys().find(joint) % 3) <= CUT_ORDER[limb].find((severed[limb + "_" + side] as String).left(-2))


## Does this joint still do what it should?
func works(joint: String, side: String) -> bool:
	if broken.has("neck"):
		return false                     # nothing below it gets orders
	if joint in ["hip", "knee", "ankle"] and broken.has("spine"):
		return false
	if broken.has(joint + "_" + side) or not attached(joint, side):
		return false
	for shaft: String in SHAFTS:
		if SHAFTS[shaft][2] == joint and broken.has(shaft + "_" + side):
			return false
	return true


## Can this arm grab and pull?
func arm_works(side: String) -> bool:
	return works("shoulder", side) and works("elbow", side) and not severed.has("arm_" + side)


## Can this leg carry? A leg with only a bad ankle can, badly.
func leg_works(side: String) -> bool:
	return works("hip", side) and works("knee", side) and not severed.has("leg_" + side)


func can_stand() -> bool:
	return leg_works("l") and leg_works("r")


## The topmost joint that hangs loose in each limb: {"arm_l": "elbow", ...}
func limp() -> Dictionary:
	var out := {}
	for s: String in ["l", "r"]:
		for limb: Array in [["arm", "shoulder", "elbow", "wrist"], ["leg", "hip", "knee", "ankle"]]:
			for i in range(1, 4):
				if not attached(limb[i], s):
					break                # cut off: nothing left to hang
				if not works(limb[i], s):
					out[limb[0] + "_" + s] = limb[i]
					break
	return out


## Did a bullet go through the head, wherever in it?
static func through_head(bone: String, a: Vector3, b: Vector3) -> bool:
	return BodyHits.part_of(bone) == "head" and a.distance_to(b) > THROUGH_HEAD


## Something went from a to b (points in the world) through the body part that `bone` moves, and left so many joules.
## Returns {part, damage, destroyed}, for the part that took the most. Part "" is flesh that nothing depends on.
func strike(c: Character, bone: String, a: Vector3, b: Vector3, joules: float) -> Dictionary:
	var at := func(n: String) -> Vector3: return c.bone_place(n).origin
	var part_of := BodyHits.part_of(bone)
	var hits := {}
	if part_of in ["head", "neck"]:
		var brain := c.bone_place("head") * c.brain
		var near := Geometry3D.get_closest_point_to_segment(brain, a, b).distance_to(brain)
		if near < BRAIN * c.tall():
			hits["brain"] = joules
	if part_of in ["head", "neck", "torso"] and not hits.has("brain"):
		if _gap(a, b, at.call("spine_03").lerp(at.call("neck_01"), 0.7), at.call("head")) < CORD:
			hits["neck"] = joules * 0.6
		elif minf(_gap(a, b, at.call("pelvis"), at.call("spine_02")), _gap(a, b, at.call("spine_02"), at.call("neck_01"))) < CORD:
			hits["spine"] = joules * 0.4
	for s: String in ["_l", "_r"]:
		if part_of != "torso" and not bone.ends_with(s):
			continue
		for j: String in JOINTS:
			var p: Vector3 = at.call(JOINTS[j][0] + s)
			var reach: float = JOINTS[j][1] * c.tall()
			var near := Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)
			if near < reach * 1.35:
				hits[j + s] = joules * remap(clampf(near / reach, 0.5, 1.35), 0.5, 1.35, 1.0, 0.35)
		if part_of != "torso":
			for k: String in SHAFTS:
				var from: Vector3 = at.call(SHAFTS[k][0] + s)
				var to: Vector3 = at.call(SHAFTS[k][1] + s)
				if BodyHits.part_of(bone) in ["hand", "foot"] or bone != SHAFTS[k][0] + s:
					continue
				var bone_hit := _gap(a, b, from.lerp(to, 0.12), from.lerp(to, 0.9)) < BONE * c.tall()
				hits[k + s] = joules * (BONE_SHARE if bone_hit else FLESH_SHARE)
	var best := {"part": "", "damage": 0.0, "destroyed": false}
	for part: String in hits:
		# One bullet spends itself once: the joint, if it hit one, or else the bone.
		if hits[part] > best.damage:
			best = {"part": part, "damage": hits[part], "destroyed": false}
	if best.part != "":
		best.destroyed = hurt(best.part, best.damage)
	return best


static func _gap(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float:
	var p := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	return p[0].distance_to(p[1])
