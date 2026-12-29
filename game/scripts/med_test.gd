class_name MedTest
extends Node
## Automated checks of med kits and medical supplies (Medicine, MedLoot):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --med=rules      what is in kits and cabinets, what each treatment uses up
##   ... --med=1                       in the game: find a kit in a house, look into it, take it, treat wounds out of it, sleep with a pill
##   ... --med=sheet --shot=out.png    pictures of all kits and supplies
##                                 --in=garage in another kind of building
##   ... --med=views --shot=out.png    pictures: kits in rooms, the lists of an open one, the health page; --only=rooms, lists, health or treat

const SHEET := [["med_kit", "trauma_bag", "medic_bag"], ["wall_med_kit", "first_aid_kit", "army_first_aid", "car_med_kit"],
	["splint", "trauma_dressing", "bandage", "antiseptic_wipe", "suture_kit", "tweezers", "gauze", "bandage_box", "antiseptic", "painkillers", "sleeping_pills", "antibiotics"]]

var main: Node
var player: Player
var carry: Carry
var stash: Stash
var items: ItemTest
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("MED %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	carry = main.carry
	stash = main.searcher.stash
	items = ItemTest.new()
	add_child(items)
	items.main = main
	items.world = main.streamer
	items.player = player
	items.carry = carry
	items.stash = stash
	items.searcher = main.searcher
	items.placer = main.placer
	var path: String = args.get("path", "med.png")
	match args.med:
		"rules":
			_things()
			_loot()
			_treat()
			_rest()
		"sheet":
			await _sheet(path)
		_:
			await items._until(func(): return main.streamer.pending_count() == 0, 60.0)
			await get_tree().create_timer(1.0).timeout
			var it := await items._go_in(args.get("in", "house"))
			if it.is_empty():
				_check("a house to go into", false)
			elif args.med == "views":
				await _views(it, path, args.get("only", ""))
			else:
				await _in_the_game(it)
	RenderingServer.render_loop_enabled = true
	print("MED %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _rng(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


# ------------------------------------------------------------------ rules

func _things() -> void:
	var odd := []
	var points := 0
	for id: String in Medicine.ALL.keys() + Medicine.KITS:
		for v in 4:
			var look := ItemLooks.of(Items.make(id, {"v": v}))
			var box: AABB = look.box
			points += look.buf.v.size() if v == 0 else 0
			if look.mesh == null or absf(box.position.y) > 0.003 or box.size.length() > 0.9 or box.size.length() < 0.03:
				odd.append("%s %s" % [id, box])
		if Items.weight(Items.make(id)) <= 0.0 or Ransack.wanted(id) != Ransack.WANTED.meds:
			odd.append(id + ": weight, or nobody wants it")
	_check("every thing has a model", odd.is_empty(), "%d points in all. %s" % [points, odd])
	var empty := []
	var unknown := []
	var full := {}
	for id: String in Medicine.KITS:
		var n := 0
		for k in 200:
			var kit := MedLoot.found(id, _rng(k))
			n += (kit.get("holds", []) as Array).size()
			if kit.get("holds", []).is_empty():
				empty.append(id)
			if Items.weight_of(kit.holds) > Items.cap(id) + 0.01:
				empty.append(id + " too full")
		full[id] = snappedf(n / 200.0, 0.1)
		# All that should be in it fits.
		for e: Array in MedLoot.PACKED[id]:
			if not Items.known(e[0]):
				unknown.append(e[0])
			elif Items.no_room(Items.make(id), Items.make(e[0])) != "":
				unknown.append("%s in %s: %s" % [e[0], id, Items.no_room(Items.make(id), Items.make(e[0]))])
	_check("no kit is empty, nor too full", empty.is_empty(), "kinds of things on average: %s %s" % [full, empty])
	_check("what belongs into a kit fits into it", unknown.is_empty(), str(unknown))
	var all := {}
	for id: String in Medicine.KITS:
		for k in 100:
			for it: Dictionary in Items.all_in([MedLoot.found(id, _rng(k))]):
				all[it.id] = true
	_check("bandages, splints, wipes, painkillers and sleeping pills are in kits", ["bandage", "splint", "antiseptic_wipe", "painkillers", "sleeping_pills"].all(func(id): return all.has(id)), str(all.keys()))
	_check("a kit is the same every time", str(MedLoot.in_kit("med_kit", "a/1")) == str(MedLoot.in_kit("med_kit", "a/1")) and str(MedLoot.in_kit("med_kit", "a/1")) != str(MedLoot.in_kit("med_kit", "a/2")))


func _loot() -> void:
	for c: Array in [["first aid cabinet", "break", "o_firstaid", 10], ["emergency supplies", "", "o_defib", 25], ["medicine cabinet", "bathroom", "medicine", 15], ["linen cabinet", "bathroom", "linen_cabinet", 180], ["nightstand", "bedroom", "nightstand", 30],
			["treatment cart", "hp_treat", "hp_treatcart", 60], ["metal shelves", "garage", "shelf", 200]]:
		var n := 0
		var some := 0
		var heavy := 0.0
		for q in 300:
			var list := []
			MedLoot.put_in({"key": "test/%d" % q, "name": c[0], "room": c[1], "design": c[2], "lb": c[3]}, list)
			n += list.size()
			some += int(not list.is_empty())
			heavy = maxf(heavy, Items.weight_of(list) / float(c[3]))
		_check("in a %s" % c[0], n > 0 and heavy <= 1.0, "something in %d %%, %.1f kinds" % [some / 3, n / 300.0])
	_check("nothing in a refrigerator", MedLoot.table({"name": "refrigerator", "room": "kitchen"}).is_empty())
	var kits := 0
	for q in 1000:
		var car := CarState.new()
		car.id = "test%d" % q
		car.kind = CarCatalog.ALL.keys()[q % CarCatalog.ALL.size()]
		MedLoot.in_car(car)
		kits += int((car.trunk + car.glove).any(func(it): return it.id in Medicine.KITS))
	_check("a kit in some cars", kits > 60 and kits < 200, "%.1f %%" % (kits / 10.0))


func _wounded(kind: String, part := "forearm_l") -> BodyHealth:
	var b := BodyHealth.new()
	b.use_seed(5)
	b.hurt(part, 0.0, kind)
	b.needle = false
	return b


func _ids(b: BodyHealth, part: String, have: Array) -> Array:
	return Medicine.options(b, part, have).map(func(o): return "%s%s" % [o[0], "" if o[3] else "?"])


func _treat() -> void:
	var cut := _wounded("cut")
	_check("with nothing at all: only a strip of cloth", _ids(cut, "forearm_l", []) == ["clean?", "stitch?", "rag"] , str(_ids(cut, "forearm_l", [])))
	var water := Items.make("water_small")
	_check("with water a wound can be rinsed", _ids(cut, "forearm_l", [water])[0] == "rinse")
	var s := Medicine.supplies("rinse", [water])
	carry.begin()
	carry.list.append(water)
	var before: float = Items.liquid(water).oz
	cut.treat("forearm_l", "rinse")
	Medicine.use_up("rinse", s.with, carry)
	_check("which uses water, helps a little and can't be done twice", absf(before - float(Items.liquid(water).oz) - Medicine.RINSE_OZ) < 0.01 and absf(cut.parts.forearm_l.wounds[0].dirt - BodyHealth.RINSED) < 0.01
		and _ids(cut, "forearm_l", [Items.make("water_small")])[0] == "clean?", "%.1f oz, dirt %.2f" % [before - float(Items.liquid(water).oz), cut.parts.forearm_l.wounds[0].dirt])
	# Out of a kit that is carried.
	carry.begin()
	var kit := Items.make("med_kit", {"holds": [Items.make("bandage", {"n": 2}), Items.make("antiseptic_wipe", {"n": 1}), Items.make("splint"), Items.make("painkillers", {"uses": 1}), Items.make("antiseptic")]})
	carry.list.append(kit)
	cut = _wounded("cut")
	var have := carry.every()
	_check("a kit that is carried has what it takes", _ids(cut, "forearm_l", have) == ["clean", "stitch?", "bandage"], str(Medicine.options(cut, "forearm_l", have)))
	for what: String in ["clean", "bandage"]:
		s = Medicine.supplies(what, carry.every())
		cut.treat("forearm_l", what, s.cloth)
		Medicine.use_up(what, s.with, carry)
	_check("the wipe is gone, one bandage left, the arm is clean and bandaged", not Items.has(kit.holds, "antiseptic_wipe") and Items.count(kit.holds, "bandage") == 1 and cut.parts.forearm_l.bandaged and cut.todo("forearm_l").is_empty(), str(kit.holds))
	var bottle: Dictionary = Medicine.supplies("clean", carry.every()).with[0]
	Medicine.use_up("clean", [bottle], carry)
	_check("then disinfectant out of the bottle", bottle.id == "antiseptic" and absf(float(Items.liquid(bottle).oz) - 7.5) < 0.01, Items.note(bottle))
	var leg := _wounded("fracture", "lower_leg_r")
	s = Medicine.supplies("splint", carry.every())
	leg.treat("lower_leg_r", "splint")
	Medicine.use_up("splint", s.with, carry)
	var on: bool = leg.parts.lower_leg_r.wounds[0].splinted and carry.count("splint") == 0
	leg.treat("lower_leg_r", "unsplint")
	Medicine.use_up("unsplint", [], carry)
	_check("a splint goes on the leg, and comes back when it is taken off", on and carry.count("splint") == 1)
	s = Medicine.supplies("pills", carry.every())
	Medicine.use_up("pills", s.with, carry)
	_check("the last painkiller empties the bottle", not carry.has("painkillers") and Medicine.supplies("pills", carry.every()).is_empty())
	var glass := _wounded("glass")
	_check("glass comes out by hand, faster with tweezers", float(Medicine.supplies("pull", []).slow) > 1.5 and float(Medicine.supplies("pull", [Items.make("tweezers")]).slow) == 1.0 and _ids(glass, "forearm_l", [])[0] == "pull")
	var both := [Items.make("trauma_dressing"), Items.make("bandage")]
	_check("a wound that bleeds badly gets the trauma dressing", Medicine.supplies("bandage", both, true).with[0].id == "trauma_dressing" and Medicine.supplies("bandage", both).with[0].id == "bandage")
	var rag := _wounded("cut")
	rag.treat("forearm_l", "clean")
	rag.treat("forearm_l", "rag", Medicine.RAG)
	_check("a strip of cloth brings dirt and doesn't stay clean long", rag.parts.forearm_l.wounds[0].dirt > 0.5 and rag.parts.forearm_l.clean < BodyHealth.BANDAGE_LASTS * 0.4 and rag.bleeding() < 0.5)
	_check("what the lists say", Items.note(Items.make("painkillers")) == "12 doses" and Items.note(Items.make("gauze", {"uses": 1})) == "1 use" and Medicine.about(Items.make("splint")) != "", Medicine.about(Items.make("sleeping_pills")))
	carry.begin()


func _rest() -> void:
	var b := BodyHealth.new()
	b.treat("", "sleep")
	var there := b.drowsy
	var copy := BodyHealth.new()
	copy.restore(JSON.parse_string(JSON.stringify(b.save())))
	b.pass_time(60.0 * (BodyHealth.SLEEPY + 1.0))
	_check("a sleeping pill works half an hour, also in a saved game", there == BodyHealth.SLEEPY and copy.drowsy == there and b.drowsy == 0.0)
	b.treat("", "sleep")
	_check("nobody takes two", Medicine.why_not("sleeping_pills", b) != "" and Medicine.why_not("painkillers", b) == "")


# ------------------------------------------------------------------ in the game

func _kits(it: Dictionary) -> Array:
	return items._things(it).filter(func(t): return t.id in Medicine.KITS)


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout


## Goes to where a kit can be looked at. Returns whether there is such a place.
func _go_to(it: Dictionary, t: Dictionary) -> bool:
	var spots := HomeTest._walk(it, player, 0.25, items.world.door_of(it.k, it.bi), InteriorBuilder._ring(items.world._loaded[it.k].data.vec.buildings[it.bi]))
	var at: Transform3D = it.node.global_transform * t.at
	var e := items._place_for(it, at, t.box, spots, func(r): return r.has("thing") and is_same(r.thing, t))
	if e.is_empty():
		return false
	await items._stand(e[0])
	await items._look(e[1])
	return true


func _in_the_game(it: Dictionary) -> void:
	var kits := _kits(it)
	_check("kits in the rooms of a house (in the test nearly every room has one)", not kits.is_empty(), str(kits.map(func(t): return t.id)))
	var seen := 0
	var t := {}
	for k: Dictionary in kits:
		if await _go_to(it, k):
			seen += 1
			t = k
		else:
			print("MED out of reach: ", k.id, " ", k.key, " at ", k.at.origin, " ", it.props.filter(func(p): return p.things.has(k)).map(func(p): return p.made[k.of].d))
	_check("somebody can get at them", seen > 0 and seen >= kits.size() - 1, "%d of %d" % [seen, kits.size()])
	if t.is_empty():
		return
	await _go_to(it, t)
	var place := ItemPlace.in_thing(stash, t, it.key)
	var inside := place.items().map(func(o): return o.id)
	_check("there are supplies in it", not inside.is_empty(), "%s: %s" % [t.id, inside])
	main.searcher.target = main.searcher.find(player.eyes(), -player.camera.global_basis.z)
	var could: bool = main.searcher.target.has("it") and main.searcher.target.it.id == t.id
	main.searcher.pick_up()
	var kit := {}
	for o: Dictionary in carry.list:
		if o.id == t.id:
			kit = o
	_check("X takes it with all that is in it", could and kit.get("holds", []).map(func(o): return o.id) == inside)
	if kit.is_empty():
		return
	# Treat a cut out of it.
	Items.add(Items.inside(kit), Items.make("bandage", {"n": 2}))
	Items.add(Items.inside(kit), Items.make("antiseptic_wipe", {"n": 2}))
	carry.tell()
	var bandages := carry.count("bandage") + _box_uses()
	var wipes := carry.count("antiseptic_wipe")
	player.health.safe = false
	player.health.hurt("forearm_l", 0.0, "cut")
	player.health.parts.forearm_l.wounds[0].dirt = 0.8
	await get_tree().create_timer(0.4).timeout
	await _press(JOY_BUTTON_START)
	var page: HealthPage = main.survivor.screen.health_page
	await _press(JOY_BUTTON_A)
	var first: Array = page._choices[0]
	await _press(JOY_BUTTON_A)
	await get_tree().create_timer(3.0).timeout
	await _press(JOY_BUTTON_A)
	await get_tree().create_timer(4.5).timeout
	_check("on the health page a wipe and a bandage out of the kit", first[0] == "clean" and first[2] == "antiseptic wipe" and player.health.parts.forearm_l.bandaged and carry.count("antiseptic_wipe") == wipes - 1
		and carry.count("bandage") + _box_uses() == bandages - 1, "%s, %d of %d bandages left" % [first, carry.count("bandage") + _box_uses(), bandages])
	await _press(JOY_BUTTON_B)
	if main.survivor.screen.is_open():
		await _press(JOY_BUTTON_B)
	await get_tree().create_timer(0.3).timeout
	# A pill straight from the lists, and to bed.
	var pills := Items.make("sleeping_pills", {"uses": 2})
	carry.list.append(pills)
	carry.tell()
	var sleeper: Sleeper = main.survivor.sleeper
	sleeper.awake = 0.0
	var awake := sleeper.why_not()
	main.survivor.screen.open(CharacterScreen.THINGS)
	var lists: LootLists = main.survivor.screen.things_page.lists
	lists._pick(pills)
	var hint := lists.hint(true)
	lists.wear()
	await get_tree().create_timer(1.6).timeout
	_check("R3 takes a pill in the lists", hint.contains("Take one") and int(pills.uses) == 1 and player.health.drowsy > 0.0, "%s | %s" % [lists.about(), Items.note(pills)])
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout
	_check("then somebody who isn't tired can sleep", awake.begins_with("You aren't tired") and sleeper.why_not() == "", "before: %s after: %s" % [awake, sleeper.why_not()])
	sleeper.lie_down()
	var most := sleeper.most / 3600.0
	await get_tree().create_timer(2.0).timeout
	_check("for seven hours", sleeper.on and most >= Sleeper.PILL - 0.01, "%.1f h" % most)
	sleeper.wake()
	# The rest of the kit is still there after a saved game, and what was taken stays taken.
	var kept: ThingsKept = main.kept
	kept.file = "user://med_test.dat"
	var had := str(kit.holds.map(func(o): return [o.id, o.get("n", 1)]))
	kept.save()
	carry.begin()
	stash.gone.clear()
	stash.contents.clear()
	kept.restore()
	var again: Array = carry.list.filter(func(o): return o.id == kit.id)
	_check("saved and loaded", again.size() == 1 and str(again[0].holds.map(func(o): return [o.id, o.get("n", 1)])) == had and stash.gone.get(it.key, {}).has(t.key))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))


