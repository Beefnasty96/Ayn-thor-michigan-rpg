class_name WornLooks
extends Node
## What the player wears on their back and their belt, for whoever sees them from outside: the pack, with a sleeping bag strapped to it, a vest, a bag round the hips, the long weapon across the back
## and the small ones left and right on the belt (Carry.SLOTS). The models are those the things have where they lie (ItemLooks);
## they hang on the bones of the chest and the hips. A weapon that is in the hands is not on the body meanwhile.

const BACK := 0.105                  ## meters from the bone of the chest to the skin of the back
const HIP := 0.075                   ## ... and from the joint of a thigh to the outside of the hip
const LEAN := Vector3(-0.38, 0.925, 0.0)      ## how a long weapon lies across the back: its head over the right shoulder
## What hangs on the belt with its far end up: a pistol's grip, a hatchet's head. The number is where its z looks then, 1 forward, -1 back,
## so that the grip and the blade look to the rear.
const HEAD_UP := {"pistol": 1.0, "glock_17": 1.0, "glock_21": 1.0, "hatchet": 1.0}

const VEST := 0.12                   ## the foot of a vest over the joint of the hips ...
const WAIST := -0.06                 ## ... and that of a belt

var player: Player
var carry: Carry
var shown := []                      ## [the item, its model], ...
var _body: Character
var _holders := []


func setup(player_: Player, carry_: Carry) -> void:
	player = player_
	carry = carry_
	carry.changed.connect(dress)


func _process(_delta: float) -> void:
	if not is_instance_valid(player.body):
		return
	if player.body != _body:
		dress()
	for s: Array in shown:
		if not is_instance_valid(s[1]):
			continue
		if Guns.is_gun(s[0].id):
			(s[1] as Node3D).visible = not (player.gun != null and player.gun.out and is_same(player.gun.item, s[0]))
			continue
		for a: Array in player._arms():
			if a[0] == s[0].id or (a[0] == "shovel" and s[0].id in Gear.DIGS):
				(s[1] as Node3D).visible = not a[1].out


## Again after something was put on or taken off, and for another body. (A body looks along +z, its left is +x.)
func dress() -> void:
	for h in _holders:                    # (untyped: those of a body that is gone are gone, too)
		if is_instance_valid(h):
			h.queue_free()
	_holders = []
	shown = []
	_body = player.body if is_instance_valid(player.body) else null
	if _body == null or _body.skeleton == null:
		return
	var sk := _body.skeleton
	var chest := sk.find_bone("spine_03")
	var hips := sk.find_bone("pelvis")
	var thigh := sk.find_bone("thigh_l")
	if chest < 0 or hips < 0 or thigh < 0:
		return
	var chest_at := sk.get_bone_global_rest(chest).origin
	var hips_at := sk.get_bone_global_rest(hips).origin
	var back := chest_at.z - BACK - (0.035 if not carry.worn("chest").is_empty() else 0.0)
	# The pack stands on its foot against the back, its front to the rear.
	var deep := 0.0
	var pack := carry.worn("pack")
	if not pack.is_empty():
		deep = (ItemLooks.of(pack).box as AABB).size.z
		# (A tall one reaches further down, unless something hangs there.)
		var low: float = 0.05 - (0.0 if carry.worn("waist").get("id", "") == "butt_pack" else clampf((ItemLooks.of(pack).box as AABB).size.y - 0.56, 0.0, 0.14))
		_hang(chest, pack, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, hips_at.y + low, back - deep * 0.5)))
		_bedroll(chest, pack, Vector3(0.0, hips_at.y + low, back - deep * 0.5), (ItemLooks.of(pack).box as AABB).size.y)
	# A vest or a rig sits on the chest, a bag round the hips: both are made round a body (GearMaker), a little bigger than most.
	var vest := carry.worn("chest")
	if not vest.is_empty():
		_wrap(chest, vest, Vector3(0.0, hips_at.y + VEST, chest_at.z + 0.012))
	elif not pack.is_empty():
		var army: bool = pack.id in ["assault_pack", "molle_ruck", "alice_pack", "army_duffel", "medic_bag", "haversack"]
		if not pack.id in ["sling_bag", "haversack", "army_duffel", "gas_mask_bag"]:
			_wrap(chest, {"id": "pack_straps", "v": 1 if army else 0}, Vector3(0.0, hips_at.y + VEST, chest_at.z + 0.012))
			shown.pop_back()
	var waist := carry.worn("waist")
	if not waist.is_empty():
		_wrap(hips, waist, Vector3(0.0, hips_at.y + WAIST, hips_at.z + 0.012))
	# The long weapon lies flat on the back, or on the pack.
	var long := carry.worn("back")
	if not long.is_empty():
		var box: AABB = ItemLooks.of(long).box
		var along := LEAN.normalized()
		var b := Basis(along, Vector3.FORWARD, along.cross(Vector3.FORWARD))
		_hang(chest, long, Transform3D(b, Vector3(0.0, chest_at.y + 0.02, back - deep * 0.9 - 0.012 - box.size.y * 0.5) - b * box.get_center()))
	# What is on the belt hangs down along the thighs, the first on the left.
	for q in 2:
		var it := carry.worn(["belt1", "belt2"][q])
		if it.is_empty():
			continue
		var box: AABB = ItemLooks.of(it).box
		var along := Vector3.UP if HEAD_UP.has(it.id) else Vector3.DOWN
		var front := Vector3.BACK * float(HEAD_UP.get(it.id, 1.0))
		var b := Basis(along, front.cross(along), front)
		var out := Vector3.RIGHT * (1.0 if q == 0 else -1.0)
		var mid := Vector3(0.0, hips_at.y + 0.04 - box.size.x * 0.5, hips_at.z - 0.01) + out * (sk.get_bone_global_rest(thigh).origin.x + HIP + box.size.y * 0.5)
		_hang(hips, it, Transform3D(b, mid - b * box.get_center()))


## A sleeping bag or a pad that is in the pack is strapped on under it, for everybody to see.
func _bedroll(chest: int, pack: Dictionary, foot: Vector3, high: float) -> void:
	for id: String in ["sleeping_bag", "foam_pad", "army_mat", "winter_bag", "sleep_system", "mummy_bag", "wool_blanket", "kids_bag"]:
		for it: Dictionary in pack.get("holds", []):
			if it.id == id:
				var box: AABB = ItemLooks.of(it).box
				var on_top: bool = carry.worn("waist").get("id", "") == "butt_pack"
				_hang(chest, it, Transform3D(Basis(Vector3.UP, PI), foot + Vector3(0.0, high - 0.02 if on_top else -box.size.y + 0.01, 0.0)))
				return


## What goes round the body, as it was made round its middle (a thing by itself is put on its foot and in its center).
func _wrap(bone: int, it: Dictionary, middle: Vector3) -> void:
	_hang(bone, it, Transform3D(Basis.IDENTITY, middle) * (ItemLooks.of(it).get("moved", Transform3D.IDENTITY) as Transform3D).affine_inverse())


## to: where it is on a body that stands at rest.
func _hang(bone: int, it: Dictionary, to: Transform3D) -> void:
	var look := ItemLooks.of(it)
	var holder := BoneAttachment3D.new()
	_body.skeleton.add_child(holder)
	holder.bone_idx = bone
	var g := MeshInstance3D.new()
	g.mesh = look.mesh
	g.material_override = Laid.material(look, "out")
	g.transform = _body.skeleton.get_bone_global_rest(bone).affine_inverse() * to * (look.turn as Transform3D)
	holder.add_child(g)
	_holders.append(holder)
	shown.append([it, g])
