class_name ToolTest
extends Node
## Automated checks of tools for cars (CarTools, ToolLoot, ToolModels):
##   godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0 --tools=rules     every tool has a model, a use and a place to be found; which tool does what
##   ... --tools=1                         in the game: work on a car with tools out of the trunk and off the ground, a flat tire, a dead battery, a locked car
##   ... --tools=sheet --shot=out.png      pictures of all tools (without --headless)
##   ... --tools=views --shot=out.png      a mechanic's tool board, bench, cart and floor jack
##   ... --tools=window --shot=out.png     the mechanics window with tools at hand, and what the lists say

var main: Node
var player: Player
var carry: Carry
var car_test: CarTest
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("TOOLS %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	carry = main.carry
	car_test = CarTest.new()
	add_child(car_test)
	car_test.main = main
	car_test.player = player
	car_test.streamer = main.streamer
	car_test.cars = main.cars
	var path: String = args.get("path", "tools.png")
	match String(args.tools):
		"rules":
			_things()
			_uses()
			_places()
			_trunks()
		"sheet":
			await _sheet(path)
		"views":
			await _views(path)
		"window":
			await _window(path)
		_:
			player.set_flying(false)
			await _game()
	print("TOOLS %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


static func _some(ids: Array) -> Array:
	return ids.map(func(id): return Items.make(id))


# ------------------------------------------------------------------ rules

func _things() -> void:
	var trouble := []
	for id: String in CarTools.ALL:
		var box: AABB = ItemLooks.of(Items.make(id)).box
		if box.size.length() < 0.05 or box.size.length() > 1.6 or absf(box.position.y) > 0.002:
			trouble.append("%s looks %s" % [id, box])
		if Items.info(id).lb <= 0.0 or not Items.known(id):
			trouble.append(id + " weight")
	_check("models", trouble.is_empty(), "%d new tools %s" % [CarTools.ALL.size(), trouble])
	trouble = CarTools.ABOUT.keys().filter(func(id): return not Items.known(id))
	for id: String in CarTools.ALL:
		if not CarTools.ABOUT.has(id):
			trouble.append(id + " says nothing")
	var used := {"jumper_cables": 1, "jump_pack": 1, "slim_jim": 1, "tire_pump": 1, "tire_plugs": 1}
	for n: String in CarTools.NEEDS:
		for id: String in CarTools.NEEDS[n]:
			used[id] = 1
	for h: Array in CarTools.HELPS:
		used[h[0]] = 1
	for id: String in CarTools.ALL.keys() + used.keys():
		if not used.has(id) or not CarTools.ABOUT.has(id) or not Items.known(id):
			trouble.append(id + " has no use, no words or no item")
	_check("uses and words", trouble.is_empty(), "%d tools do something %s" % [used.size(), trouble])
	for table: Dictionary in [ToolLoot.MECHANIC, ToolLoot.SHELVES, ToolLoot.COMPUTER, ToolLoot.TOOLBOX, ToolLoot.GARAGE, ToolLoot.CLOSET, ToolLoot.STATION, ToolLoot.DRAWER, ToolLoot.POLICE, ToolLoot.TRUNK, ToolLoot.WORK, ToolLoot.PATROL, ToolLoot.CASE]:
		for id: String in table:
			if not Items.known(id):
				trouble.append(id)
	for id: String in VulvaleanMaker.LOOSE + VulvaleanMaker.BOARD + ToolModels.HANG.keys():
		var kit := FurnitureKit.new()
		ToolModels.draw(kit, id, Color.RED)
		if not Items.known(id) or kit.main.v.is_empty():
			trouble.append(id + " can't be drawn")
	_check("places name things that exist", trouble.is_empty(), str(trouble))


func _uses() -> void:
	var plain := _some(["wrench", "screwdriver", "lug_wrench", "jack"])
	var plan := CarTools.plan("tire_fl", ["lug_wrench", "jack"], "off", plain)
	_check("the plain tools change nothing", is_equal_approx(plan.time, 1.0) and is_equal_approx(plan.odds, 0.0) and plan.with == ["lug_wrench", "jack"], str(plan))
	var better := CarTools.plan("tire_fl", ["lug_wrench", "jack"], "off", plain + _some(["impact_gun", "floor_jack", "rubber_mallet"]))
	_check("better ones do", better.time < 0.6 and better.odds > 0.15 and "impact_gun" in better.with and "floor_jack" in better.with and not "jack" in better.with, str(better))
	var worse := CarTools.plan("hood", ["wrench"], "off", _some(["pliers"]))
	_check("pliers for a wrench", worse.time > 1.4 and worse.odds < -0.1, str(worse))
	_check("nothing for it", CarTools.why_not(["wrench", "jack"], _some(["wrench", "screwdriver"])) == "You need a car jack." and CarTools.why_not(["screwdriver"], []) == "You need a screwdriver.", CarTools.why_not(["wrench", "jack"], _some(["wrench"])))
	var s := CarState.found("tools", "impaler", 0, "house")
	var trouble := []
	for p: String in s.parts:
		for way: String in ["off", "on", "both"]:
			var all := CarTools.plan(p, s.rule(p).tools, way, _some(CarTools.ABOUT.keys()))
			var few := CarTools.plan(p, s.rule(p).tools, way, plain)
			if all.time > few.time or all.odds < few.odds or all.time < CarTools.LEAST_TIME - 0.001 or all.odds > CarTools.MOST_ODDS + 0.001 or not all.wants.is_empty():
				trouble.append("%s %s %s" % [p, way, all])
			if CarTools.why_not(s.rule(p).tools, plain) != "":
				trouble.append(p + " needs more than the four")
	_check("every part of a car", trouble.is_empty(), str(trouble))
	var said := CarTools.chance(0, 3, CarTools.plan("susp_fl", ["wrench", "jack"], "off", plain + _some(["spring_compressor", "jack_stand", "spray_lube"])).odds)
	_check("a beginner with the right tools", said > CarState.chance(0, 3) + 0.2, "suspension at level 0: %d%% instead of %d%%" % [roundi(said * 100.0), roundi(CarState.chance(0, 3) * 100.0)])


func _container(name_: String, room: String, lb: float, n: int) -> Dictionary:
	return {"name": name_, "room": room, "lb": lb, "key": "test%d/%s/%s" % [n, name_, room]}


func _places() -> void:
	var met := {}
	var how := {}
	for e: Array in [["rolling toolbox", "vv_bay", 350.0], ["three-bank toolbox", "vv_bay", 1800.0], ["tool cart", "vv_bay", 200.0], ["mechanic's bench", "vv_bay", 600.0], ["parts shelves", "vv_store", 700.0], ["diagnostic computer", "vv_bay", 60.0],
			["rolling tool chest", "dl_service", 400.0], ["rolling tool chest", "garage", 400.0], ["wide tool cabinet", "cl_workshop", 900.0], ["toolbox", "barn", 50.0], ["workbench with drawers", "garage", 450.0], ["steel shelves", "garage", 500.0],
			["metal shelves", "cl_storage", 300.0], ["store shelf", "sb_shop", 200.0], ["kitchen drawers", "kitchen", 60.0], ["chest of drawers", "bedroom", 60.0], ["refrigerator", "garage", 100.0]]:
		var sum := 0
		var none := 0
		var lb := 0.0
		for n in 400:
			var c := _container(e[0], e[1], e[2], n)
			var list := CarLoot.in_container(c)
			ToolLoot.put_in(c, list)
			var tools := list.filter(func(it): return CarTools.ABOUT.has(it.id))
			for it: Dictionary in tools:
				met[it.id] = int(met.get(it.id, 0)) + 1
			sum += tools.size()
			none += 1 if tools.is_empty() else 0
			lb = maxf(lb, Items.weight_of(list))
			if n == 0:
				var again := []
				ToolLoot.put_in(c, again)
				var twice := []
				ToolLoot.put_in(c, twice)
				if str(again) != str(twice):
					_check("the same every time", false, e[0])
		how["%s in %s" % [e[0], e[1]]] = [sum / 400.0, none / 4]
		print("TOOLS      %-24s %-12s %.1f tools, none in %d%%, up to %.0f of %.0f lb" % [e[0], e[1], sum / 400.0, none / 4, lb, e[2]])
		if lb > float(e[2]):
			_check(e[0], false, "too full")
	_check("toolboxes of mechanics have tools", how["rolling toolbox in vv_bay"][0] > 2.5 and how["rolling toolbox in vv_bay"][1] <= 5 and how["three-bank toolbox in vv_bay"][0] > how["rolling toolbox in vv_bay"][0])
	_check("those at home fewer", how["rolling tool chest in garage"][0] > 1.2 and how["rolling tool chest in garage"][0] < how["rolling toolbox in vv_bay"][0] + 0.5)
	_check("none in the bedroom or the fridge", how["chest of drawers in bedroom"][0] == 0.0 and how["refrigerator in garage"][0] == 0.0)
	var nowhere := CarTools.ALL.keys().filter(func(id): return int(met.get(id, 0)) == 0)
	_check("every tool lies somewhere", nowhere.is_empty(), str(nowhere))
	# What hangs and lies about in a shop for everybody to see.
	var seen := {}
	for d: String in ["v_board", "v_bench", "v_cart", "v_box_wide", "v_jack", "workbench_steel"]:
		for k in 40:
			for sacked: bool in [false, true]:
				var maker := StorageMaker.new()
				if sacked:
					maker.sack = Ransack.with(Ransack.PICKED)
				var design := FurnitureCatalog.design(d)
				var rng := RandomNumberGenerator.new()
				rng.seed = k
				maker.make(design, FurnitureCatalog.size(rng, design), FurnitureTest._look(rng, design, FurnitureCatalog.styles(design)[0]), Transform3D.IDENTITY, k)
				var n := 0
				for t: Dictionary in maker.things:
					if not Items.known(t.id):
						_check(d, false, t.id)
					if CarTools.ABOUT.has(t.id):
						n += 1
						if not sacked:
							met[t.id] = 1
				var e: Array = seen.get(d, [0.0, 0.0])
				e[int(sacked)] += n / 40.0
				seen[d] = e
	_check("tools to be seen", (seen.v_board as Array)[0] > 5.0 and (seen.v_bench as Array)[0] > 3.0, "on each, and after people came by: %s" % seen)
	# A tool case is taken with what is in it, and is the same when it is looked into first.
	var cases := range(200).map(func(n): return (ToolLoot.in_case(n).holds as Array).size())
	_check("tool cases", cases.max() <= 9 and cases.reduce(func(a, b): return a + b) > 400 and str(ToolLoot.in_case(5)) == str(ToolLoot.in_case(5)), "%d tools in 200" % cases.reduce(func(a, b): return a + b))


func _trunks() -> void:
	var out := {}
	for kind: String in ["impaler", "silveradont_wt", "econo_lie", "police", "poomaster", "fire_pumper"]:
		if not CarCatalog.ALL.has(kind):
			continue
		var n := 0
		var by := {}
		for k in 200:
			var s := CarState.found("trunk%d" % k, kind, 0, "house")
			for it: Dictionary in Items.all_in(s.trunk):
				if CarTools.ABOUT.has(it.id):
					n += 1
					by[it.id] = int(by.get(it.id, 0)) + 1
			if Items.weight_of(s.trunk) > float(s.info().trunk):
				_check(kind, false, "trunk too full")
		out[kind] = n / 200.0
		if kind in ["impaler", "police"]:
			print("TOOLS      in 200 of %s: %s" % [kind, by])
	_check("trunks", out.impaler > 0.5 and out.silveradont_wt > out.impaler, str(out))


# ------------------------------------------------------------------ in the game

func _game() -> void:
	var cars: Cars = main.cars
	cars.no_gift = true
	player.skills.still = false
	await car_test._wait(1.0)
	var menu: CarMenu = main.car_menu
	var road := car_test._road()
	var d: Vector2 = road[1]
	car_test._sweep(road[0], d, road[2])
	var o := d.orthogonal()
	var c := car_test._put("crapalier", road[0] + d * 14.0, d)
	var other := car_test._put("impaler", road[0] + d * 14.0 + o * 3.4, d)
	var s := c.state
	_check("two cars", c != null and other != null)
	carry.list = []
	carry.tell()
	s.trunk = []
	s.glove = []
	# A locked car and a slim jim.
	s.locked = true
	s.key_in = false
	s.key_at = ""
	car_test._beside(c)
	await car_test._wait(0.5)
	await car_test._press(JOY_BUTTON_X)
	_check("locked", menu.is_open() and menu.choices[0][0] == "smash", str(menu.choices))
	await car_test._press(JOY_BUTTON_B)
	carry.take(Items.make("slim_jim"))
	var tries := 0
	while s.locked and tries < 30:
		tries += 1
		await car_test._wait(0.3)
		await car_test._press(JOY_BUTTON_X)
		if tries == 1:
			_check("the slim jim is offered", menu.choices[0][0] == "slim", str(menu.choices))
		await car_test._choose("slim")
		await car_test._until(func(): return menu.busy.is_empty(), Vector2.ZERO, 20.0)
	_check("opened without breaking the window", not s.locked and s.has("win_fl"), "%d tries" % tries)
	# Tools in the trunk and on the ground count.
	await car_test._wait(0.3)
	menu.open(c)
	menu.pick("work")
	menu.window.picked = menu.window.order.find("tire_fl")
	menu.window.paint()
	_check("no tools", menu.window.acts()[0].why == "You need a lug wrench.", "%s | %s" % [menu.window._needs.text, menu.window._with.text])
	s.trunk.append(Items.make("impact_gun"))
	main.searcher.stash.put_down(Items.make("floor_jack"), c.to_global(Vector3(-c.half - 1.0, 0.0, 0.6)))
	await car_test._wait(0.2)
	menu.window.paint()
	var a: Dictionary = menu.window.acts()[0]
	_check("from the trunk and the ground", a.why == "" and a.secs < 5.0 and a.odds > CarState.chance(menu.level(), a.level) + 0.1, "%s, %.1f s, %.0f%%" % [menu.window._with.text.replace("\n", " / "), a.secs, a.odds * 100.0])
	var off := await car_test._do("tire_fl", JOY_BUTTON_A, func(): return not s.has("tire_fl"))
	_check("tire off", off > 0, "%d tries" % off)
	off = await car_test._do("tire_fl", JOY_BUTTON_A, func(): return s.has("tire_fl"))
	_check("tire on", off > 0, "%d tries" % off)
	# A flat tire.
	s.parts.tire_fl = 0.0
	cars.changed(s.id)
	menu.window.picked = menu.window.order.find("tire_fl")
	menu.window.paint()
	_check("flat: a third thing to do", menu.window.acts().size() == 3 and menu.window.acts()[2].why == "You need a tire plug kit.", menu.window._act.text.replace("\n", " / "))
	carry.take(Items.make("tire_plugs", {"n": 2}))
	s.trunk.append(Items.make("tire_pump"))
	off = await car_test._do("tire_fl", JOY_BUTTON_X, func(): return s.good("tire_fl") > 0.0)
	_check("mended", off == 1 and s.good("tire_fl") > 20.0 and s.good("tire_fl") <= CarState.PLUGGED_BEST and carry.count("tire_plugs") == 1, "%.0f%%, %d plugs left" % [s.good("tire_fl"), carry.count("tire_plugs")])
	await car_test._press(JOY_BUTTON_B)
	await car_test._wait(0.4)
	# A dead battery.
	s.charge = 0.01
	s.key_in = true
	other.state.charge = 0.9
	carry.take(Items.make("jumper_cables"))
	menu.open(c)
	_check("cables are offered", menu.choices.any(func(e): return e[0] == "cables" and e[1].contains("Impaler")), str(menu.choices))
	menu.pick("cables")
	await car_test._until(func(): return menu.busy.is_empty(), Vector2.ZERO, 20.0)
	_check("jumped", s.charge > 0.25 and other.state.charge < 0.9 and c.why_not() == "", "%.2f, the other %.2f" % [s.charge, other.state.charge])
	s.charge = 0.0
	other.state.charge = 0.05
	await car_test._wait(0.3)
	menu.open(c)
	menu.pick("cables")
	_check("not from a dead one", menu.busy.is_empty() and s.charge == 0.0, menu._message.text)
	carry.take(Items.make("jump_pack", {"cond": 100}))
	var times := 0
	while times < 6:
		s.charge = 0.0
		await car_test._wait(0.3)
		menu.open(c)
		if not menu.choices.any(func(e): return e[0] == "pack"):
			menu.close()
			break
		menu.pick("pack")
		await car_test._until(func(): return menu.busy.is_empty(), Vector2.ZERO, 20.0)
		if s.charge < 0.25:
			break
		times += 1
	_check("a jump pack is good for three", times == 3, "%d times" % times)
	# What a toolbox in the lists says.
	await car_test._wait(0.3)
	var lists: LootLists = main.searcher.lists
	menu.open(c)
	menu.pick("trunk")
	await car_test._wait(0.3)
	_check("the lists say what it is good for", lists.about().contains("wrench") or lists.about().contains("pump"), lists.about())
	main.searcher.close()


# ------------------------------------------------------------------ pictures

func _stage() -> Array:
	main.hud.visible = false
	for n: Node in main.get_children():
		if n is CanvasLayer:
			n.visible = false
	var root := Node3D.new()
	main.add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var cam := Camera3D.new()
	cam.fov = 34.0
	root.add_child(cam)
	cam.make_current()
	return [root, cam]


func _show(root: Node3D, mesh: Mesh, at: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Laid.material({"mat": null, "buf": 1}, "out")
	m.transform = at
	root.add_child(m)


func _floor(root: Node3D, wide: float, deep: float, c := Color(0.40, 0.42, 0.44)) -> void:
	var p := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(wide, deep)
	p.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	p.material_override = mat
	root.add_child(p)


func _sheet(path: String) -> void:
	var st := _stage()
	var root: Node3D = st[0]
	var ids := CarTools.ALL.keys()
	_floor(root, 6.0, 4.0)
	var x := -1.15
	var z := -0.62
	var row := 0.0
	for k in ids.size():
		var look := ItemLooks.of(Items.make(ids[k], {"v": k}))
		var box: AABB = look.box
		var w := maxf(box.size.x, 0.12)
		if x + w > 1.25:
			x = -1.15
			z += row + 0.10
			row = 0.0
		_show(root, look.mesh, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, 0.0, z + box.size.z * 0.5)))
		x += w + 0.10
		row = maxf(row, box.size.z)
	(st[1] as Camera3D).look_at_from_position(root.global_position + Vector3(0, 2.6, 1.9), root.global_position + Vector3(0, 0, 0.0))
	await _shoot(path)


func _shoot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if path.ends_with(".png"):
		img.save_png(path)
	else:
		img.save_jpg(path, 0.9)
	print("Saved ", path)


func _views(path: String) -> void:
	var st := _stage()
	var root: Node3D = st[0]
	_floor(root, 12.0, 8.0, Color(0.46, 0.45, 0.43))
	var x := -2.7
	for e: Array in [["v_bench", 3], ["v_cart", 5], ["v_box_wide_chest", 2], ["v_jack", 4]]:
		var d := FurnitureCatalog.design(e[0])
		var rng := RandomNumberGenerator.new()
		rng.seed = e[1]
		var maker := StorageMaker.new()
		var size := FurnitureCatalog.size(rng, d)
		maker.make(d, size, FurnitureTest._look(rng, d, FurnitureCatalog.styles(d)[0]), Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), e[1])
		_show(root, maker.main.mesh(), Transform3D.IDENTITY)
		if not maker.fine.v.is_empty():
			_show(root, maker.fine.mesh(), Transform3D.IDENTITY)
		x += size.x + 0.25
	var board := FurnitureCatalog.design("v_board")
	var maker := StorageMaker.new()
	maker.make(board, Vector3(1.9, 1.1, 0.03), FurnitureTest._look(RandomNumberGenerator.new(), board, FurnitureCatalog.styles(board)[0]), Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.62, 0.0)), 11)
	_show(root, maker.main.mesh(), Transform3D.IDENTITY)
	_show(root, maker.fine.mesh(), Transform3D.IDENTITY)
	(st[1] as Camera3D).look_at_from_position(root.global_position + Vector3(-0.4, 1.75, 5.6), root.global_position + Vector3(-0.4, 1.25, 0.2))
	await _shoot(path)