func _box_uses() -> int:
	return carry.every().reduce(func(n, o): return n + (Medicine.uses(o) if o.id in ["bandage_box", "gauze"] else int(o.get("n", 1)) if o.id == "trauma_dressing" else 0), 0)


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(0.4).timeout
	RenderingServer.render_loop_enabled = true
	for _k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	path = path.replace(".png", "_%s.png" % name_)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)
	RenderingServer.render_loop_enabled = false


func _clear_view() -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	main.prompt.modulate.a = 0.0
	for a: Array in player._arms():
		a[1].put(false)


func _sheet(path: String) -> void:
	RenderingServer.render_loop_enabled = false
	_clear_view()
	var food := FoodTest.new()
	add_child(food)
	food.main = main
	food.player = player
	for part: Array in [["kits", SHEET.slice(0, 2)], ["supplies", [SHEET[2].slice(0, 6), SHEET[2].slice(6)]]]:
		for v in 2:
			var cam := food._table((part[1] as Array).map(func(row): return row.map(func(id): return Items.make(id, {"v": v}))))
			for g: MeshInstance3D in cam.get_parent().find_children("*", "MeshInstance3D", false, false):
				if g.mesh is ArrayMesh and g.mesh.get_aabb().size.y < 0.04:
					g.basis = Basis(Vector3.RIGHT, 1.0)
					g.position += Vector3(0, g.mesh.get_aabb().size.z * 0.42, 0)
			await _save(path, "%s_%d" % [part[0], v])
			cam.get_parent().queue_free()
	RenderingServer.render_loop_enabled = true


