class_name GearTest
extends Node
## Automated checks of camping gear and army gear (Gear):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --gear=rules     every thing has a model, a weight, a place to be found; what it does
##   ... --gear=1                      in the game: wear a pack, a vest and a belt, light lamps, set up a tent, sleep in it, pack it up
##   ... --gear=sheet --shot=out.png   pictures of all things, packed and set up  [--part=packs]
##   ... --gear=worn --shot=out.png    pictures of somebody who wears them
##   ... --gear=camp --shot=out.png    pictures of a camp for families and one for soldiers  [--only=army]

const SHEETS := {
	"packs": [["day_pack", "backpack", "hydration_pack", "sling_bag", "dry_bag", "hiking_pack", "trekking_pack", "frame_pack", "hunting_pack", "canoe_pack"], ["assault_pack", "molle_ruck", "alice_pack", "army_duffel", "medic_bag", "haversack", "gear_bag"]],
	"vests": [["fishing_vest", "hunting_vest", "tactical_vest", "plate_carrier", "chest_rig", "web_gear"], ["fanny_pack", "butt_pack", "pistol_belt", "gas_mask_bag", "army_first_aid", "first_aid_kit"]],
	"sleep": [["sleeping_bag", "mummy_bag", "kids_bag", "winter_bag", "air_mattress"], ["foam_pad", "army_mat", "sleep_system", "bivy", "wool_blanket", "poncho_liner", "camp_pillow"], ["camp_cot", "army_cot"]],
	"tents": [["solo_tent", "dome_tent", "big_dome", "tunnel_tent", "tipi_tent", "frame_tent"], ["cabin_tent", "bell_tent", "wall_tent"], ["pup_tent", "arctic_tent", "crew_tent", "camo_net"], ["hunting_blind", "canopy", "tarp", "camp_chair", "camp_stool", "camp_table"]],
	"kitchen": [["ice_chest", "water_can"], ["canteen", "army_canteen", "big_canteen", "thermos", "trail_bottle", "water_filter", "water_tablets"], ["mre", "mess_kit", "trail_mix", "energy_bar", "fd_chili_mac", "hardtack"]],
	"light": [["propane_lantern", "led_lantern", "storm_lantern", "candle_lantern", "headlamp", "angle_light", "glow_stick", "fire_steel"], ["compass", "army_compass", "trail_map", "field_manual", "paracord", "carabiner", "whistle", "signal_mirror", "bear_spray", "walkie_talkie"]],
	"tools": [["field_radio", "tackle_box", "tomahawk", "folding_shovel"]],
	"blades": [["machete", "combat_knife", "bayonet", "survival_knife", "folding_saw", "multitool"]],
}

var main: Node
var player: Player
var carry: Carry
var stash: Stash
var items: ItemTest
var good := 0
var bad := 0
var _only := ""


