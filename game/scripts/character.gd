class_name Character
extends Node3D
## A person or a zombie: loads the model from res://characters (made by tools/characters/build.py)
## and plays its moves. All of them share one skeleton, so a move made for one fits the others.
## Like everything in the game it faces -Z; its feet are at the node's origin.

const PEOPLE := ["man", "woman"]
const ZOMBIES := ["zombie_man", "zombie_woman", "zombie_big"]
## Moves that repeat. The others play once and hold their last frame.
const LOOPS := ["idle", "walk", "run", "fall", "pistol_ready", "pistol_aim", "axe_ready", "shovel_ready",
	"limp_l", "limp_r", "crawl", "lie", "stare", "plod", "hunt", "lurch", "thump", "lie_back", "winded", "swim", "tread", "sneak", "creep"]
## Meters per second at which the feet of the walk and the run don't slide, for a
## person 1.75 m tall. Shorter legs take shorter steps.
const PACE := {"person": {"walk": 1.12, "run": 3.61, "limp_l": 1.05, "limp_r": 1.05, "swim": 1.4, "creep": 1.40}, "zombie": {"walk": 0.48, "run": 2.47, "plod": 0.38, "hunt": 1.32, "lurch": 1.12, "limp_l": 0.42, "limp_r": 0.42, "crawl": 0.30}}
const COARSE := 0.22                 ## zombies lose detail at this part of the usual distance: there may be hundreds
const VIEW := 160.0                  ## not drawn farther away than this, meters

var kind := ""
var skeleton: Skeleton3D
var moves: AnimationPlayer
var limp: LimpLayer                  ## once a joint is destroyed
var brain := Vector3(0, 0.09, 0.02)  ## its middle, from the head bone
var cuts := []                       ## where limbs were cut off, see LimbCut
var _hips := 1.0
var bulk := 0.0                      ## how thin (to -1) or heavy (to 1.6) the player's body is against the model
var outfit := {}                     ## what it wears, see Wardrobe
var theme := ""                      ## what a zombie was up to when it happened, as its clothes tell (Wardrobe.random_theme)
var worn := 0.0                      ## how torn and dirty that is, 0 to 1
var look := ""                       ## the same for all that look the same
var _seed := 0
var _owed := 0.0                     ## seconds its moves are behind
var _own: ShaderMaterial             ## this body's own material, once it has wounds
var _asked := ""                     ## the move play() was asked for last
static var _scenes := {}             ## kind -> its file, see _load()
var _paces: Dictionary = PACE.person ## how fast its kind goes in each move
static var _torn: Shader              ## the same with holes and patches in the clothes
static var _materials := {}          ## texture -> material
static var _bare := {}               ## kind -> the model's own mesh
static var _arms := {}               ## look -> its arms alone


## With `clothes` (see Wardrobe) or, without, what this kind usually wears: zombies something at random.
static func create(which: String, clothes = null) -> Character:
	var c := Character.new()
	c._load(which)
	if clothes != null:
		c.wear(clothes)
	elif c.is_zombie():
		var next := Wardrobe.next_look(which)
		c.wear(next.outfit, next.worn, next.seed)
		c.theme = next.theme
	else:
		c.wear(Wardrobe.START[which])
	return c


## Puts these clothes on, and nothing else.
func wear(clothes: Dictionary, how_worn := 0.0, seed_ := 0) -> void:
	outfit = clothes.duplicate()
	worn = how_worn
	_seed = seed_
	look = Wardrobe.key(kind, outfit, worn, _seed)
	body_mesh().mesh = Wardrobe.mesh(kind, outfit, worn, _seed)
	if bulk != 0.0:
		_fill_out()


## BMI -> bulk. The models are of healthy weight.
const BULKS := [[13.0, -1.0], [18.5, -0.45], [22.0, 0.0], [26.0, 0.0], [30.0, 0.40], [40.0, 1.0], [60.0, 1.6]]
## How much wider each part gets with bulk, and how much thinner without.
const FILLS := {"spine_01": [0.42, 0.17], "spine_02": [0.26, 0.12], "spine_03": [0.15, 0.09], "pelvis": [0.26, 0.12], "thigh": [0.26, 0.22], "calf": [0.16, 0.16], "upperarm": [0.30, 0.24],
	"lowerarm": [0.18, 0.18], "neck": [0.22, 0.14], "head": [0.045, 0.03], "clavicle": [0.14, 0.09]}


