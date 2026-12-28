class_name HoldLayer
extends SkeletonModifier3D
## Lays a move of the chest, arms and hands (such as pistol_aim) over whatever the legs are doing. The chest is
## held steady and tilted to where the player looks, so what is in the hands points there too.

var weight := 0.0                    ## 0: arms swing with the walk. 1: they hold on
var pitch := 0.0                     ## radians up
var moves: AnimationPlayer
var move := ""
var time := 0.0
var pause := 0.0                     ## seconds to stand still, as when an axe bites
var rate := 1.0                      ## how fast the move goes
var _tracks := {}                    ## move -> {bone: track}
var _bones: PackedInt32Array         ## the chest and everything on it, parents first
var _chest := -1
var _below: PackedInt32Array         ## from the root to the chest
var _mag := -1
var _was := {}                       ## bone -> rotation when the move last changed
var _fade := 1.0
var _fade_rate := 5.0
var _now := {}


static func on(c: Character) -> HoldLayer:
	var l := HoldLayer.new()
	l.moves = c.moves
	c.skeleton.add_child(l)
	l._setup()
	return l


func _setup() -> void:
	var sk := get_skeleton()
	_chest = sk.find_bone("spine_03")
	_mag = sk.find_bone("magazine")
	var b := _chest
	while b >= 0:
		_below.insert(0, b)
		b = sk.get_bone_parent(b)
	var todo := [_chest]
	while not todo.is_empty():
		b = todo.pop_front()
		_bones.append(b)
		todo.append_array(sk.get_bone_children(b))


func _tracks_of(m: String) -> Dictionary:
	if not _tracks.has(m):
		var a := moves.get_animation(m)
		var d := {}
		for t in a.get_track_count():
			var bone := get_skeleton().find_bone(a.track_get_path(t).get_concatenated_subnames())
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				d[bone] = t
			elif bone == _mag and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				d["magazine"] = t
		_tracks[m] = d
	return _tracks[m]


## Change to another move. From its start, over so many seconds. `again`: also if it is the one going on now.
func hold(m: String, over := 0.18, again := false) -> void:
	if m == move and not again:
		return
	_was = _now.duplicate()
	_fade = 1.0 if move == "" else 0.0
	_fade_rate = 1.0 / maxf(over, 0.01)
	move = m
	time = 0.0


func length() -> float:
	return moves.get_animation(move).length


func _rotation(m: String, bone: int, at: float) -> Quaternion:
	var d := _tracks_of(m)
	if d.has(bone):
		return moves.get_animation(m).rotation_track_interpolate(d[bone], at)
	return get_skeleton().get_bone_rest(bone).basis.get_rotation_quaternion()


func _magazine_at(m: String, at: float) -> Vector3:
	var d := _tracks_of(m)
	if d.has("magazine"):
		return moves.get_animation(m).position_track_interpolate(d["magazine"], at)
	return get_skeleton().get_bone_rest(_mag).origin


## How far the magazine is out of the gun, in the gun's own axes.
func magazine_out() -> Vector3:
	return _magazine_at(move, time) - get_skeleton().get_bone_rest(_mag).origin if move != "" else Vector3.ZERO


## Where a bone is in a move, in the skeleton's space, with nothing else going on.
func place_in(m: String, bone: String, at := 0.0) -> Transform3D:
	var sk := get_skeleton()
	var b := sk.find_bone(bone)
	var t := Transform3D.IDENTITY
	while b >= 0:
		t = Transform3D(Basis(_rotation(m, b, at)), sk.get_bone_rest(b).origin) * t
		b = sk.get_bone_parent(b)
	return t


func _process(delta: float) -> void:
	if move == "":
		return
	if pause > 0.0:
		pause -= delta
		return
	time += delta * rate
	var a := moves.get_animation(move)
	time = fmod(time, a.length) if a.loop_mode != Animation.LOOP_NONE else minf(time, a.length)
	_fade = minf(_fade + delta * _fade_rate, 1.0)


func _process_modification_with_delta(_delta: float) -> void:
	if move == "" or weight <= 0.0:
		return
	var sk := get_skeleton()
	var ease_in := smoothstep(0.0, 1.0, _fade)
	for b in _bones:
		var q := _rotation(move, b, time)
		if b == _chest:
			# As the move has it, whatever the hips do.
			q = Quaternion.IDENTITY
			for up in _below:
				q *= _rotation(move, up, time)
		if _fade < 1.0 and _was.has(b):
			q = (_was[b] as Quaternion).slerp(q, ease_in)
		_now[b] = q
		if b == _chest:
			var under := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
			q = under.inverse() * Quaternion(Vector3.RIGHT, -pitch) * q
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(q, weight))
	var at := _magazine_at(move, time)
	if _fade < 1.0 and _was.has("magazine"):
		at = (_was["magazine"] as Vector3).lerp(at, ease_in)
	_now["magazine"] = at
	sk.set_bone_pose_position(_mag, at)