func _check(what: String, ok: bool, more := "") -> void:
	print("GEAR %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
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
	var path: String = args.get("path", "gear.png")
	_only = args.get("only", "")
	match args.gear:
		"rules":
			_things()
			_places()
			_rest()
		"sheet":
			await _sheets(path, args.get("part", ""))
		_:
			await items._until(func(): return main.streamer.pending_count() == 0, 30.0)
			match args.gear:
				"worn":
					await _worn_views(path)
				"camp":
					await _camp(path)
				_:
					await _wearing()
					await _outside()
	RenderingServer.render_loop_enabled = true
	print("GEAR %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ rules

const FOODS := ["trail_mix", "energy_bar"]


func _things() -> void:
	var odd := []
	var points := 0
	var most := [0, ""]
	var ids := Gear.ALL.keys() + FOODS + ["backpack", "gear_bag"]
	for id: String in ids:
		for v in 8:
			var look := ItemLooks.of(Items.make(id, {"v": v}))
			var n: int = look.buf.v.size()
			var box: AABB = look.box
			points += n if v == 0 else 0
			if n > most[0]:
				most = [n, id]
			# How heavy it is for its size, against water: cloth and air are light, steel is not.
			if n < 12 or n > 4000 or box.get_longest_axis_size() > 1.9 or absf(box.position.y) > 0.002 or look.buf.v.size() != look.buf.c.size():
				odd.append("%s %d: %d points, %s" % [id, v, n, box])
				break
	_check("every thing has a model", odd.is_empty(), "%d things, %d points on average, most %s. %s" % [ids.size(), points / ids.size(), most, odd])
	var lost := []
	var sought := {}
	for k: String in Ransack.KINDS:
		for id: String in Ransack.KINDS[k]:
			sought[id] = true
	for id: String in Gear.ALL:
		var it := Items.make(id)
		if Items.weight(it) <= 0.0 or not sought.has(id):
			lost.append(id)
	_check("everybody takes some of them first", lost.is_empty(), str(lost))
	# A bag goes into a bigger one, never the other way round, and what is long doesn't go in at all.
	var ruck := Items.make("molle_ruck")
	var day := Items.make("day_pack")
	_check("bags in bags", Items.no_room(ruck, day) == "" and Items.no_room(day, ruck) != "" and Items.no_room(day, Items.make("sleeping_bag")) == "" and Items.no_room(day, Items.make("fishing_rod")) != ""
		and Items.no_room(Items.make("chest_rig"), Items.make("mre")) == "" and Items.no_room(Items.make("fanny_pack"), Items.make("mre")) != "",
		"%s | %s | %s" % [Items.no_room(ruck, day), Items.no_room(day, Items.make("sleeping_bag")), Items.no_room(Items.make("chest_rig"), Items.make("mre"))])
	var slots := {}
	for id: String in Gear.ALL:
		var s := Items.slot(id)
		slots[s] = int(slots.get(s, 0)) + 1
		if s in ["pack", "waist", "chest"] and (Items.cap(id) <= 0.0 or Items.less(id) <= 0.0):
			lost.append(id)
	_check("what is worn holds something", lost.is_empty(), "%s %s" % [slots, lost])
	# Set up and packed again it is the same thing, no bigger than its design says (but for a hem and its pegs).
	var wrong := []
	for id: String in Gear.SETS:
		if id == Gear.FIRE:
			continue
		if not FurnitureCatalog.has(Gear.design_of(id)):
			wrong.append(id + ": no design")
			continue
		var piece := Gear.set_up(Items.make(id, {"v": 3}), "test")
		var look := ItemLooks.of(piece)
		var real := ItemLooks._box(look.buf.v)
		var s: Vector3 = piece.made.s
		var back := Gear.packed(piece)
		if back.get("id", "") != id or int(back.get("v", -1)) != 3 or absf(Items.weight(piece) - Items.weight(Items.make(id))) > 0.05 or real.position.x < -0.21 or real.position.z < -0.12 or real.end.x > s.x + 0.21 or real.end.z > s.z + 0.16 or real.end.y > s.y + 0.45 or real.position.y < -0.02:
			wrong.append("%s: %s against %s, back %s, %.1f lb" % [id, real, s, back, Items.weight(piece)])
	_check("set up and packed up", wrong.is_empty(), "%d kinds. %s" % [Gear.SETS.size(), wrong])


## All of it can be found somewhere, and nothing is looked for that isn't there.
func _places() -> void:
	var met := {}
	var unknown := []
	for t: Dictionary in [GearLoot.TENT, GearLoot.CAMPER, GearLoot.COOKING, GearLoot.TOTE, GearLoot.HOME, GearLoot.CLOSET, GearLoot.FOOTLOCKER, GearLoot.LOCKER, GearLoot.SUPPLY, GearLoot.RUCKS, GearLoot.MEDIC,
			GearLoot.BUNKER, GearLoot.POLICE, GearLoot.FIRE, GearLoot.OUTFITTER, GearLoot.TRUNK]:
		for id: String in t:
			met[id] = true
			if not Items.known(id) and not ItemKinds.GOODS.has(id):        # (or any thing of such a row)
				unknown.append(id)
	for kind: String in ItemKinds.GOODS:
		for e: Array in ItemKinds.GOODS[kind].slice(1):
			met[e[0]] = true
			if not Items.known(e[0]):
				unknown.append(e[0])
	for id: String in GearLoot.FILLED:
		for e: Array in GearLoot.FILLED[id]:
			if not Items.known(e[0]) and not ItemKinds.GOODS.has(e[0]):
				unknown.append(e[0])
	for e: Array in CarLoot.ARMY:
		if not Items.known(e[0]):
			unknown.append(e[0])
	var nowhere := (Gear.ALL.keys() + FOODS).filter(func(id): return not met.has(id))
	_check("all of it can be found", nowhere.is_empty() and unknown.is_empty(), "nowhere: %s, unknown: %s" % [nowhere, unknown])
	# What is in some containers.
	var said := []
	for c: Array in [["two-person tent", "tent", "cl_camping", 60], ["camping tote", "cl_storage", "cl_camping", 90], ["footlocker", "mb_bunk", "mb_footlocker", 70], ["wall locker", "mb_locker", "mb_wallocker", 180],
			["stack of army crates", "mb_supply", "mb_crates", 200], ["rack of rations", "", "bk_rations", 520], ["rack of camping gear", "shop", "cg_rack", 220], ["metal shelves", "garage", "shelf", 200]]:
		var n := 0
		var lb := 0.0
		for q in 200:
			var list := []
			GearLoot.put_in({"key": "test/%d" % q, "name": c[0], "room": c[1], "design": c[2], "lb": c[3]}, list)
			n += list.size()
			lb = maxf(lb, Items.weight_of(list) / float(c[3]))
		said.append("%s %.1f (%.0f %%)" % [c[0], n / 200.0, lb * 100.0])
		_check("in a %s" % c[0], n > 0 and lb <= 1.0)
	print("GEAR things in them on average, and how full the fullest is: ", ", ".join(said))
	var kit := GearLoot.filled("first_aid_kit", 0, RandomNumberGenerator.new())
	_check("a first aid kit has bandages in it", Items.has(kit.get("holds", []), "bandage_box"), str(kit))


func _rest() -> void:
	var bag := FurnitureCatalog.design("cg_sleeping_bag")
	var pad := FurnitureCatalog.design("cg_foam_pad")
	var cot := FurnitureCatalog.design("mb_cot")
	var tent := FurnitureCatalog.design("cg_dome_tent")
	var bed: Dictionary = FurnitureCatalog.design("bed_double") if FurnitureCatalog.has("bed_double") else FurnitureCatalog.in_group("bed")[0]
	var c := [Gear.comfort(tent, []), Gear.comfort(pad, []), Gear.comfort(bag, []), Gear.comfort(bag, ["foam_pad"]), Gear.comfort(cot, ["wool_blanket"]), Gear.comfort(cot, ["winter_bag"]), Gear.comfort(bed, [])]
	_check("the better the bed, the longer the night", c == [c[0], c[1], c[2], c[3], c[4], c[5], c[6]] and c[0] < c[1] and c[1] < c[2] and c[2] < c[3] and c[3] < c[4] and c[4] < c[5] and c[6] == 1.0, str(c))
	var it := Items.make("glow_stick")
	Gear.switch(it)
	var on := not Gear.light(it).is_empty()
	var stays := Gear.switch(it) != ""
	it.shines = Foods.clock - 30000.0
	_check("a glow stick lasts eight hours", on and stays and Gear.light(it).is_empty() and Items.note(it) == "used up")
	_check("knives open cans", not Foods.opener([Items.make("combat_knife")]).is_empty())


# ------------------------------------------------------------------ in the game

func _steps(n: int) -> void:
	for _k in n:
		await get_tree().physics_frame


func _open_ground() -> bool:
	# A lawn or a field without anything on it.
	var from: Vector3 = player.global_position
	for ring in 24:
		for k in 8:
			var p := from + Vector3(12.0 + ring * 6.0, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p - Vector3.UP * 60.0, 1)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.985:
				continue
			var shape := BoxShape3D.new()
			shape.size = Vector3(11, 3.0, 11)
			var s := PhysicsShapeQueryParameters3D.new()
			s.shape = shape
			s.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * 2.3)
			s.exclude = [player.get_rid()]
			if not player.get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty():
				continue
			if main.streamer.daylight_at(hit.position + Vector3.UP) < 0.97:
				continue
			player.set_flying(false)
			player.global_position = hit.position + Vector3.UP * 0.1
			player.velocity = Vector3.ZERO
			await _steps(20)
			return true
	return false


func _give(id: String, more := {}) -> Dictionary:
	var it := Items.make(id, more)
	carry.list.append(it)
	carry.tell()
	return it


func _wearing() -> void:
	var was := carry.weight()
	var rig := _give("chest_rig")
	var belt := _give("butt_pack")
	var pack := _give("molle_ruck")
	var hands := carry.weight()
	Items.inside(rig).append(Items.make("mre"))
	Items.inside(belt).append(Items.make("trail_mix"))
	Items.inside(pack).append(Items.make("sleeping_bag"))
	var loose := carry.weight()
	for it: Dictionary in [rig, belt, pack]:
		carry.put_on(it)
	_check("three things to wear at once", is_same(carry.worn("chest"), rig) and is_same(carry.worn("waist"), belt) and is_same(carry.worn("pack"), pack) and carry.weight() < loose - 8.0
		and absf(carry.eases(rig) - 0.35) < 0.001 and absf(carry.eases(belt) - 0.40) < 0.001, "%.1f lb with %.1f of it empty, %.1f worn; %s, %s" % [loose - was, hands - was, carry.weight() - was, Items.note(rig), Items.note(pack)])
	await get_tree().process_frame
	await get_tree().process_frame
	var seen: Array = main.worn_looks.shown.map(func(s): return s[0].id)
	_check("to be seen on the body, with the sleeping bag under the pack", seen.has("chest_rig") and seen.has("butt_pack") and seen.has("molle_ruck") and seen.has("sleeping_bag"), str(seen))
	var plates := _give("plate_carrier")
	carry.put_on(plates)
	_check("a plate carrier takes its place and stops bites", is_same(carry.worn("chest"), plates) and not rig.has("on") and absf(float(player.armor.call("chest")) - 0.92) < 0.001 and float(player.armor.call("neck")) == 0.0, carry.free_places())
	# Tools that do for others.
	for id: String in ["shovel", "flashlight"]:
		carry.list = carry.list.filter(func(it): return it.id != id)
	carry.tell()
	var without: bool = not player._belt.has("shovel") and not player._belt.has("flashlight")
	_give("folding_shovel")
	_give("headlamp")
	_check("a folding shovel digs, a headlamp shines", without and player._belt.has("shovel") and player._belt.has("flashlight"))
	# A game that was saved: what is worn is worn again.
	var saved: Array = bytes_to_var(var_to_bytes(carry.list))
	carry.wear(saved)
	_check("still worn after loading", carry.worn("chest").get("id", "") == "plate_carrier" and carry.worn("waist").get("id", "") == "butt_pack" and carry.worn("pack").get("holds", []).size() == 1)
	carry.list = carry.list.filter(func(it): return it.id in Carry.TOOLS)
	carry.tell()


func _outside() -> void:
	if not await _open_ground():
		_check("some open ground", false)
		return
	if main.atv != null:                 # (it may stand right at the door of a tent)
		main.atv.queue_free()
		main.atv = null
	var placer: Placer = main.placer
	var laid: Laid = stash.laid
	var before := laid.count()
	# --- lamps
	var lamp := _give("propane_lantern")
	var dark := ItemLooks.key_of(lamp)
	Gear.switch(lamp)
	laid._shine()
	var hand: bool = laid._lamps.any(func(o): return o.visible and o.get_meta("carried"))
	carry.drop(lamp)
	laid.put(lamp, Transform3D(Basis.IDENTITY, laid.on_ground(player.global_position + Vector3(0, 0, -2.0))))
	laid._shine()
	var stands: bool = laid._lamps.any(func(o): return o.visible and not o.get_meta("carried") and o.global_position.distance_to(player.global_position) < 4.0)
	_check("a lantern shines in the hand and on the ground", hand and stands and ItemLooks.key_of(lamp) != dark, "%s, %s" % [hand, stands])
	Gear.switch(lamp)
	laid.relight(lamp)
	_check("and goes out", laid._lamps.all(func(o): return not o.visible))
	# --- a fire
	var wood := _give("firewood")
	carry.list = carry.list.filter(func(it): return not it.id in Cooking.LIGHTS)
	var fires := []
	for turn in 2:
		if turn == 1:
			wood = _give("firewood")
			_give("fire_steel")
		placer.unpack(wood)
		player.set_look(0.6 + turn * 1.4, -0.75)
		await _steps(6)
		placer._aim()
		var built := placer.put()
		await _steps(4)
		stash.hearths.look()
		var there: Array = stash.hearths.shown.filter(func(h): return h.s.kind == "fire")
		fires.append([built, there.size(), there.filter(func(h): return h.s.lit).size(), carry.has("firewood")])
	_check("firewood becomes a campfire, which burns if there is something to light it with", fires == [[true, 1, 0, false], [true, 2, 1, false]], "%s %s" % [fires, placer.why])
	for h: Dictionary in stash.hearths.shown.filter(func(o): return o.s.kind == "fire"):
		laid.take(h.r)
	# --- every kind of tent, bag and cot
	var stood := []
	var failed := []
	for id: String in Gear.SETS:
		if id == Gear.FIRE:
			continue
		var it := _give(id, {"v": 2})
		placer.unpack(it)
		var ok := false
		for turn in 24:
			player.set_look(TAU * turn / 24.0, -0.62 if turn < 12 else -0.80)
			await _steps(2)
			placer._aim()
			if not placer.where.is_empty():
				ok = placer.put()
				break
		if not ok:
			failed.append("%s: %s" % [id, placer.why])
			placer.stop()
			if carry.list.all(func(o): return o.id != id):
				failed.append(id + " is lost")
			carry.list = carry.list.filter(func(o): return o.id != id)
			continue
		await _steps(3)
		var r: Dictionary = laid._all().filter(func(o): return o.it.has("made") and Gear.packs_into(FurnitureCatalog.design(o.it.made.d)) == id)[0]
		if not r.has("node"):
			laid._timer = 0.0
			await _steps(3)
		var foot: Vector3 = laid.place_of(r).origin
		if foot.distance_to(player.global_position) > 6.0 or not r.has("node"):
			failed.append("%s stands %.1f m away" % [id, foot.distance_to(player.global_position)])
		if not (r.get("containers", []) as Array).all(func(c): return stash.of(c).is_empty()):
			failed.append(id + " isn't empty")
		if id in Gear.WALK_IN and not await _walk_in(r):
			failed.append(id + ": no way in")
		var hit := {"laid": r}
		var light := carry.room_for(Items.make(id))
		placer.pack_up(hit)
		var lies := laid._all().filter(func(o): return o.it.id == id and int(o.it.v) == 2)
		if laid._all().has(r) or carry.list.any(func(o): return o.id == id and int(o.v) == 2) != light or lies.size() != (0 if light else 1):
			failed.append("%s doesn't pack up" % id)
		else:
			stood.append(id)
		for o: Dictionary in lies:
			laid.take(o)
		carry.list = carry.list.filter(func(o): return o.id != id)
		carry.tell()
	_check("everything can be set up and packed again", failed.is_empty(), "%d kinds. %s" % [stood.size(), failed])
	_check("nothing is left over", laid.count() == before + 1, "%d, %d: %s" % [laid.count(), before, laid._all().map(func(o): return o.it.id)])
	# --- a night in a tent
	var tent := _give("dome_tent")
	placer.unpack(tent)
	for turn in 24:
		player.set_look(TAU * turn / 24.0, -0.62)
		await _steps(2)
		placer._aim()
		if not placer.where.is_empty() and placer.put():
			break
	await _steps(12)
	var r: Dictionary = laid._all().filter(func(o): return o.it.id == "cg_dome_tent")[0]
	await items._look(laid.place_of(r) * Vector3(0, 0.5, 0))
	await _steps(12)
	var searcher: Searcher = main.searcher
	searcher._timer = 0.0
	searcher._process(0.1)
	var prompt := searcher.prompt(true)
	_check("prompt at a tent", prompt.contains("Pack it up") and prompt.contains("Sleep"), prompt)
	var sleeper: Sleeper = main.survivor.sleeper
	sleeper.awake = 5.0 * 3600.0
	sleeper.lie_down(FurnitureCatalog.design("cg_dome_tent"))
	var hard := sleeper.most
	sleeper.wake()
	for id: String in ["sleeping_bag", "foam_pad"]:
		_give(id)
	sleeper.awake = 5.0 * 3600.0
	sleeper.lie_down(FurnitureCatalog.design("cg_dome_tent"))
	_check("a bag and a pad make a longer night", sleeper.on and sleeper._hidden and hard > 3600.0 and sleeper.most > hard * 2.0, "%.1f h on the ground, %.1f h with them" % [hard / 3600.0, sleeper.most / 3600.0])
	sleeper.wake()
	# --- things in it: it can't be packed up
	var c: Dictionary = r.containers[0]
	stash.of(c).append(Items.make("mre"))
	stash.changed(c)
	_check("not with things in it", placer.why_not_pack({"laid": r}).contains("Take the things"), placer.why_not_pack({"laid": r}))
	# --- from a list: R3
	var lists: LootLists = searcher.lists
	lists.show_around(stash)
	lists.side = 1
	lists.on[1] = 0
	lists.paint()
	lists.at[1] = lists._groups[1].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == "sleeping_bag")
	lists.paint()
	var hint := lists.hint(true)
	var about := lists.about()
	lists.wear()
	_check("R3 rolls out the sleeping bag", hint.contains("R3   Roll it out") and about.contains("40") and placer.is_open() and placer._whole, "%s | %s" % [hint, about])
	placer.stop()
	_check("B packs it up again", not placer.is_open() and carry.has("sleeping_bag"))


