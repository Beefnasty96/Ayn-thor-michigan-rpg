class_name FurnitureTest
extends Node3D
## Checks and pictures of the furniture:
##   godot --headless -- --furniture=1                 every design in every style is built and measured
##   godot -- --furniture=views --shot=out.png         a showroom: out_1.png, out_2.png, ...
##   godot -- --furniture=poster --shot=out.png --ids=wardrobe_2,hutch/dresser_3x2,tv_low/trunk
##       one picture without names, a row for each part between slashes, the back row first;
##       --yaw=30 --pitch=10 --look=0.7: from where; --style=each gives every piece the next household's style
##       --kind=home, office, mcfatface, allmart, weijer, speedball, clownbitch, tacoshell, burgerqueen, vulvalean, hospital, weed, gunpawn, bunker, mall, capitol, police, stadium, school, hotel, fire, base, airport, dealer, storage or oddities: only those
##       [--ids=dresser_3x2,wardrobe_2 | --group=dresser] [--style=rustic] [--seed=1] [--spin=20] [--pages=1-8]

const PAGE_W := 7.4
const ROWS := 2

var _args: Dictionary


func run(args: Dictionary) -> void:
	_args = args
	RenderingServer.render_loop_enabled = false       # only what gets saved is drawn, see _frames()
	if args.furniture == "views":
		await _views()
	elif args.furniture == "poster":
		await _poster()
	else:
		_check()
	get_tree().quit()


static func add_meshes(maker: FurnitureKit, to: Node3D) -> void:
	for b: Array in [[maker.main, WorldAssets.furniture_material()], [maker.fine, WorldAssets.furniture_material()], [maker.shadow, WorldAssets.furniture_shadow_material()]]:
		var mesh: ArrayMesh = b[0].mesh()
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = b[1]
		to.add_child(mi)


# ------------------------------------------------------------------ pictures

func _views() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_args.get("seed", "1"))
	var designs: Array = _designs()
	if _args.has("ids"):
		designs = Array(String(_args.ids).split(",")).map(func(id): return FurnitureCatalog.design(id))
	elif _args.has("group"):
		designs = FurnitureCatalog.in_group(_args.group)
	var cam := _showroom()
	var pages := String(_args.get("pages", "1-999")).split("-")
	var page := 0
	var at := 0
	while at < designs.size():
		var holder := Node3D.new()
		add_child(holder)
		var maker := StorageMaker.new()
		var labels := []
		for row in ROWS:
			var x := 0.0
			var line := []
			while at < designs.size():
				var d: Dictionary = designs[at]
				var size := FurnitureCatalog.size(rng, d)
				if x > 0.0 and x + size.x > PAGE_W:
					break
				line.append([d, size, x])
				x += size.x + 0.28
				at += 1
			var left := -(x - 0.28) * 0.5
			for p: Array in line:
				var d: Dictionary = p[0]
				var style: String = _args.get("style", FurnitureStyles.pick(rng, FurnitureCatalog.styles(d)))
				var look := _look(rng, d, style)
				var y: float = d.get("hang", 0.0)
				var where := Transform3D(Basis(Vector3.UP, deg_to_rad(float(_args.get("spin", "0")))), Vector3(left + float(p[2]), y, row * 2.9))
				var before := maker.containers.size()
				maker.make(d, p[1], look, where, rng.randi())
				var lb := " + ".join(maker.containers.slice(before).map(func(c): return "%d" % c.lb))
				lb += " lb" if lb != "" else ""
				labels.append([Vector3(left + float(p[2]) + float(p[1].x) * 0.5, 0.0, row * 2.9 + float(p[1].z) + 0.12), FurnitureCatalog.title(d, look), lb])
		page += 1
		if page < int(pages[0]) or page > int(pages[-1]):
			holder.free()
			continue
		add_meshes(maker, holder)
		for l: Array in labels:
			var t := Label3D.new()
			t.text = "%s\n%s" % [l[1], l[2]]
			t.font_size = 22
			t.pixel_size = 0.0026
			t.outline_size = 6
			t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			t.autowrap_mode = TextServer.AUTOWRAP_WORD
			t.width = 330
			t.rotation.x = -PI * 0.5
			t.position = l[0] + Vector3(0, 0.02, 0.1)
			holder.add_child(t)
		cam.position = Vector3(0, 5.6, 13.0)
		cam.look_at(Vector3(0, 0.62, 2.0))
		await _frames()
		var path := String(_args.path).replace(".png", "_%d.png" % page)
		get_viewport().get_texture().get_image().save_png(path)
		print("Saved screenshot ", path, "  vertices ", maker.main.v.size(), " + ", maker.fine.v.size())
		holder.queue_free()


