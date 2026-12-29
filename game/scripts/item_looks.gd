class_name ItemLooks
extends RefCounted
## How items look where somebody put them down. What was part of the furniture is made once more the way it was made there: the item
## knows of which piece it is and the how manieth thing on it ("of"). Everything else has a model in ItemMaker, "v" says which.
## All of them stand on the ground with the middle of their foot at (0, 0, 0), their front looks along z.

const KEEP := 400                    ## so many are remembered

static var _kept := {}               ## key -> {"mesh", "box": AABB, "buf", "mat", "turn"}


## {"mesh": ArrayMesh, "box": AABB, "buf": FurnitureKit.Buf (null for weapons), "mat": a material of its own or null, "turn": how the mesh
## has to be turned to lie there} of an item.
static func of(it: Dictionary) -> Dictionary:
	var key := key_of(it)
	if _kept.has(key):
		return _kept[key]
	if _kept.size() >= KEEP:
		_kept.clear()
	var long: bool = Items.info(it.id).get("lay", false)
	if it.id in ["fire_axe", "shovel", "pry_bar", "pickaxe"] or Guns.known(it.id) and not Guns.is_ammo(it.id):
		var arm := _weapon(it.id) if not Guns.known(it.id) or it.id in ["pistol", "mag_1911"] else _of_guns(it)
		var turn := _settle((arm[0] as Mesh).get_aabb(), true)
		_kept[key] = {"mesh": arm[0], "mat": arm[1], "turn": turn, "box": turn * (arm[0] as Mesh).get_aabb(), "buf": null}
		return _kept[key]
	if it.has("made"):
		_kept[key] = _whole(it.made)
		return _kept[key]
	var buf := _again(it.of, it.id) if it.has("of") and not Books.is_a(it) and not (Cooking.is_pot(it.id) and not Cooking.empty(it)) else FurnitureKit.Buf.new()
	if buf.idx.is_empty():
		buf = ItemMaker.model(it)
	var turn := _settle(_box(buf.v), long)
	if it.has("up"):
		turn.origin = Vector3(0, turn.origin.y, 0)      # a stove stays where it is, whatever gas is put on beside it
	buf.v = turn * buf.v
	for q in buf.n.size():
		buf.n[q] = turn.basis * buf.n[q]
	if Foods.has(it.id) and Foods.stage(it) == 2:
		_rot(buf)
	_kept[key] = {"mesh": buf.mesh(), "box": _box(buf.v), "buf": buf, "mat": null, "turn": Transform3D.IDENTITY, "moved": turn}
	if Cooking.is_pot(it.id):
		_kept[key]["mid"] = _bottom(buf.v)
	return _kept[key]


## The middle of the bottom of a pot, without its handle: from there it stands on a burner.
static func _bottom(v: PackedVector3Array) -> Vector3:
	var low: Array = Array(v).filter(func(p): return p.y < 0.012)
	return Vector3.ZERO if low.is_empty() else _box(PackedVector3Array(low)).get_center() * Vector3(1, 0, 1)


## Rotten food is brown. (Pictures of the second page are told by their tint: those stay.)
static func _rot(buf: FurnitureKit.Buf) -> void:
	for q in buf.c.size():
		var c := buf.c[q]
		if c.r > 0.99 and c.g < 0.01 and c.b > 0.99:
			continue
		var grey := c.get_luminance()
		buf.c[q] = Color(lerpf(c.r, 0.10 + grey * 0.42, 0.72), lerpf(c.g, 0.08 + grey * 0.32, 0.72), lerpf(c.b, 0.05 + grey * 0.18, 0.72), c.a)


## A whole piece of furniture. "turn" brings the left back corner of its foot, from where it is made, to its place.
static func _whole(m: Dictionary) -> Dictionary:
	var maker := StorageMaker.new()
	maker.sack = Ransack.again(m)
	maker.make(FurnitureCatalog.design(m.d), m.s, m.l, Transform3D.IDENTITY, m.r)
	var b := maker.main
	var first := b.v.size()
	b.v.append_array(maker.fine.v)
	b.n.append_array(maker.fine.n)
	b.c.append_array(maker.fine.c)
	b.uv.append_array(maker.fine.uv)
	for q in maker.fine.idx:
		b.idx.append(q + first)
	var turn := foot_of(m)
	return {"mesh": b.mesh(), "box": turn * AABB(Vector3.ZERO, Vector3(m.s.x, maxf(m.s.y, 0.05), m.s.z)), "buf": b, "mat": null, "turn": turn}