## Through the doorway of a tent one can stand in, and not through its walls.
func _walk_in(r: Dictionary) -> bool:
	var there: Transform3D = stash.laid.place_of(r)
	var deep: float = (r.it.made.s as Vector3).z
	var keep := player.global_transform
	var ok := []
	for way: Array in [[Vector3(0, 0.15, deep * 0.5 + 0.8), Vector3(0, 0, -1)], [Vector3(-(r.it.made.s as Vector3).x * 0.5 - 0.8, 0.15, 0.3), Vector3(1, 0, 0)]]:
		player.global_position = there * way[0]
		player.velocity = Vector3.ZERO
		await _steps(3)
		for _k in 90:
			player.velocity = there.basis * (way[1] as Vector3) * 2.0 + Vector3.DOWN
			player.move_and_slide()
			await get_tree().physics_frame
		var p := there.affine_inverse() * player.global_position
		ok.append(p.z < deep * 0.5 - 0.75 if ok.is_empty() else p.x < -(r.it.made.s as Vector3).x * 0.2)
		if not ok[-1]:
			print("GEAR %s: at %s of %s" % [r.it.id, p, r.it.made.s])
	player.global_transform = keep
	await _steps(2)
	return ok == [true, true]


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = false          # nobody sees what is before the picture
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
	RenderingServer.render_loop_enabled = false
	main.hud.visible = false
	main.survivor.hud.visible = false
	main.prompt.modulate.a = 0.0
	for a: Array in player._arms():
		a[1].put(false)