func _frames() -> void:
	RenderingServer.render_loop_enabled = true
	for _f in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false


func _showroom() -> Camera3D:
	# Rooms get no sun either: a roof shades them.
	(get_parent().get_node("Sun") as Node3D).visible = false
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	cam.current = true
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_.mesh = plane
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.albedo_color = Color(0.45, 0.42, 0.38)
	floor_.material_override = grey
	add_child(floor_)
	return cam


func _poster() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_args.get("seed", "1"))
	var cam := _showroom()
	var maker := StorageMaker.new()
	var rows := String(_args.ids).split("/")
	var n := 0
	var wide := 0.0
	var z := 0.0
	var gap := float(_args.get("gap", "0.22"))
	for row in rows:
		var line := []
		var x := 0.0
		var deep := 0.0
		for id in row.split(","):
			var d := FurnitureCatalog.design(id)
			var size := FurnitureCatalog.size(rng, d)
			line.append([d, size, x])
			x += size.x + gap
			deep = maxf(deep, size.z)
		wide = maxf(wide, x - gap)
		for e: Array in line:
			var d: Dictionary = e[0]
			var styles := FurnitureCatalog.styles(d)
			var style: String = styles[n % styles.size()] if _args.get("style", "") == "each" else String(_args.get("style", FurnitureStyles.pick(rng, styles)))
			n += 1
			maker.make(d, e[1], _look(rng, d, style), Transform3D(Basis.IDENTITY, Vector3(-(x - gap) * 0.5 + float(e[2]), d.get("hang", 0.0), z + deep - float(e[1].z))), rng.randi())
		z += deep + float(_args.get("space", "1.1"))
	add_meshes(maker, self)
	z -= float(_args.get("space", "1.1"))
	var to := Vector3(0, float(_args.get("look", "0.7")), z * 0.5)
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var dist := wide * 0.54 / (tan(deg_to_rad(cam.fov) * 0.5) * ratio) + z * 0.5
	var yaw := deg_to_rad(float(_args.get("yaw", "0")))
	var pitch := deg_to_rad(float(_args.get("pitch", "23")))
	cam.position = to + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.look_at(to)
	await _frames()
	get_viewport().get_texture().get_image().save_png(_args.path)
	print("Saved screenshot ", _args.path)


# ------------------------------------------------------------------ checks