## From the corner a piece of furniture is made from to the middle of its foot.
static func foot_of(m: Dictionary) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-m.s.x * 0.5, 0.0, -m.s.z * 0.5))


static func _box(v: PackedVector3Array) -> AABB:
	var lo := v[0]
	var hi := v[0]
	for p in v:
		lo = lo.min(p)
		hi = hi.max(p)
	return AABB(lo, hi - lo)


## Brings the middle of its foot to (0, 0, 0). What is long lies down on its flattest side, along x.
static func _settle(box: AABB, long: bool) -> Transform3D:
	var b := Basis.IDENTITY
	if long:
		var l := box.size.max_axis_index()
		var t := box.size.min_axis_index()
		if l != t:
			var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			var m := 3 - l - t
			b = Basis(axes[l], axes[t], axes[m]).transposed()          # its rows: what becomes x, y and z
			if b.determinant() < 0.0:
				b = Basis(axes[l], axes[t], -(axes[m] as Vector3)).transposed()
	var there := Transform3D(b, Vector3.ZERO) * box
	return Transform3D(b, -Vector3(there.get_center().x, there.position.y, there.get_center().z))


## [mesh, material] of a weapon, as others see it in the player's hands.
static func _weapon(id: String) -> Array:
	match id:
		"pistol":
			var scene: Node3D = preload("res://weapons/m1911.glb").instantiate()
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for g: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				if g.name == "casing":
					continue
				var to := g.transform
				var up := g.get_parent() as Node3D
				while up != null:
					to = up.transform * to
					up = up.get_parent() as Node3D
				for q in g.mesh.get_surface_count():
					st.append_from(g.mesh, q, to)
			scene.free()
			return [st.commit(), PistolModel.material(false)]
		"mag_1911":
			return [PistolModel.piece("magazine"), PistolModel.material(false)]
		"fire_axe":
			return [_only(preload("res://weapons/fire_axe.glb")), PlayerAxe.material(false)]
		"shovel":
			return [_only(preload("res://weapons/shovel.glb")), PlayerShovel.paint_of(false)]
		"pickaxe":
			return [_only(preload("res://weapons/pickaxe.glb")), PlayerPickaxe.paint_of(false)]
	return [_only(preload("res://weapons/pry_bar.glb")), PlayerPryBar.paint_of(false)]


## A gun with all that is on it, a magazine or a part.
static func _of_guns(it: Dictionary) -> Array:
	if Guns.is_gun(it.id):
		return [GunModel.whole(it), GunModel.material(false, int(it.get("paint", 0)))]
	return [GunModel.single(it.id), GunModel.material(false)]


static func _only(from: PackedScene) -> Mesh:
	var scene: Node = from.instantiate()
	var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	return mesh