func _sheets(path: String, part: String) -> void:
	_clear_view()
	var food := FoodTest.new()
	add_child(food)
	food.main = main
	food.player = player
	for name_: String in SHEETS:
		if part != "" and not name_ in part.split(","):
			continue
		for v in ([0, 1] if name_ != "tents" else [0]):
			var cam := food._table((SHEETS[name_] as Array).map(func(row): return row.map(func(id):
				var it := Items.make(id, {"v": v + (row.find(id) if v == 0 else row.find(id) * 3 + 1)})
				if v == 1 and Gear.lights(id):
					Gear.switch(it)
				return it)))
			# What lies flat is leaned toward who looks.
			for g: MeshInstance3D in cam.get_parent().find_children("*", "MeshInstance3D", false, false):
				if g.mesh is ArrayMesh and g.mesh.get_aabb().size.y < 0.06 and name_ in ["tools", "blades"]:
					g.basis = Basis(Vector3.RIGHT, 1.1)
					g.position += Vector3(0, g.mesh.get_aabb().size.z * 0.45, 0)
			await _save(path, "%s_%d" % [name_, v])
			cam.get_parent().queue_free()
	if part == "" or "up" in part.split(","):
		await _set_up_sheet(path)


## Everything that can be set up, in rows.
func _set_up_sheet(path: String) -> void:
	var rows := {"up_tents": [["solo_tent", "dome_tent", "big_dome", "tunnel_tent"], ["cabin_tent", "tipi_tent", "bell_tent", "wall_tent"], ["pup_tent", "arctic_tent", "crew_tent", "frame_tent"], ["hunting_blind", "canopy", "tarp", "camo_net"]],
		"up_beds": [["sleeping_bag", "mummy_bag", "kids_bag", "winter_bag", "sleep_system", "bivy"], ["foam_pad", "army_mat", "air_mattress", "camp_cot", "army_cot", "wool_blanket", "poncho_liner"], ["camp_chair", "camp_stool", "camp_table"]]}
	for name_: String in rows:
		for v in 2:
			var root := Node3D.new()
			add_child(root)
			root.global_position = player.global_position + Vector3(0, 60, 0)
			var floor_ := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(60, 60)
			floor_.mesh = plane
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.40, 0.46, 0.30)
			floor_.material_override = m
			root.add_child(floor_)
			var z := 0.0
			var wide := 0.0
			for row: Array in rows[name_]:
				var looks := row.map(func(id): return ItemLooks.of(Gear.set_up(Items.make(id, {"v": row.find(id) + v * 3}), "x")))
				var w := 0.0
				var deep := 0.0
				for l: Dictionary in looks:
					w += (l.box as AABB).size.x + 0.5
					deep = maxf(deep, (l.box as AABB).size.z)
				var x := -w * 0.5
				z += deep * 0.5
				for l: Dictionary in looks:
					var g := MeshInstance3D.new()
					g.mesh = l.mesh
					g.material_override = Laid.material(l, "out")
					root.add_child(g)
					var half: float = (l.box as AABB).size.x * 0.5 + 0.25
					g.transform = Transform3D(Basis(Vector3.UP, 0.25), Vector3(x + half, 0, z)) * (l.turn as Transform3D)
					x += half * 2.0
				z += deep * 0.5 + 0.8
				wide = maxf(wide, w)
			var cam := Camera3D.new()
			root.add_child(cam)
			cam.fov = 40.0
			var need := maxf(wide * 0.82, z * 0.95)
			cam.position = Vector3(0, need * 0.75, z * 0.5 + need * 1.05)
			cam.look_at(root.global_position + Vector3(0, 0.4, z * 0.5))
			cam.make_current()
			await _save(path, "%s_%d" % [name_, v])
			root.queue_free()