func _views(it: Dictionary, path: String, only: String) -> void:
	RenderingServer.render_loop_enabled = false
	_clear_view()
	var n := 0
	var last := {}
	var had := {}
	for t: Dictionary in _kits(it):
		if had.has(t.id) or not await _go_to(it, t):
			continue
		had[t.id] = true
		last = t
		n += 1
		if only in ["", "rooms"]:
			await _save(path, "room%d_%s" % [n, t.id])
		if n >= (3 if only == "rooms" else 1):
			break
	_check("kits to look at", n > 0, str(had.keys()))
	if last.is_empty() or only == "rooms":
		return
	main.hud.visible = true
	main.searcher._timer = 0.0
	await get_tree().create_timer(0.4).timeout
	main.prompt.modulate.a = 1.0
	if only in ["", "lists"]:
		await _save(path, "prompt")
	var kit := stash.take_thing(last, it.key)
	carry.list.append(kit)
	for id: String in ["bandage", "antiseptic_wipe", "splint", "sleeping_pills", "painkillers"]:
		if not Items.has(kit.holds, id) and Items.no_room(kit, Items.make(id)) == "":
			Items.add(kit.holds, Items.make(id))
	carry.tell()
	await _press(JOY_BUTTON_Y)
	await get_tree().create_timer(0.3).timeout
	var lists: LootLists = main.survivor.screen.things_page.lists
	for k in lists.spots[1].size():
		if (lists.spots[1][k] as ItemPlace).kind == ItemPlace.BAG:
			lists.on[1] = k
	lists.side = 1
	lists.paint()
	if only in ["", "lists"]:
		await _save(path, "lists")
	if only == "lists":
		return
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout
	player.health.safe = false
	player.health.hurt("forearm_l", 20.0, "cut", "a zombie")
	player.health.hurt("lower_leg_r", 0.0, "fracture")
	await _press(JOY_BUTTON_START)
	if only != "treat":
		await _save(path, "health")
	if only == "health":
		return
	await _press(JOY_BUTTON_A)
	await _save(path, "treat")
