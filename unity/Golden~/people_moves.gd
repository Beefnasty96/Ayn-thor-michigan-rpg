extends SceneTree
## The player's bodies for Unity: bones and all moves of the man and the woman, 30 times a second, and the four hand tools. See golden.ps1.
## Writes Resources/people.bytes (Scripts/Body/PersonModel.cs) and Resources/hand_tools.bytes (Scripts/Fight/ToolModels.cs), and copies the tools' pictures.
## The skeletons look along +Z like everything there, but their left is on the other side: x is turned around.

const RATE := 30.0
const TOOLS := ["fire_axe", "shovel", "pry_bar", "pickaxe"]
var out := PackedByteArray()


func _init() -> void:
	process_frame.connect(_work, CONNECT_ONE_SHOT)


func _work() -> void:
	var to := OS.get_cmdline_user_args()[0].path_join("../../Michigan").simplify_path()
	out.append_array("MIP1".to_ascii_buffer())
	_int(2)
	for kind: String in Character.PEOPLE:
		var c := Character.create(kind)
		root.add_child(c)
		var sk := c.skeleton
		_text(kind)
		_float(c._hips)
		_int(sk.get_bone_count())
		for b in sk.get_bone_count():
			_text(sk.get_bone_name(b))
			_int(sk.get_bone_parent(b))
			_at(sk.get_bone_rest(b).origin)
			_turn(sk.get_bone_rest(b).basis.get_rotation_quaternion())
		var names := c.moves.get_animation_list()
		_int(names.size())
		for m: String in names:
			var long := c.moves.get_animation(m).length
			var frames := roundi(long * RATE) + 1
			_text(m)
			_float(long)
			_int(1 if m in Character.LOOPS else 0)
			_int(frames)
			c.moves.stop()
			c.moves.play(m, 0.0)
			for f in frames:
				c.moves.seek(minf(f / RATE, long), true)
				c.moves.advance(0.0)
				_at(sk.get_bone_pose_position(sk.find_bone("pelvis")))
				_at(sk.get_bone_pose_position(sk.find_bone("magazine")))
				for b in sk.get_bone_count():
					_turn(sk.get_bone_pose_rotation(b))
	_keep(to.path_join("Resources/people.bytes"))
	out.clear()
	_int(TOOLS.size())
	for t: String in TOOLS:
		_text(t)
		var scene: Node = load("res://weapons/%s.glb" % t).instantiate()
		_mesh((scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, 0)
		scene.free()
		for p: String in ["_color.jpg", "_relief.png"]:
			DirAccess.copy_absolute(ProjectSettings.globalize_path("res://weapons/" + t + p), to.path_join("Textures/" + t + p))
	_keep(to.path_join("Resources/hand_tools.bytes"))
	_pictures(to)
	print("GOLDEN people_moves ok")
	quit()


func _mesh(m: Mesh, s: int) -> void:
	var a := m.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	_int(v.size())
	for q in v.size():
		_at(v[q])
		_at(n[q])
		out.append_array(PackedFloat32Array([-t[q * 4], t[q * 4 + 1], t[q * 4 + 2], -t[q * 4 + 3]] if not t.is_empty() else [1.0, 0.0, 0.0, 1.0]).to_byte_array())
		out.append_array(PackedFloat32Array([uv[q].x, 1.0 - uv[q].y]).to_byte_array())
	_int(i.size())
	for q in range(0, i.size(), 3):
		out.append_array(PackedInt32Array([i[q], i[q + 1], i[q + 2]]).to_byte_array())
	print("  ", v.size(), " corners ", i.size() / 3, " triangles, tangents ", not t.is_empty(), " box ", m.get_aabb())


func _keep(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(out.compress(FileAccess.COMPRESSION_GZIP))
	print("  ", path.get_file(), " ", out.size(), " -> ", f.get_length())
	f.close()


func _int(n: int) -> void:
	out.append_array(PackedInt32Array([n]).to_byte_array())


func _float(x: float) -> void:
	out.append_array(PackedFloat32Array([x]).to_byte_array())


func _text(s: String) -> void:
	var b := s.to_utf8_buffer()
	out.append(b.size())
	out.append_array(b)


func _at(p: Vector3) -> void:
	out.append_array(PackedFloat32Array([-p.x, p.y, p.z]).to_byte_array())


func _turn(q: Quaternion) -> void:
	out.append_array(PackedFloat32Array([q.x, -q.y, -q.z, q.w]).to_byte_array())


## The clothes' pictures one by one, so that only those somebody wears are unpacked: how many, where each ends, and then they, as jpg. Skins beside each other.
func _pictures(to: String) -> void:
	var all := Image.load_from_file(ProjectSettings.globalize_path("res://textures/clothes.jpg"))
	var ends := PackedInt32Array()
	var b := PackedByteArray()
	for l in 24 * 81:
		var p := all.get_region(Rect2i((l % 24) * 128, (l / 24) * 128, 128, 128))
		p.flip_y()                       # (pictures begin at the bottom in Unity)
		b.append_array(p.save_jpg_to_buffer(0.93))
		ends.append(b.size())
	var f := FileAccess.open(to.path_join("Resources/clothes_pictures.bytes"), FileAccess.WRITE)
	f.store_32(ends.size())
	f.store_buffer(ends.to_byte_array())
	f.store_buffer(b)
	f.close()
	var strip := Image.create_empty(0 + 1, 1, false, Image.FORMAT_RGB8)
	for q in 2:
		var s := Image.load_from_file(ProjectSettings.globalize_path("res://characters/%s_skin.jpg" % Character.PEOPLE[q]))
		s.convert(Image.FORMAT_RGB8)
		if q == 0:
			strip = Image.create_empty(s.get_width() * 2, s.get_height(), false, Image.FORMAT_RGB8)
		strip.blit_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(q * s.get_width(), 0))
	strip.save_jpg(to.path_join("Textures/person_skins.jpg"), 0.95)
	print("  ", ends.size(), " pictures ", b.size(), ", skins ", strip.get_size())