func _worn_views(path: String) -> void:
	_clear_view()
	await _open_ground()
	player.set_third_person(true)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 40.0
	for set_: Array in [["hiker", ["trekking_pack", "fanny_pack"], "foam_pad", 0], ["soldier", ["molle_ruck", "plate_carrier", "pistol_belt"], "sleep_system", 2], ["veteran", ["alice_pack", "web_gear", "butt_pack"], "wool_blanket", 0],
			["hunter", ["hunting_pack", "hunting_vest"], "", 0], ["angler", ["day_pack", "fishing_vest"], "sleeping_bag", 1], ["police", ["assault_pack", "tactical_vest"], "", 3], ["rig", ["chest_rig", "sling_bag"], "", 1], ["old", ["frame_pack"], "sleeping_bag", 0]]:
		if _only != "" and not set_[0] in _only.split(","):
			continue
		carry.list = carry.list.filter(func(it): return it.id in Carry.TOOLS)
		for it: Dictionary in carry.list:
			it.erase("on")
		for id: String in set_[1]:
			var it := _give(id, {"v": set_[3]})
			carry.put_on(it)
			if Items.slot(id) == "pack" and set_[2] != "":
				Items.inside(it).append(Items.make(set_[2], {"v": 1}))
		carry.tell()
		for v: Array in [["front", Vector3(-0.7, 1.35, -2.6)], ["back", Vector3(1.1, 1.45, 2.5)]]:
			var b := Basis(Vector3.UP, player.rotation.y)
			await _steps(8)
			cam.global_position = player.global_position + b * v[1]
			cam.look_at(player.global_position + Vector3.UP * 1.0)
			cam.make_current()
			await _save(path, "%s_%s" % [set_[0], v[0]])
	cam.queue_free()


