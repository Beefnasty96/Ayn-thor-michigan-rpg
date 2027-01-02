extends SceneTree
## The zombies for Unity: their bodies as the Godot game dresses them (Wardrobe), LOOKS for each kind, and all their moves as places of
## their bones, 30 times a second. Only needed again when the models, the clothes or the moves have changed. See golden.ps1.
## Writes Models/zombies.bytes (Scripts/Zombies/ZombieModels.cs reads it), Textures/zombie_clothes.jpg, zombie_skins.jpg, zombie_wear.png.
## Everything faces +Z there: z is turned around here.

const LOOKS := 40
const RATE := 30.0
const COLUMNS := 16

## Two moves that the old game doesn't have: after somebody at 80% of the player's walk. Above the hips it is one of its own moves, the
## feet are placed on the ground here, so that nothing slides: one leg takes long steps, the other short ones and drags its toes.
## [move for the body, seconds, [part of the time on the ground, when its step begins, how high it goes, how far it turns out] for each leg]
const CHASES := {"chase_a": ["hunt", 19.0 / 30.0, [0.42, 0.0, 0.15, 8.0], [0.35, 0.47, 0.06, 22.0]], "chase_b": ["lurch", 21.0 / 30.0, [0.33, 0.0, 0.05, 24.0], [0.41, 0.45, 0.17, 6.0]]}
const CHASE_PACE := 3.6              ## m/s, for hips at 0.942 m

var out := PackedByteArray()
var looks: Array[PackedByteArray] = []        ## each packed for itself: one is unpacked again when a limb comes off


## (Only once the tree runs do the moves reach the bones.)
func _init() -> void:
	process_frame.connect(_work, CONNECT_ONE_SHOT)