## Shows how heavy somebody is, clothes and all, in steps nobody sees. True if that changed anything.
func show_weight(bmi: float) -> bool:
	var now := snappedf(Abilities.along(BULKS, bmi), 0.1)
	if is_equal_approx(now, bulk):
		return false
	bulk = now
	wear(outfit, worn, _seed)
	return true


## Moves every corner of the sewn mesh away from the bones it hangs on, or nearer.
func _fill_out() -> void:
	var g := body_mesh()
	var a := g.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	# Of each bone in the skin: where it begins, which way it goes, how long it is, how much it fills out.
	var from := PackedVector3Array()
	var way := PackedVector3Array()
	var long := PackedFloat32Array()
	var much := PackedFloat32Array()
	for i in g.skin.get_bind_count():
		var n: String = g.skin.get_bind_name(i)
		var b := skeleton.find_bone(n) if n != "" else g.skin.get_bind_bone(i)
		n = skeleton.get_bone_name(b)
		var part := n if FILLS.has(n) else n.get_slice("_", 0)
		var p := skeleton.get_bone_global_rest(b).origin
		var to := p + Vector3.UP * 0.15
		var kids := skeleton.get_bone_children(b)
		if part.begins_with("spine") or part == "pelvis" or part == "head" or part == "neck":
			pass                                     # these stand upright
		elif not kids.is_empty():
			to = skeleton.get_bone_global_rest(kids[0]).origin
		from.append(p)
		way.append((to - p).normalized())
		long.append(p.distance_to(to))
		much.append(bulk * float(FILLS[part][0 if bulk > 0.0 else 1]) if FILLS.has(part) else 0.0)
	for q in v.size():
		var off := Vector3.ZERO
		for k in per:
			var w := weights[q * per + k]
			var b := bones[q * per + k]
			if w <= 0.0 or much[b] == 0.0:
				continue
			var d := v[q] - from[b]
			off += (d - way[b] * d.dot(way[b])) * much[b] * w
		v[q] += off
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	m.surface_set_material(0, g.mesh.surface_get_material(0))
	g.mesh = m
	look += " bulk %.1f" % bulk


## The body under the clothes: what bullets hit.
func bare() -> Mesh:
	return _bare[kind]


func _ready() -> void:
	# Hundreds of zombies: those far away or out of view move in coarser steps. Each step is work for the
	# processor and, to bend the skin, for the graphics chip.
	set_process(is_zombie())
	if is_zombie():
		moves.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		# (Left to itself every skeleton asks for an update in every frame, moved or not: Godot gives each one a helper for
		# rag dolls that counts as a layer over its moves. 200 of them were a quarter of the work at the end of a frame.)
		skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		_owed = randf() * 0.1


func _process(delta: float) -> void:
	_owed += delta
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var d := cam.global_position.distance_squared_to(global_position)
		var step := 0.0 if d < 225.0 else 0.03 if d < 1600.0 else 0.06
		if d > 64.0 and not cam.is_position_in_frustum(global_position + Vector3.UP):
			step = 0.25
		if _owed < step:
			return
	advance(_owed)
	_owed = 0.0


## Its moves go on by this many seconds, and with them what lies over the moves (limbs that hang loose).
func advance(by: float) -> void:
	moves.advance(by)
	if limp != null:
		skeleton.advance(by)


func is_zombie() -> bool:
	return kind in ZOMBIES


func _load(which: String) -> void:
	kind = which
	_paces = PACE.zombie if is_zombie() else PACE.person
	name = which.to_pascal_case()
	# (Kept: nobody else holds on to the file, and Godot would read it anew for every zombie that comes.)
	var first := not _scenes.has(which)
	if first:
		_scenes[which] = load("res://characters/%s.glb" % which)
	var model: Node3D = (_scenes[which] as PackedScene).instantiate()
	model.rotation.y = PI                # the file faces +Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	moves = model.find_children("*", "AnimationPlayer", true, false)[0]
	_hips = skeleton.get_bone_global_rest(skeleton.find_bone("thigh_l")).origin.y
	if first:                            # (they all share the moves, and at a change every one of them works out its bones' tracks anew)
		for m in moves.get_animation_list():
			moves.get_animation(m).loop_mode = Animation.LOOP_LINEAR if m in LOOPS else Animation.LOOP_NONE
	for g: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			g.set_surface_override_material(i, _material(g.mesh.surface_get_material(i)))
		g.visibility_range_end = VIEW
		g.visibility_range_end_margin = 5.0
		if is_zombie():
			g.lod_bias = COARSE
	if not _bare.has(which):
		_bare[which] = body_mesh().mesh
	play("idle", 0.0)