## A camp of a family and one of soldiers on a meadow.
func _camp(path: String) -> void:
	_clear_view()
	if not await _open_ground():
		_check("some open ground", false)
		return
	var laid: Laid = stash.laid
	var mid := player.global_position
	var put := func(id: String, x: float, z: float, yaw: float, v := 0, up := true) -> void:
		var p := mid + Vector3(x, 0, z)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p - Vector3.UP * 3.0, 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return
		var it := Items.make(id, {"v": v})
		if not up and Gear.lights(id):
			Gear.switch(it)
		if id == "campfire":
			it.heat.merge({"wood": Cooking.WOOD_LASTS * 2.0, "lit": true, "burnt": true}, true)
		laid.put(Gear.set_up(it, stash._name()) if up and Gear.sets_up(id) else it, Transform3D(Basis(Vector3.UP, yaw), laid.on_ground(hit.position)))
	for camp: Array in [["family", [["cabin_tent", -3.4, -4.2, 0.35, 0], ["dome_tent", 0.4, -5.2, 0.0, 4], ["tipi_tent", 4.6, -4.4, -0.45, 0], ["solo_tent", 5.6, -0.2, -1.1, 1], ["campfire", 0.2, -0.8, 0.0, 0], ["camp_chair", -1.4, -0.9, 1.4, 0],
				["camp_chair", -0.7, -2.2, 0.4, 1], ["camp_chair", 1.6, -1.5, -0.9, 4], ["camp_table", -3.8, -0.4, 1.2, 0], ["canopy", -6.6, 0.2, 0.3, 2]],
			[["ice_chest", -2.7, -1.5, 0.6, 1], ["storm_lantern", 1.2, 0.4, 0.3, 0], ["hiking_pack", 2.2, -2.9, -0.3, 1], ["trekking_pack", 2.8, -2.8, 0.2, 4], ["propane_lantern", -1.4, 0.4, 0.0, 0], ["fishing_rod", 2.7, 0.6, 0.4, 0], ["tackle_box", 2.2, 0.0, -0.4, 0]]],
			["army", [["crew_tent", -3.6, -4.4, 0.3, 0], ["arctic_tent", 1.6, -5.4, 0.0, 0], ["pup_tent", 5.4, -2.8, -0.7, 2], ["army_cot", -3.4, 0.0, 1.0, 0], ["sleep_system", 2.8, -0.6, -0.5, 0], ["bivy", 4.2, 0.6, -0.6, 1], ["camo_net", -7.6, -0.6, 0.2, 0], ["campfire", 0.2, -0.6, 0.0, 0]],
			[["molle_ruck", -1.2, -2.3, 0.2, 1], ["alice_pack", -0.4, -2.6, -0.1, 0], ["army_duffel", 0.5, -2.7, 0.1, 0], ["water_can", -1.8, -1.6, 0.5, 0], ["field_radio", 1.6, -2.4, -0.4, 0], ["mre", 0.9, 0.7, 0.5, 2], ["folding_shovel", 1.9, 0.6, 0.6, 0], ["plate_carrier", -1.7, 0.5, 0.4, 1], ["army_canteen", 1.3, 0.2, 0.0, 0]]]]:
		if _only != "" and _only != camp[0]:
			continue
		for e: Array in camp[1]:
			put.call(e[0], e[1], e[2], e[3], e[4])
		for e: Array in camp[2]:
			put.call(e[0], e[1], e[2], e[3], e[4], false)
		player.global_position = mid + Vector3(0, 0.1, 14.0)
		await _steps(30)
		laid._shine()
		stash.hearths.look()
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.fov = 55.0
		for v: Array in [["wide", Vector3(0.4, 2.6, 6.2), Vector3(-0.2, 0.7, -2.6)], ["near", Vector3(3.0, 1.5, 2.6), Vector3(-1.2, 0.5, -2.2)]]:
			cam.global_position = mid + v[1]
			cam.look_at(mid + v[2])
			cam.make_current()
			await _save(path, "%s_%s" % [camp[0], v[0]])
		cam.queue_free()
		for r: Dictionary in laid._all():
			laid.take(r)
		await _steps(5)
		player.global_position = mid + Vector3.UP * 0.1
