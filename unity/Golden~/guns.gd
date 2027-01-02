extends SceneTree
## The guns for Unity: every mesh they are put together from and the places on them (Resources/guns.bytes, read by Scripts/Fight/GunModels.cs), the pictures of the 1911, and
## what the rules make of some hundred of them (Tests/Golden/guns.bytes, JSON packed with gzip). See golden.ps1.
## Everything is in the guns' own space with x turned around, like the bodies (people_moves.gd).

var out := PackedByteArray()


func _init() -> void:
	process_frame.connect(_work, CONNECT_ONE_SHOT)


func _work() -> void:
	var to := OS.get_cmdline_user_args()[0]
	var res := to.path_join("../../Michigan").simplify_path()
	GunModel._read()
	var names := GunModel._meshes.keys()
	names.sort()
	_int(names.size())
	var tris := 0
	for n: String in names:
		tris += _mesh(n, GunModel._meshes[n])
	_int(GunModel._places.size())
	for n: String in GunModel._places:
		_text(n)
		_at(GunModel._places[n])
	# The 1911 has pictures, so its corners have tangents.
	var scene: Node3D = load("res://weapons/m1911.glb").instantiate()
	root.add_child(scene)
	var those := scene.find_children("*", "MeshInstance3D", true, false)
	_int(those.size())
	for g: MeshInstance3D in those:
		_text(String(g.name))
		var t := scene.global_transform.affine_inverse() * g.global_transform
		_at(t.origin)
		_turn(t.basis.get_rotation_quaternion())
		_painted(g.mesh)
	scene.queue_free()
	for p: String in ["_color.jpg", "_relief.png"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://weapons/m1911" + p), res.path_join("Textures/m1911" + p))
	_keep(res.path_join("Resources/guns.bytes"))
	print("  ", names.size(), " meshes, ", tris, " triangles")
	var all := {"flights": _flights(), "guns": _guns(), "parts": _parts(), "hands": _hands()}
	var f := FileAccess.open(to.path_join("guns.bytes"), FileAccess.WRITE)
	f.store_buffer(JSON.stringify(all).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print("GOLDEN guns ok ", all.guns.size(), " guns ", all.parts.size(), " changes ", all.hands.size(), " holds")
	quit()


# ------------------------------------------------------------------ rules

func _flights() -> Array:
	var rows := []
	for l: String in Guns.LOADS:
		var v := float(Guns.LOADS[l].fps) * Ballistics.FPS
		var r := {"load": l, "shots": [], "flesh": [], "up": Ballistics.elevation(0.03, 50.0, v, l), "joules": Ballistics.energy(v, l), "kick": Guns.impulse(l, 12.0), "speed": Guns.speed(l, 12.0)}
		for far: float in [10.0, 40.0, 120.0]:
			r.shots.append([far] + Ballistics.level_shot(far, v, l))
		for thick: float in [0.02, 0.1, 0.25, 0.6]:
			r.flesh.append([thick, Ballistics.through_flesh(v * 0.9, thick, l)])
		r["deep"] = [Ballistics.depth(v, l), Ballistics.depth(v * 0.4, l)]
		rows.append(r)
	return rows


func _v(p: Vector3) -> Array:
	return [-p.x, p.y, p.z]


func _numbers(g: Dictionary) -> Dictionary:
	var n := Guns.numbers(g)
	n.erase("load")
	n["jam"] = Guns.jam_chance(g)
	n["dud"] = Guns.dud_chance(g)
	n["sway"] = Guns.factor(g, "sway")
	n["reload"] = Guns.factor(g, "reload")
	return n


func _guns() -> Array:
	var rows := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for id: String in Guns.ALL:
		for k in 30:
			var number := rng.randi()
			var g := Guns.found(id, number)
			# Nearly everything on some of them.
			if k > 12:
				var all := Guns.PARTS.keys().filter(func(p): return Guns.fits(p, g))
				for _q in 7:
					if not all.is_empty():
						Guns.put_part(g, all[rng.randi() % all.size()], rng.randi() % 3)
				if Guns.tube(g) and g.mag.id != "tube":
					g.mag = {"id": "tube", "in": []}
				elif not Guns.tube(g) and g.mag.id == "tube":
					g.mag = {"id": "mag_r700_5", "in": []}
			g["q"] = rng.randi() % 3
			g["cond"] = float(rng.randi_range(5, 100))
			if k % 3 == 0:
				Guns.feed(g)
			var row := {"gun": g.duplicate(true), "has": _numbers(g), "note": Guns.note(g), "hands": Guns.hands(g), "long": Guns.long(g), "next": Guns.next_load(g)}
			var m := GunModel.create(g, false)
			row["at"] = {"muzzle": _v(m.muzzle), "bore": _v(m.bore), "port": _v(m.port.origin), "sight": [m.sight.x, m.sight.y], "eye": m.eye, "right": _v(m.right.origin), "butt": _v(m.butt), "left": _v(m.left.at) if m.left.has("at") else [], "how": m.left.get("how", ""),
				"mag": _v(m.mag_at), "load": _v(m.load_at), "bolt": _v(m.bolt_at), "lamp": _v(m.lamp_at)}
			var box := (GunModel.whole(g) if id != "pistol" else ItemLooks.of(g).mesh as Mesh).get_aabb()
			row["box"] = [_v(box.position + Vector3(box.size.x, 0, 0)), [box.size.x, box.size.y, box.size.z]]
			m.free()
			rows.append(row)
	return rows


## Parts on and off, as on the guns page.
func _parts() -> Array:
	var rows := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	for id: String in Guns.ALL:
		if id == "pistol":
			continue
		var g := Guns.fresh(id)
		var all := Guns.PARTS.keys().filter(func(p): return Guns.fits(p, g))
		for _k in 60:
			var p: String = all[rng.randi() % all.size()]
			if rng.randf() < 0.2:
				var slot: String = Guns.PARTS[p].slot
				var can := Guns.can_take_off(g, slot)
				if can:
					Guns.take_part(g, slot)
				rows.append({"gun": id, "off": slot, "can": can, "parts": g.parts.duplicate()})
				continue
			var q := rng.randi() % 3
			var row := {"gun": id, "on": p, "q": q, "why": Guns.why_not(g, p), "changes": Guns.difference(g, p).map(func(c): return "%s %s" % [c[0], c[1]])}
			row["came"] = Guns.put_part(g, p, q)
			row["parts"] = g.parts.duplicate()
			rows.append(row)
	return rows


# ------------------------------------------------------------------ hands

func _hands() -> Array:
	var rows := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	for kind: String in Character.PEOPLE:
		for id: String in Guns.ALL:
			if not Guns.long(Guns.fresh(id)):
				continue
			for k in 4:
				var g := Guns.fresh(id) if k == 0 else Guns.found(id, rng.randi())
				if k > 1:
					var all := Guns.PARTS.keys().filter(func(p): return Guns.fits(p, g) and Guns.PARTS[p].slot in ["stock", "under", "side", "guard", "forend"])
					for _q in 4:
						Guns.put_part(g, all[rng.randi() % all.size()])
				var c := Character.create(kind)
				root.add_child(c)
				var l := HoldLayer.on(c)
				l.set_process(false)
				l.weight = 1.0
				l.hold("pistol_aim")
				var h := GunHands.on(c, l)
				var p := PlayerGun.new()
				p.item = g
				var m := p._model_for(c, h, false)
				h.weight = 1.0
				var row := {"kind": kind, "gun": g.duplicate(true), "at": []}
				for s: Dictionary in [{"up": 1.0}, {"up": 0.0}, {"up": 0.6, "pitch": 0.3}, {"up": 1.0, "left": ["mag", 0.5, Vector3(0.02, -0.10, 0.02)], "tilt": Vector3(0.16, 0.05, 0.42)}, {"up": 1.0, "left": ["load", 1.0, Vector3(-0.05, -0.2, 0.06)], "tilt": Vector3(0.1, 0.05, 0.3)},
						{"up": 1.0, "right": ["bolt", 1.0], "bolt": 0.5, "lift": 0.7, "charge": 0.5}, {"up": 1.0, "right": ["bolt", 0.4], "pump": 0.8}]:
					if s.has("left") and s.left[0] == "mag" and id == "rem_870":
						continue
					if s.has("left") and s.left[0] == "load" and not id in ["rem_870", "rem_700"]:
						continue
					if s.has("right") and id == "rem_870":
						s.erase("right")
					h.raised = s.up
					h.left_on = 1.0
					l.pitch = s.get("pitch", 0.0)
					p._set_hands(h, m, s)
					c.moves.stop()
					c.moves.play("idle", 0.0)
					c.moves.seek(0.3, true)
					c.moves.advance(0.0)
					l._process_modification_with_delta(0.0)
					h._process_modification_with_delta(0.0)
					var sk := c.skeleton
					var at := []
					for b: String in ["lowerarm_l", "hand_l", "middle_03_l", "thumb_02_l", "lowerarm_r", "hand_r", "middle_03_r"]:
						var n := sk.find_bone(b)
						at.append(_v(sk.get_bone_global_pose(n).origin) if n >= 0 else [])
					at.append(_v(h.now.origin))
					at.append(_v(h.now * Vector3(0.1, 0.2, -0.3)))
					var w := {}
					for key: String in s:
						w[key] = [s[key][0], s[key][1], _v(s[key][2]) if s[key].size() > 2 else []] if s[key] is Array else [s[key].x, s[key].y, s[key].z] if s[key] is Vector3 else s[key]
					row.at.append([w, at])
				rows.append(row)
				p.free()
				c.free()
	return rows


# ------------------------------------------------------------------ writing

func _mesh(name_: String, m: Mesh) -> int:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var first := v.size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		c.append_array(a[Mesh.ARRAY_COLOR])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(i + first)
	_text(name_)
	_int(v.size())
	for q in v.size():
		_at(v[q])
		out.append_array(PackedByteArray([roundi(-n[q].x * 127.0) & 255, roundi(n[q].y * 127.0) & 255, roundi(n[q].z * 127.0) & 255, 0, c[q].r8, c[q].g8, c[q].b8, 255, clampi(roundi(uv[q].x * 255.0), 0, 255), clampi(roundi(uv[q].y * 255.0), 0, 255)]))
	_int(idx.size())
	out.append_array(idx.to_byte_array())
	return idx.size() / 3


func _painted(m: Mesh) -> void:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	_int(v.size())
	for q in v.size():
		_at(v[q])
		_at(n[q])
		out.append_array(PackedFloat32Array([-t[q * 4], t[q * 4 + 1], t[q * 4 + 2], -t[q * 4 + 3], uv[q].x, 1.0 - uv[q].y]).to_byte_array())
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	_int(idx.size())
	out.append_array(idx.to_byte_array())


func _keep(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(out.compress(FileAccess.COMPRESSION_GZIP))
	print("  ", path.get_file(), " ", out.size(), " -> ", f.get_length())
	f.close()


func _int(n: int) -> void:
	out.append_array(PackedInt32Array([n]).to_byte_array())


func _text(s: String) -> void:
	var b := s.to_utf8_buffer()
	out.append(b.size())
	out.append_array(b)


func _at(p: Vector3) -> void:
	out.append_array(PackedFloat32Array([-p.x, p.y, p.z]).to_byte_array())


func _turn(q: Quaternion) -> void:
	out.append_array(PackedFloat32Array([q.x, -q.y, -q.z, q.w]).to_byte_array())