## The game's own shader with the model's texture. One for everyone who looks the same.
static func _material(from: BaseMaterial3D) -> ShaderMaterial:
	var tex := from.albedo_texture
	if not _materials.has(tex):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/character.gdshader")
		m.set_shader_parameter("skin", tex)
		m.set_shader_parameter("clothes", preload("res://textures/clothes.jpg"))
		m.set_shader_parameter("wear", preload("res://textures/clothes_wear.png"))
		_materials[tex] = m
	return _materials[tex]


## A bone as it is drawn, in the skeleton's space. (Godot itself forgets what modifiers like LimpLayer did.)
func bone_pose(bone: int) -> Transform3D:
	return limp.places[bone] if limp != null and not limp.places.is_empty() else skeleton.get_bone_global_pose(bone)


## And in the world.
func bone_place(bone: String) -> Transform3D:
	return skeleton.global_transform * bone_pose(skeleton.find_bone(bone))


## Is this bone still on? With `at`, a point in the mesh at rest: is that point?
func has_bone(bone: int, at := Vector3.INF) -> bool:
	for c: Dictionary in cuts:
		if c.below.has(bone) and ((at - c.p).dot(c.n) > 0.0 if at != Vector3.INF else bone != c.bone):
			return false
	return true


## Size against someone 1.75 m tall.
func tall() -> float:
	return _hips / 0.942


## The body with all it wears.
func body_mesh() -> MeshInstance3D:
	for g: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if "body" in g.name.to_lower():
			return g
	return null


## Bullet holes, as the shader wants them. From the first one on, this body has a material of its own.
func show_wounds(wounds: Array[Vector4]) -> void:
	_be_own()
	var all := wounds.duplicate()
	all.resize(12)
	_own.set_shader_parameter("wounds", PackedVector4Array(all))
	_own.set_shader_parameter("wound_count", wounds.size())


func _be_own() -> void:
	if _own == null:
		var g := body_mesh()
		_own = g.get_surface_override_material(0).duplicate()
		g.set_surface_override_material(0, _own)


## Dirt, blood, holes and patches on its clothes: what ClothesCare.look() says.
func show_care(how: Array) -> void:
	_be_own()
	_own.set_shader_parameter("care", how[0])
	var plain: Shader = preload("res://shaders/character.gdshader")
	if how[1].is_empty():
		_own.shader = plain
		return
	if _torn == null:
		_torn = Shader.new()
		_torn.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define TORN")
	_own.shader = _torn
	_own.set_shader_parameter("rip_count", how[1].size())
	var at: PackedVector4Array = how[1].duplicate()
	var what: PackedVector4Array = how[2].duplicate()
	at.resize(ClothesCare.MOST_MARKS)
	what.resize(ClothesCare.MOST_MARKS)
	_own.set_shader_parameter("rips", at)
	_own.set_shader_parameter("rip_what", what)
	_own.set_shader_parameter("patch_color", PackedVector4Array(Sewing.CLOTH.values().map(func(c): return Vector4(c.rgb.r, c.rgb.g, c.rgb.b, 1.0))))


## Does it have any, or had it?
func marked() -> bool:
	return _own != null


func cast_shadows(on: bool) -> void:
	for g: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What the player sees of their own body in first person: the arms alone, always in front of the world.
func only_arms() -> void:
	moves.active = false
	var g := body_mesh()
	var mat: ShaderMaterial = g.get_surface_override_material(0).duplicate()
	mat.set_shader_parameter("in_hand", true)
	g.set_surface_override_material(0, mat)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.extra_cull_margin = 4.0            # it moves with the camera
	sleeves_of(self)


## These arms get the sleeves and gloves `who` wears.
func sleeves_of(who: Character) -> void:
	if not _arms.has(who.look):
		if _arms.size() > 12:
			_arms.clear()
		_arms[who.look] = _cut_arms(who.body_mesh())
	outfit = who.outfit
	look = who.look
	body_mesh().mesh = _arms[look]


func _cut_arms(g: MeshInstance3D) -> ArrayMesh:
	return only(g, ["arm", "hand"])


## The mesh with nothing left but these parts of the body (BodyHits.part_of).
func only(g: MeshInstance3D, parts: Array, side := "") -> ArrayMesh:
	var a := g.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var count: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / count
	var arm := []
	for i in g.skin.get_bind_count():
		var n: String = g.skin.get_bind_name(i)
		if n == "":
			n = skeleton.get_bone_name(g.skin.get_bind_bone(i))
		arm.append(BodyHits.part_of(n) in parts and n.ends_with(side))
	var keep := PackedByteArray()
	keep.resize(count)
	for v in count:
		var w := 0.0
		for k in per:
			if arm[bones[v * per + k]]:
				w += weights[v * per + k]
		keep[v] = 1 if w > 0.5 else 0
	var out := PackedInt32Array()
	var off := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var stays := keep[index[t]] and keep[index[t + 1]] and keep[index[t + 2]]
		(out if stays else off).append_array([index[t], index[t + 1], index[t + 2]])
	a[Mesh.ARRAY_INDEX] = out
	_close(a, off)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return m


