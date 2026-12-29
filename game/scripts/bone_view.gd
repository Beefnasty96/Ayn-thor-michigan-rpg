class_name BoneView
extends MeshInstance3D
## X-ray: draws a zombie's skeleton through its body and through walls. Bones and joints go from white to red as they
## take damage, and are black once destroyed.

static var shown := false:
	set(on):
		shown = on
		if on:                           # (made when somebody first wants to see them: hundreds of zombies come and go without)
			for z: ZombieShow in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("zombies"):
				if not z.has_meta("bones") and z.actor != null:
					BoneView.on(z)
		for v: BoneView in _all:
			v.visible = on
			v.set_process(on)            # (hundreds of zombies: none of them asks every frame whether it is shown)
static var _all: Array[BoneView] = []

const NEXT := {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head",
	"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf", "calf": "foot", "foot": "ball"}
const JOINT_OF := {"upperarm": "shoulder", "lowerarm": "elbow", "hand": "wrist", "thigh": "hip", "calf": "knee", "foot": "ankle"}
const SHAFT_OF := {"upperarm": "upper arm", "lowerarm": "forearm", "thigh": "thigh", "calf": "shin"}

var _actor: Character
var _hurt: Injuries
var _bones := []                     ## [bone, next bone, joint part or "", bone part or "", thickness]


static func on(z: ZombieShow) -> BoneView:
	var v := BoneView.new()
	v._actor = z.actor
	v._hurt = z.injuries
	v.top_level = true
	v.mesh = ImmediateMesh.new()
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.extra_cull_margin = 3.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # drawn after the body
	m.render_priority = 10
	v.material_override = m
	_all.append(v)
	z.set_meta("bones", true)
	v.tree_exiting.connect(func(): _all.erase(v))
	z.add_child(v)
	var sk := z.actor.skeleton
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if n in ["Root", "root", "weapon_r", "magazine"]:
			continue
		var side := n.right(2) if n.ends_with("_l") or n.ends_with("_r") else ""
		var base := n.trim_suffix(side) if side != "" else n
		var next := -1
		if NEXT.has(base):
			next = sk.find_bone(NEXT[base] + side)
			if next < 0:
				next = sk.find_bone(NEXT[base])
		elif base != "head":
			for c in sk.get_bone_children(b):
				next = c
		var joint: String = JOINT_OF[base] + side if JOINT_OF.has(base) else ""
		var shaft: String = SHAFT_OF[base] + side if SHAFT_OF.has(base) else ("neck" if base == "neck_01" else ("spine" if base.begins_with("spine") else ""))
		v._bones.append([b, next, joint, shaft, 0.02 if NEXT.has(base) else 0.007, base == "head"])
	return v


func _ready() -> void:
	visible = shown
	set_process(shown)                   # (Godot turns it on for everything that has a _process)


func _process(_delta: float) -> void:
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var sk := _actor.skeleton
	global_transform = sk.global_transform
	for d: Array in _bones:
		if not _actor.has_bone(d[0]):
			continue
		var from := _actor.bone_pose(d[0])
		if d[1] >= 0:
			var to := _actor.bone_pose(d[1]).origin
			for c: Dictionary in _actor.cuts:
				if c.bone == d[0]:
					to = from.origin.lerp(to, c.along)
			_bone(im, from.origin, to, d[4], _color(d[3]))
		if d[2] != "":
			_ball(im, from.origin, 0.034, _color(d[2]))
		if d[5]:
			_ball(im, from * _actor.brain, Injuries.BRAIN * _actor.tall(), _color("brain"))
	im.surface_end()


func _color(part: String) -> Color:
	if part == "":
		return Color(0.80, 0.80, 0.76)
	if _hurt.broken.has(part):
		return Color(0.03, 0.02, 0.02)
	var d := _hurt.damage_of(part)
	return Color(0.96, 0.95, 0.88) if d <= 0.0 else Color(1.0, 0.80, 0.15).lerp(Color(0.95, 0.10, 0.05), d)


## A long thin diamond, thickest near its upper end.
func _bone(im: ImmediateMesh, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var way := b - a
	if way.length() < 0.004:
		return
	var x := way.cross(Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * minf(r, way.length() * 0.3)
	_diamond(im, a, b, a + way * 0.2, x, way.normalized().cross(x), c)


func _ball(im: ImmediateMesh, at: Vector3, r: float, c: Color) -> void:
	const RINGS := 4
	const SIDES := 8
	for i in RINGS:
		for k in SIDES:
			var p := []
			for q: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var u := PI * q.x / RINGS
				var v := TAU * q.y / SIDES
				p.append(Vector3(sin(u) * cos(v), cos(u), sin(u) * sin(v)))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				for j: int in t:
					im.surface_set_color(_lit(c, p[j]))
					im.surface_add_vertex(at + p[j] * r)


func _diamond(im: ImmediateMesh, a: Vector3, b: Vector3, m: Vector3, x: Vector3, y: Vector3, c: Color) -> void:
	var ring := [m + x, m + y, m - x, m - y]
	for k in 4:
		var p: Vector3 = ring[k]
		var q: Vector3 = ring[(k + 1) % 4]
		var n := ((p + q) * 0.5 - m).normalized()
		for v: Vector3 in [a, p, q, b, p, q]:
			im.surface_set_color(_lit(c, n))
			im.surface_add_vertex(v)


## Some shape, without any lights. Opaque, so near and far bones don't mix.
func _lit(c: Color, n: Vector3) -> Color:
	var s := 0.72 + 0.28 * n.dot(Vector3(0.4, 0.7, 0.55))
	return Color(c.r * s, c.g * s, c.b * s, 1.0)