## --kind=home, office, mcfatface, allmart, weijer, speedball, clownbitch, tacoshell, burgerqueen, vulvalean, hospital, weed, gunpawn, bunker, mall, capitol, police, stadium, school or storage: only those.
func _designs() -> Array:
	return {"home": FurnitureCatalog.DESIGNS, "office": FurnitureOffice.DESIGNS, "mcfatface": FurnitureMcFatface.DESIGNS, "allmart": FurnitureAllMart.DESIGNS, "weijer": FurnitureWeijer.DESIGNS, "hospital": FurnitureHospital.DESIGNS, "speedball": FurnitureSpeedball.DESIGNS, "clownbitch": FurnitureClown.DESIGNS, "tacoshell": FurnitureTaco.DESIGNS, "burgerqueen": FurnitureQueen.DESIGNS, "vulvalean": FurnitureVulvalean.DESIGNS, "weed": FurnitureWeed.DESIGNS, "gunpawn": FurnitureGunPawn.DESIGNS, "bunker": FurnitureBunker.DESIGNS, "mall": FurnitureMall.DESIGNS, "capitol": FurnitureCapitol.DESIGNS, "police": FurnitureJustice.DESIGNS, "stadium": FurnitureStadium.DESIGNS, "school": FurnitureSchool.DESIGNS, "hotel": FurnitureHotel.DESIGNS, "fire": FurnitureFire.DESIGNS, "base": FurnitureMilitary.DESIGNS, "airport": FurnitureAirport.DESIGNS, "dealer": FurnitureDealer.DESIGNS, "storage": FurnitureStorage.DESIGNS, "oddities": FurnitureOddities.DESIGNS}.get(_args.get("kind", ""), FurnitureCatalog.all()).duplicate()


## Like in a room: what is a weed shop's, a gun store's or a pawn shop's comes in one of its looks, what is a school's or a hotel's in the colors of one.
static func _look(rng: RandomNumberGenerator, d: Dictionary, style: String) -> Dictionary:
	if String(d.id).begins_with("su_"):
		var brand: Array = SelfStorage.BRANDS[rng.randi() % SelfStorage.BRANDS.size()]
		return {"title": "", "hue": brand[2], "hue2": brand[3], "howl": rng.randf() < 0.5, "door": "", "pull": "", "feet": ""}
	if String(d.id).begins_with("sc_"):
		var some := {"i": rng.randi() % 40, "x": 1, "k": "h", "g": [9, 12], "l": ["red", "old", "new"][rng.randi() % 3], "n": "Test High School", "t": ["Eagles", "Trojans", "Wildcats", ""][rng.randi() % 4], "tc": 0}
		var c := Schools.colors(some)
		return {"title": "", "hue": c[0], "hue2": c[1], "theme": some.i, "site": some, "room": 6.0, "door": "", "pull": "", "feet": ""}
	if String(d.id).begins_with("ho_"):
		var br := rng.randi_range(-1, Hotels.BRANDS.size() - 1)
		var hotel := {"i": rng.randi() % 40, "x": rng.randi() % 9999, "y0": 1, "k": ["m", "l", "h", "i", "c"][rng.randi() % 5], "br": br, "l": ["tan", "log", "brick"][rng.randi() % 3], "y": 0, "n": "Wagon Wheel Motel" if br < 0 else Hotels.BRANDS[br][0]}
		var c := Hotels.colors(hotel)
		return {"title": "", "hue": c[0], "ink": c[1], "hue2": c[2], "theme": hotel.i, "site": hotel, "room": 5.0, "taste": HotelMaker.taste(hotel), "door": "", "pull": "", "feet": ""}
	if String(d.id).begins_with("mb_"):
		var post := {"i": rng.randi() % 40, "x": rng.randi() % 9999, "y0": 1, "a": ["a", "f", "c", "n"][rng.randi() % 4], "k": "armory", "base": "", "n": "Pine Lake Armory", "set": Military.SET}
		var c := Military.colors(post)
		return {"title": "", "hue": c[0], "hue2": c[1], "ink": c[2], "theme": post.i, "site": post, "room": 4.4, "door": "", "pull": "", "feet": ""}
	if String(d.id).begins_with("fs_"):
		var fire := {"i": rng.randi() % 40, "x": rng.randi() % 9999, "y0": 1, "k": ["c", "t", "a"][rng.randi() % 3], "l": "red", "num": rng.randi() % 6, "n": "Pine Lake Township Fire Department", "set": Firehouse.SET}
		return {"title": "", "hue": CarCatalog.COLORS[Firehouse.paint(fire)], "hue2": Color(0.9, 0.88, 0.82), "theme": fire.i, "site": fire, "room": 4.4, "door": "", "pull": "", "feet": ""}
	var l := FurnitureCatalog.look(rng, d, style)
	if String(d.id).begins_with("wd_"):
		l["theme"] = rng.randi_range(WeedShop.NIGHT, WeedShop.RAILCAR)
	elif String(d.id).begins_with("dl_"):
		l["theme"] = Dealer.FIRST + rng.randi() % Dealer.NAMES.size()
		l["n"] = rng.randi() % 100
	elif String(d.id).begins_with("gp_"):
		var group := String(d.g[0])
		l["theme"] = GunPawn.FIRST + (int(group.right(1)) if group.begins_with("gp_special_") else rng.randi() % 8)
	return l