## Lids on what was cut open when the triangles `off` were taken away, one for each side of the body.
static func _close(a: Array, off: PackedInt32Array) -> void:
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var near := {}                       # corners at the cut: the rest needs no looking at
	for i in off:
		near[at[i].snappedf(0.0002)] = true
	var gone := {}
	for t in range(0, off.size(), 3):
		for k in 3:
			gone[[at[off[t + (k + 1) % 3]].snappedf(0.0002), at[off[t + k]].snappedf(0.0002)]] = true
	var rims := {}                       # side -> [from, to, from, to, ...]
	for t in range(0, index.size(), 3):
		for k in 3:
			var i := index[t + k]
			var j := index[t + (k + 1) % 3]
			var p := at[i].snappedf(0.0002)
			if near.has(p) and gone.has([p, at[j].snappedf(0.0002)]):
				rims.get_or_add(signf(at[i].x), []).append_array([i, j])
	for side: float in rims:
		var middle := Vector3.ZERO
		for i: int in rims[side]:
			middle += at[i] / rims[side].size()
		var out := Vector3.ZERO
		for e in range(0, rims[side].size(), 2):
			out += (at[rims[side][e + 1]] - middle).cross(at[rims[side][e]] - middle)
		out = -out.normalized()          # (front faces go around the other way here)
		# In the color of what is worn a little further along the limb, not of the hem that hangs over it.
		var like := 0
		var best := INF
		for i in index:
			var d := at[i].distance_squared_to(middle - out * 0.2)
			if d < best:
				best = d
				like = i
		for e in range(0, rims[side].size(), 2):
			var i: int = rims[side][e]
			var j: int = rims[side][e + 1]
			index.append_array([_twin(a, j, at[j], out, like), _twin(a, i, at[i], out, like), _twin(a, i, middle + out * 0.02, out, like)])
	a[Mesh.ARRAY_INDEX] = index


## One more corner that moves like corner `i` and looks like corner `like`. Returns its number.
static func _twin(a: Array, i: int, at: Vector3, normal: Vector3, like: int) -> int:
	var count: int = a[Mesh.ARRAY_VERTEX].size()
	for what in Mesh.ARRAY_INDEX:
		if a[what] == null:
			continue
		var list: Variant = a[what]
		var each: int = list.size() / count
		for k in each:
			list.append(list[(i if what in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] else like) * each + k])
		a[what] = list
	a[Mesh.ARRAY_VERTEX][count] = at
	if a[Mesh.ARRAY_NORMAL] != null:
		a[Mesh.ARRAY_NORMAL][count] = normal
	return count


func play(move: String, blend := 0.2, speed := 1.0) -> void:
	# (Hundreds of zombies ask for the move they are in already, every frame.)
	if move != _asked or not moves.is_playing():
		_asked = move
		if moves.assigned_animation != move:
			moves.play(move, blend)
		elif not moves.is_playing() and move in LOOPS:
			moves.play(move)
	moves.speed_scale = speed


## Play a move from its start, also when it is the one that just ended.
func act(move: String, blend := 0.12) -> void:
	if moves.assigned_animation == move:
		moves.stop()
	_asked = ""
	moves.speed_scale = 1.0
	moves.play(move, blend)


## One of the moves that go somewhere, as fast as it goes.
func pace(move: String, speed: float, blend := 0.25) -> void:
	play(move, blend, clampf(speed / (float(_paces[move]) * _hips / 0.942), 0.55, 1.9))


## Stand, walk or run to match how fast it is going. Going backward plays the steps in reverse.
func go(speed: float, backward := false) -> void:
	if speed < 0.15:
		play("idle", 0.25)
		return
	var pace: Dictionary = PACE.zombie if is_zombie() else PACE.person
	var tall := _hips / 0.942
	var walk: float = pace.walk * tall
	var run: float = pace.run * tall
	var move := "walk" if speed < sqrt(walk * run) else "run"
	var rate := clampf(speed / (walk if move == "walk" else run), 0.5, 2.3)
	play(move, 0.2, -rate if backward else rate)