func _work() -> void:
	var to := OS.get_cmdline_user_args()[0].path_join("../../Michigan").simplify_path()
	var layers := {}                 # of clothes.jpg -> here
	var skins: Array[Image] = []
	var said := PackedStringArray()
	out.append_array("MIZ2".to_ascii_buffer())
	_int(Character.ZOMBIES.size())
	for kind: String in Character.ZOMBIES:
		var c := Character.create(kind)
		root.add_child(c)
		var g := c.body_mesh()
		var sk := c.skeleton
		var place := Transform3D.IDENTITY                # the skeleton in the character
		var n: Node = sk
		while n != c:
			place = (n as Node3D).transform * place
			n = n.get_parent()
		_text(kind)
		_float(c._hips)
		# Bones in the order the corners count them: name, the one it hangs on, its place at rest.
		var binds := g.skin.get_bind_count()
		var bones := PackedInt32Array()
		for i in binds:
			var b := g.skin.get_bind_bone(i)
			if g.skin.get_bind_name(i) != "":
				b = sk.find_bone(g.skin.get_bind_name(i))
			bones.append(b)
		_int(binds)
		for i in binds:
			_text(sk.get_bone_name(bones[i]))
			_int(bones.find(sk.get_bone_parent(bones[i])))
			_place(place * g.skin.get_bind_pose(i).affine_inverse())
		# The moves.
		var names := c.moves.get_animation_list()
		_int(names.size() + CHASES.size())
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
				if kind == "zombie_man" and f == frames / 3:
					said.append("%s hand %s" % [m, sk.get_bone_global_pose(sk.find_bone("hand_l")).origin])
				for i in binds:
					_place(place * sk.get_bone_global_pose(bones[i]) * g.skin.get_bind_pose(i) * place.affine_inverse())
		for m: String in CHASES:
			_chase(m, c, sk, g.skin, bones, place)
		# The looks.
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		_int(LOOKS)
		for q in LOOKS:
			var theme := Wardrobe.random_theme(kind, rng)
			var outfit := Wardrobe.random_outfit(kind, rng, theme)
			_text(theme)
			_text(JSON.stringify(outfit))
			var head := out
			out = PackedByteArray()
			_body(Wardrobe.mesh(kind, outfit, rng.randf_range(0.35, 1.0), rng.randi() % 1000), place, layers, said)
			looks.append(out)
			out = head
		var skin := (((Character._scenes[kind] as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture.get_image()
		if skin.is_compressed():
			skin.decompress()
		skin.convert(Image.FORMAT_RGB8)
		skins.append(skin)
	var file := FileAccess.open(to.path_join("Models/zombies.bytes"), FileAccess.WRITE)
	# First bones, moves and what each wears, then the looks in the same order: length, packed.
	for part: PackedByteArray in [out] + looks:
		var small := part.compress(FileAccess.COMPRESSION_GZIP)
		file.store_32(small.size())
		file.store_buffer(small)
	file.close()
	# Only the clothes they wear.
	var all := Image.load_from_file(ProjectSettings.globalize_path("res://textures/clothes.jpg"))
	var w := all.get_width() / 24
	var h := all.get_height() / 81
	var rows := ceili(layers.size() / float(COLUMNS))
	var sheet := Image.create_empty(w * COLUMNS, h * rows, false, all.get_format())
	for l: int in layers:
		var at: int = layers[l]
		sheet.blit_rect(all, Rect2i((l % 24) * w, (l / 24) * h, w, h), Vector2i((at % COLUMNS) * w, (at / COLUMNS) * h))
	sheet.save_jpg(to.path_join("Textures/zombie_clothes.jpg"), 0.92)
	var size := skins[0].get_size()
	var strip := Image.create_empty(size.x * skins.size(), size.y, false, Image.FORMAT_RGB8)
	for q in skins.size():
		skins[q].resize(size.x, size.y)
		strip.blit_rect(skins[q], Rect2i(Vector2i.ZERO, size), Vector2i(q * size.x, 0))
	strip.save_jpg(to.path_join("Textures/zombie_skins.jpg"), 0.93)
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://textures/clothes_wear.png"), to.path_join("Textures/zombie_wear.png"))
	print("GOLDEN zombies ok: %d bytes, %d pictures of %d x %d in %d rows, skins %s\n%s" % [out.size(), layers.size(), w, h, rows, size, "\n".join(said.slice(0, 36))])
	quit()


func _body(m: ArrayMesh, place: Transform3D, layers: Dictionary, said: PackedStringArray) -> void:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var b := PackedByteArray()
	b.resize(v.size() * 32)
	for q in v.size():
		var p := place * v[q]
		var o := q * 32
		b.encode_float(o, p.x)
		b.encode_float(o + 4, p.y)
		b.encode_float(o + 8, -p.z)
		b.encode_half(o + 12, uv[q].x)
		b.encode_half(o + 14, uv[q].y)
		b.encode_half(o + 16, uv2[q].x)
		b.encode_half(o + 18, uv2[q].y)
		var low := roundi(color[q].r * 255.0)
		var high := roundi(color[q].g * 255.0)
		var layer := low + (high & 15) * 256
		if layer != Wardrobe.SKIN:
			layer = layers.get_or_add(layer, layers.size())
		b[o + 20] = layer & 255
		b[o + 21] = (layer >> 8) | (high & 16)
		b[o + 22] = roundi(color[q].b * 255.0)
		b[o + 23] = roundi(color[q].a * 255.0)
		var left := 255
		for k in range(3, -1, -1):
			var w := left if k == 0 else mini(roundi(weights[q * 4 + k] * 255.0), left)
			left -= w
			b[o + 24 + k] = bones[q * 4 + k]
			b[o + 28 + k] = w
	_int(v.size())
	out.append_array(b)
	# All of it, then coarser ones: from how far on they do, and their triangles.
	var lists := [[0.0, a[Mesh.ARRAY_INDEX]]]
	var s := RenderingServer.mesh_get_surface(m.get_rid(), 0)
	for l: Dictionary in s.get("lods", []):
		var raw: PackedByteArray = l.index_data
		var short_ := v.size() <= 65536
		var list := PackedInt32Array()
		for q in raw.size() / (2 if short_ else 4):
			list.append(raw.decode_u16(q * 2) if short_ else raw.decode_u32(q * 4))
		lists.append([l.edge_length, list])
	_int(lists.size())
	var text := "%d corners" % v.size()
	for l: Array in lists:
		_float(l[0])
		var list: PackedInt32Array = l[1]
		_int(list.size())
		var i := PackedByteArray()
		i.resize(list.size() * 2)
		for q in range(0, list.size(), 3):       # (the other way round, as z is)
			i.encode_u16(q * 2, list[q])
			i.encode_u16(q * 2 + 2, list[q + 2])
			i.encode_u16(q * 2 + 4, list[q + 1])
		out.append_array(i)
		text += ", %d from %.3f" % [list.size() / 3, l[0]]
	said.append(text)


func _int(n: int) -> void:
	out.append_array(PackedInt32Array([n]).to_byte_array())


func _float(x: float) -> void:
	out.append_array(PackedFloat32Array([x]).to_byte_array())


func _text(s: String) -> void:
	var b := s.to_utf8_buffer()
	out.append_array(PackedByteArray([b.size() & 255, b.size() >> 8]))
	out.append_array(b)


## Three rows of four, with z turned around on both sides.
func _place(t: Transform3D) -> void:
	out.append_array(PackedFloat32Array([t.basis.x.x, t.basis.y.x, -t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, -t.basis.z.y, t.origin.y,
		-t.basis.x.z, -t.basis.y.z, t.basis.z.z, -t.origin.z]).to_byte_array())


func _ease(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _chase(m: String, c: Character, sk: Skeleton3D, skin: Skin, bones: PackedInt32Array, place: Transform3D) -> void:
	var from: Array = CHASES[m]
	var long: float = from[1]
	var frames := roundi(long * RATE) + 1
	_text(m)
	_float(long)
	_int(1)
	_int(frames)
	var tall := c._hips / 0.942
	c.moves.stop()
	c.moves.play(from[0], 0.0)
	var source := c.moves.get_animation(from[0]).length
	for f in frames:
		var t := float(f) / (frames - 1)
		c.moves.seek(source * t, true)
		c.moves.advance(0.0)
		# Up when it throws itself forward, down when it lands, and swaying from one side to the other.
		var sway := Transform3D(Basis(Vector3.FORWARD, 0.07 * sin(TAU * t)), Vector3.UP * (-0.010 + 0.030 * sin(2.0 * TAU * t - 2.2)) * tall)
		var at := {}                     # bone -> where it is, in the character
		for b in sk.get_bone_count():
			at[b] = sway * place * sk.get_bone_global_pose(b)
		for side in 2:
			_leg(at, sk, place, "l" if side == 0 else "r", t, long, from[2 + side], tall)
		for i in bones.size():
			_place((at[bones[i]] as Transform3D) * skin.get_bind_pose(i) * place.affine_inverse())


## Puts a foot where it belongs and bends the leg to reach it. They face -Z.
func _leg(at: Dictionary, sk: Skeleton3D, place: Transform3D, side: String, t: float, long: float, step: Array, tall: float) -> void:
	var ids := ["thigh_", "calf_", "foot_", "ball_"].map(func(n): return sk.find_bone(n + side))
	var rest := ids.map(func(b): return place * sk.get_bone_global_rest(b))
	var stance: float = step[0]
	var stride := CHASE_PACE * tall * long * stance
	var phase := fposmod(t - float(step[1]), 1.0)
	var z := 0.0
	var up := 0.0
	var heel := 0.0                      # how far the heel is lifted, degrees
	if phase < stance:
		var u := phase / stance
		z = stride * (0.5 - u)
		heel = 42.0 * pow(_ease(0.55, 1.0, u), 1.4)
	else:
		var u := (phase - stance) / (1.0 - stance)
		z = stride * (-0.5 + _ease(0.0, 1.0, u))
		up = float(step[2]) * tall * sin(PI * pow(u, 0.8))
		heel = lerpf(42.0, 0.0, _ease(0.15, 0.95, u))
	var turn := Basis(Vector3.UP, deg_to_rad(float(step[3])) * (1.0 if side == "l" else -1.0))
	var ball := Vector3(rest[3].origin.x, rest[3].origin.y + up, rest[2].origin.z - z + (rest[3].origin.z - rest[2].origin.z))
	var tip := turn * Basis(Vector3.RIGHT, -deg_to_rad(heel))
	var ankle: Vector3 = ball + tip * (rest[2].origin - rest[3].origin)
	var hip: Vector3 = at[ids[0]].origin
	var l1: float = rest[0].origin.distance_to(rest[1].origin)
	var l2: float = rest[1].origin.distance_to(rest[2].origin)
	var way := ankle - hip
	var far := minf(way.length(), (l1 + l2) * 0.995)
	way = way.normalized()
	var moved := hip + way * far - ankle      # (it can't reach all the way: the heel comes up a little more)
	ankle += moved
	var along := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var ahead := turn * Vector3.FORWARD
	ahead = (ahead - way * ahead.dot(way)).normalized()
	var knee := hip + way * along + ahead * sqrt(maxf(l1 * l1 - along * along, 0.0))
	var new := [Transform3D(Basis(Quaternion((rest[1].origin - rest[0].origin).normalized(), (knee - hip).normalized())) * (rest[0] as Transform3D).basis, hip),
		Transform3D(Basis(Quaternion((rest[2].origin - rest[1].origin).normalized(), (ankle - knee).normalized())) * (rest[1] as Transform3D).basis, knee),
		Transform3D(tip * (rest[2] as Transform3D).basis, ankle),
		Transform3D((turn if phase < stance else tip) * (rest[3] as Transform3D).basis, ball + moved)]
	# What hangs on the leg besides goes along.
	var was := {}
	for b: int in at:
		was[b] = at[b]
	for b in sk.get_bone_count():
		var q := ids.find(b)
		if q >= 0:
			at[b] = new[q]
		elif sk.get_bone_parent(b) >= 0 and _hangs(sk, b, ids[0]):
			var on := sk.get_bone_parent(b)
			at[b] = (at[on] as Transform3D) * (was[on] as Transform3D).affine_inverse() * (was[b] as Transform3D)


func _hangs(sk: Skeleton3D, b: int, on: int) -> bool:
	while b >= 0:
		b = sk.get_bone_parent(b)
		if b == on:
			return true
	return false