func _window(path: String) -> void:
	player.set_flying(false)
	main.cars.no_gift = true
	car_test._shot = path
	await car_test._wait(1.0)
	var road := car_test._road()
	var d: Vector2 = road[1]
	car_test._sweep(road[0], d, road[2])
	var c := car_test._put("silveradont", road[0] + d * 14.0, d)
	c.state.parts.tire_fl = 0.0
	c.refresh()
	carry.list = _some(["socket_set", "impact_gun", "torque_wrench", "caliper_tool", "jumper_cables", "slim_jim", "trim_tool", "multimeter"]) + [Items.make("tire_plugs", {"n": 3}), Items.make("jump_pack", {"cond": 66})]
	c.state.trunk = _some(["floor_jack", "jack_stand", "tire_pump", "rubber_mallet", "breaker_bar", "wrench_set"])
	c.state.charge = 0.05
	car_test._beside(c)
	player.camera.make_current()
	await car_test._wait(0.5)
	var menu: CarMenu = main.car_menu
	menu.open(c)
	await car_test._wait(0.3)
	await car_test._save("menu")
	menu.pick("work")
	for p: String in ["tire_fl", "brake_fl", "susp_fl"]:
		menu.window.picked = menu.window.order.find(p)
		menu.window.paint()
		await car_test._wait(0.2)
		await car_test._save(p)
	menu.close()
	await car_test._wait(0.3)
	menu.open(c)
	menu.pick("trunk")
	await car_test._wait(0.3)
	await car_test._save("trunk")