static func key_of(it: Dictionary) -> String:
	if it.has("made"):
		return "%s %d" % [it.made.d, hash([it.made.s, it.made.l, it.made.r, it.made.get("fate", -1)])]
	if Books.is_a(it):
		return "book " + Books.id_of(it)
	if PaperMaps.INKS.has(it.id):
		return "%s %s" % [it.id, PaperMaps.color_of(it).to_html()]
	if Fish.is_a(it) and not it.has("dish"):
		return "%s %s %d%d" % [it.id, it.sp, roundi(it.in * 2.0) if it.has("in") else roundi(float(it.lb) * 12.0), int(Foods.stage(it) == 2)]
	# Food changes: it is opened, it gets less, it rots. Lamps go on.
	var state := "" if Gear.light(it).is_empty() else " on"
	if it.has("dish"):
		return "dish %s %d%d" % [it.id, int(it.has("burnt")), int(Foods.stage(it) == 2)]
	if Cooking.is_pot(it.id) and not Cooking.empty(it):
		state = " with"
		for f: Dictionary in Cooking.food_in(it):
			state += " %s%d%d" % [f.id, int(Cooking.shade(f) * 4.0), int(f.has("burnt"))]
		state += " %d %d" % [int(Items.weight_of(Cooking.food_in(it)) / Items.cap(it.id) * 10.0), int(float(Items.liquid(it).oz) / float(ItemKinds.VESSELS[it.id][0]) * 12.0) if ItemKinds.VESSELS.has(it.id) else 0]
	elif it.has("heat"):
		# Stoves are set up, and there is a bottle of gas on them; a fire has more or less wood.
		state = " %s %s %d %s" % ["up" if it.has("up") else "", (it.heat.get("tank", {}) as Dictionary).get("id", ""), ceili(float(it.heat.get("wood", 0.0)) / Cooking.WOOD_LASTS * 2.0), it.heat.get("burnt", false)]
	if Foods.has(it.id):
		state = " rotten" if Foods.stage(it) == 2 else ""
		if it.has("open") or it.id == "bananas":
			state += " open %d" % Foods.portions(it)
	if it.has("of") and not state.begins_with(" with"):
		return "%s %d%s" % [it.of.d, hash([it.of.s, it.of.l, it.of.r, it.of.n]), state]
	if Guns.is_gun(it.id):
		return "%s %d" % [it.id, hash([it.get("parts"), (it.get("mag", {}) as Dictionary).get("id", ""), it.get("paint", 0)])]
	return "%s %s %s%s" % [it.id, it.get("v", 0), it.get("class", 0), state]


## A thing as it was made with the furniture; empty if the furniture is made differently now.
static func _again(r: Dictionary, id: String) -> FurnitureKit.Buf:
	var out := FurnitureKit.Buf.new()
	var maker := _piece(r)
	if maker == null:
		return out
	for t in maker.things:
		if t.id == id and int(t.n) == int(r.n):
			return cut(maker, t)
	return out


static func _piece(m: Dictionary) -> ItemMaker:
	if not FurnitureCatalog.has(m.d):
		return null
	var maker := ItemMaker.new()
	maker.make(FurnitureCatalog.design(m.d), m.s, m.l, Transform3D.IDENTITY, m.r)
	return maker


## One thing out of what a maker made, in its own space.
static func cut(kit: FurnitureKit, t: Dictionary) -> FurnitureKit.Buf:
	var out := FurnitureKit.Buf.new()
	var back := (t.at as Transform3D).affine_inverse()
	for part: Array in [[kit.main, 0], [kit.fine, 2]]:
		var b: FurnitureKit.Buf = part[0]
		var from: int = t.v[part[1]]
		var to: int = t.v[part[1] + 6]
		var first := out.v.size()
		for q in range(from, to):
			out.v.append(back * b.v[q])
			out.n.append((back.basis * b.n[q]).normalized())
		out.c.append_array(b.c.slice(from, to))
		out.uv.append_array(b.uv.slice(from, to))
		for q in range(t.v[part[1] + 1], t.v[part[1] + 7]):
			out.idx.append(b.idx[q] - from + first)
	return out


## The faces of a piece of furniture without what was taken from it, in its own space, to put things on. m: see FurnitureMaker.made.
static func triangles(m: Dictionary) -> TriangleMesh:
	var maker := _piece(m)
	if maker == null or maker.main.idx.is_empty():
		return null
	var faces := PackedVector3Array()
	var gaps := {}
	for t in maker.things:
		if (m.get("lost", {}) as Dictionary).has(int(t.n)) and t.v[7] > t.v[1]:
			gaps[t.v[1]] = t.v[7]
	var v := maker.main.v
	var idx := maker.main.idx
	var q := 0
	while q < idx.size():
		if gaps.has(q):
			q = gaps[q]
			continue
		faces.append(v[idx[q]])
		faces.append(v[idx[q + 1]])
		faces.append(v[idx[q + 2]])
		q += 3
	if faces.is_empty():
		return null
	var out := TriangleMesh.new()
	return out if out.create_from_faces(faces) else null


## The same model somewhere in a tile, for shaders that go by the place in the tile (basements).
static func moved(look: Dictionary, to: Transform3D) -> ArrayMesh:
	var b: FurnitureKit.Buf = look.buf
	var out := FurnitureKit.Buf.new()
	out.v = to * b.v
	out.n = Transform3D(to.basis, Vector3.ZERO) * b.n
	out.c = b.c
	out.uv = b.uv
	out.idx = b.idx
	return out.mesh()