func _check() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var built := 0
	var holds := 0
	var looks := {}
	var most := [0, ""]
	var verts := 0
	var heavy := {}
	var t0 := Time.get_ticks_usec()
	for d: Dictionary in _designs():
		var styles := FurnitureCatalog.styles(d)
		for style: String in styles:
			var m := StorageMaker.new()
			var size := FurnitureCatalog.size(rng, d)
			var look := _look(rng, d, style)
			m.make(d, size, look, Transform3D.IDENTITY, rng.randi())
			built += 1
			var n := m.main.v.size() + m.fine.v.size()
			verts += n
			heavy[d.id] = maxi(n, heavy.get(d.id, 0))
			if n > most[0]:
				most = [n, d.id]
			looks[d.id + look.title + str(look.get("arm", "")) + str(look.door) + str(look.pull) + str(look.feet)] = true
			var box := AABB(size * 0.5, Vector3.ZERO)
			for b: FurnitureKit.Buf in [m.main, m.fine]:
				for p in b.v:
					if not p.is_finite():
						print("  not a number in ", d.id)
						bad += 1
						break
					box = box.expand(p)
				# (Alpha 1 shows a print of the weed shops' sheet.)
				if not String(d.id).left(3) in ["wd_", "gp_", "cg_"] and d.id != "mb_rucks" and Array(b.c).any(func(c): return c.a > 0.999 and not c.is_equal_approx(Color(Skins.SECOND, 1.0))):
					print("  a color without a texture in ", d.id)
					bad += 1
				for q in b.idx:
					if q >= b.v.size():
						print("  bad index in ", d.id)
						bad += 1
						break
			var high := maxf(size.y, d.get("tall", 0.0))
			if style == styles[0] and d.id.begins_with("o_") and (box.end.y > high + 0.02 and not d.get("on", false) or box.position.y < -0.05):
				print("  %s is %.2f m high, not %.2f, from %.2f" % [d.id, box.end.y, high, box.position.y])
			var over := maxf(maxf(-box.position.x, box.end.x - size.x), maxf(-box.position.z, box.end.z - size.z))
			if over > 0.075 and style == styles[0]:
				print("  %s sticks out %.2f m %s" % [d.id, over, look.title])
			if n == 0:
				print("  nothing drawn for ", d.id)
				bad += 1
			if d.has("lb") and m.containers.is_empty():
				print("  no container in ", d.id)
				bad += 1
			for c: Dictionary in m.containers:
				if style == styles[0]:
					holds += 1
				if int(c.lb) <= 0 or String(c.name) == "":
					print("  bad container in ", d.id, " ", c)
					bad += 1
	print("FURNITURE designs=%d (%d can be searched, %d compartments) built=%d looks=%d bad=%d" % [_designs().size(),
		_designs().filter(func(d): return d.has("lb")).size(), holds, built, looks.size(), bad])
	var ids := heavy.keys()
	ids.sort_custom(func(a, b): return heavy[a] > heavy[b])
	print("FURNITURE heaviest: ", ", ".join(ids.slice(0, 10).map(func(i): return "%s %d" % [i, heavy[i]])))
	print("FURNITURE vertices: mean %d, most %d (%s); %.2f ms a piece" % [verts / built, most[0], most[1], (Time.get_ticks_usec() - t0) / 1000.0 / built])
