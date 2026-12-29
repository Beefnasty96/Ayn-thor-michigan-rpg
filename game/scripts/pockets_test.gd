class_name PocketsTest
extends Node
## Automated checks of lighters (Lighters) and of what the dead have on them (Pockets):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --pockets=rules     lighters burn down and are filled again, who carries what
##   ... --pockets=1                      in the game: search a body, take a knife out of it, open a house and a car with its keys
##   ... --pockets=sheet --shot=out.png   pictures of the lighters and keys
##   ... --pockets=views --shot=out.png   pictures of zombies with something sticking out of them, of a body and what is on it  [--only=stuck|body|door]

const KNIVES := {
	"kitchen": [["kitchen_knife", "bread_knife", "carving_knife"], ["boning_knife", "cleaver", "paring_knife", "steak_knife"]],
	"camping": [["pocket_knife", "folding_knife", "hunting_knife", "bushcraft_knife"], ["skinning_knife", "fillet_knife", "survival_knife", "multitool"]],
	"combat": [["combat_knife", "bayonet", "tanto_knife"], ["boot_knife", "trench_knife", "karambit"]],
}

var main: Node
var player: Player
var world: WorldStreamer
var carry: Carry
var stash: Stash
var pockets: Pockets
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("POCKETS %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	world = main.streamer
	carry = main.carry
	stash = main.searcher.stash
	pockets = main.pockets
	player.health.safe = true
	main.residents.file = "user://pockets_test_%d.dat" % OS.get_process_id()
	match args.pockets:
		"rules":
			_burn_down()
			_fill()
			_strike()
			_buttons()
			await _who_has_what()
			_knives()
		"sheet":
			await _sheet(args.get("path", "pockets.png"))
		_:
			await _until(func(): return world.pending_count() == 0 and world.has_surface(world.to_world(player.global_position)), 60.0)
			if args.pockets == "views":
				await _views(args.get("path", "pockets.png"), args.get("only", ""))
			else:
				_stand_free()
				main.crowd.paths.space = player.get_world_3d().direct_space_state
				# --only=house: one part of it
				for part: String in ["bodies", "knife", "house", "car", "many"]:
					if args.get("only", part) == part:
						await call("_" + part)
	RenderingServer.render_loop_enabled = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.residents.file))
	print("POCKETS %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(so: Callable, seconds: float) -> void:
	var t := Time.get_ticks_msec()
	while not so.call() and Time.get_ticks_msec() - t < seconds * 1000.0:
		await get_tree().process_frame


func _give(id: String, more := {}) -> Dictionary:
	var it := Items.make(id, more)
	carry.list.append(it)
	carry.tell()
	return it


# ------------------------------------------------------------------ lighters

func _burn_down() -> void:
	for id: String in ["lighter", "zappo_lighter", "torch_lighter"]:
		var it := Items.make(id)
		var burns: float = Lighters.ALL[id].burns
		var was := Foods.clock
		_check("%s is full at first" % id, Lighters.level(it) == 1.0 and not Lighters.burning(it) and Gear.light(it).is_empty())
		Lighters.switch(it)
		_check("%s gives light" % id, Lighters.burning(it) and not Gear.light(it).is_empty())
		Foods.clock += burns * 0.5
		Lighters.put_out(it)
		_check("%s is half empty after half the time" % id, absf(Lighters.level(it) - 0.5) < 0.01, Items.note(it))
		Foods.clock += 5000.0
		_check("%s keeps what is in it" % id, absf(Lighters.level(it) - 0.5) < 0.01)
		Lighters.switch(it)
		Foods.clock += burns
		_check("%s goes out by itself" % id, not Lighters.burning(it) and Gear.light(it).is_empty() and Lighters.empty(it), Items.note(it))
		_check("%s won't light when it is empty" % id, Lighters.switch(it) != "" and not Lighters.burning(it), Lighters.switch(it))
		Foods.clock = was
	var a := Items.make("lighter")
	var b := Items.make("zappo_lighter")
	for it: Dictionary in [a, b]:
		Lighters.switch(it)
		Lighters.let_go(it)
	_check("only a Zappo goes on burning where one puts it down", not Lighters.burning(a) and Lighters.burning(b))


func _fill() -> void:
	var zappo := Items.make("zappo_lighter", {"flame": 0.0})
	var torch := Items.make("torch_lighter", {"flame": 0.0})
	var cheap := Items.make("lighter", {"flame": 0.0})
	var fluid := Items.make("lighter_fluid")
	var can := Items.make("butane_can")
	var gas := Items.filled("gas_can", "gas", 1.0)
	var all := [zappo, torch, cheap, gas, fluid, can]
	_check("a disposable one can't be filled", Lighters.does(cheap, all) == "Light it" and Lighters.use(cheap, all) != "" and Lighters.empty(cheap))
	_check("lighter fluid goes before gasoline", is_same(Lighters.source("zappo_lighter", all), fluid))
	var oz: float = Items.liquid(fluid).oz
	var said := Lighters.use(zappo, all)
	_check("the fluid fills a Zappo", Lighters.level(zappo) == 1.0 and absf(oz - float(Items.liquid(fluid).oz) - 0.25) < 0.001, said)
	said = Lighters.use(torch, all)
	_check("a canister fills a torch lighter", Lighters.level(torch) == 1.0 and absf(Cooking.full(can) - 0.975) < 0.001, said)
	zappo.flame = 0.3
	said = Lighters.use(fluid, all)
	_check("it works from the can as well", Lighters.level(zappo) == 1.0, said)
	_check("and there is nothing more to fill", Lighters.does(fluid, all) == "" and Lighters.does(can, all) == "")
	zappo.flame = 0.0
	said = Lighters.use(zappo, [zappo, gas])
	_check("gasoline does it, too", Lighters.level(zappo) == 1.0, said)
	zappo.flame = 0.0
	_check("water doesn't", Lighters.source("zappo_lighter", [Items.make("water_bottle")]).is_empty() and Lighters.use(zappo, [zappo]) != "")
	var times := 0
	Items.liquid(fluid)
	while times < 50 and not Lighters.source("zappo_lighter", [fluid]).is_empty():
		zappo.flame = 0.0
		Lighters.fill(zappo, fluid)
		times += 1
	_check("a can of fluid is empty some day", times > 8 and times < 20, "%d more times" % times)


func _strike() -> void:
	var was := carry.list.duplicate()
	carry.list.clear()
	_check("no fire without a lighter", not Lighters.strike(carry))
	var box := _give("matches")
	var fires := 0
	while fires < 100 and Lighters.strike(carry):
		fires += 1
	_check("a box of matches lights 32 fires, then it is gone", fires == 32 and not carry.has("matches"), str(fires))
	var it := _give("lighter")
	box = _give("matches")
	fires = 0
	while fires < 100 and not Lighters.empty(it):
		Lighters.strike(carry)
		fires += 1
	_check("a disposable lighter lights 60 fires", fires == 60 and Lighters.matches(box) == 32, str(fires))
	Lighters.strike(carry)
	_check("then come the matches", Lighters.matches(box) == 31)
	carry.list.assign(was)
	carry.tell()


## What the lists say and do.
func _buttons() -> void:
	for id: String in ["lighter", "zappo_lighter", "torch_lighter", "matches", "lighter_fluid", "wallet", "house_key"]:
		for flame in [1.0, 0.4, 0.0]:
			for lit in [false, true]:
				var it := Items.make(id, {"v": 1, "flame": flame})
				if lit and Lighters.is_lighter(id):
					it["shines"] = Foods.clock
				var look := ItemLooks.of(it)
				var n: int = look.buf.v.size()
				if n < 12 or n > 1500 or absf((look.box as AABB).position.y) > 0.002 or (look.box as AABB).get_longest_axis_size() > 0.2:
					_check("%s has a model" % id, false, "%d points, %s" % [n, look.box])
		print("  %s: %s, %s, %.2f lb. %s" % [id, Items.title(Items.make(id)), Items.note(Items.make(id)), Items.weight(Items.make(id)), Gear.about(Items.make(id)) if Lighters.has(id) or id == "lighter_fluid" else ""])


# ------------------------------------------------------------------ who carries what

func _who_has_what() -> void:
	var n := 3000
	var got := {}
	var things := 0
	var none := 0
	var themes := {}
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(world, "zombie_man")
	var cheap := 0
	for q in n:
		z.who = Vector3i(0, 0, -1)
		var rng := RandomNumberGenerator.new()
		rng.seed = q
		z.actor.theme = Wardrobe.random_theme("zombie_man", rng)
		themes[z.actor.theme] = true
		var list := pockets._what(z)
		things += list.size()
		none += 1 if list.is_empty() else 0
		for it: Dictionary in list:
			got[it.id] = got.get(it.id, 0) + 1
			if Items.weight(it) > 3.5 or Items.title(it) == "":
				_check("nothing heavy in a pocket", false, Items.title(it))
			if it.has("car"):
				main.cars.on_bodies.erase(it.car)
	z.queue_free()
	var part := func(id: String) -> float: return 100.0 * float(got.get(id, 0)) / n
	var some := got.keys()
	some.sort_custom(func(a, b): return got[a] > got[b])
	print("  of 100: ", ", ".join(some.map(func(id): return "%s %.1f" % [id, part.call(id)])))
	_check("a few things each", things > n * 1.2 and things < n * 4.0, "%.1f on average, %d of 100 have nothing" % [float(things) / n, 100 * none / n])
	_check("some smoke", part.call("cigarettes") > 8.0 and part.call("cigarettes") < 25.0)
	_check("lighters of all kinds", part.call("lighter") > 8.0 and part.call("zappo_lighter") > 1.5 and part.call("torch_lighter") > 0.3 and part.call("matches") > 0.5)
	_check("wallets", part.call("wallet") > 25.0)
	for t: Array in Pockets.TRADES:
		for theme: String in t[0]:
			if not Wardrobe.catalog().themes.has(theme):
				_check("clothes for %s" % theme, false)
	for theme: String in Pockets.FEW_POCKETS:
		if not Wardrobe.catalog().themes.has(theme):
			_check("clothes for %s" % theme, false)
	for m: Dictionary in [Pockets.DAILY, Pockets.WOMEN, Pockets.LIGHTS_WITH, Pockets.BLADES] + Pockets.TRADES.map(func(t): return t[1]):
		for id: String in m:
			if not Items.known(id) and not ItemKinds.GOODS.has(id):
				_check("%s is a thing" % id, false)


## Every kind of knife opens cans, hangs on the belt or fits a pocket, and is found where it belongs.
func _knives() -> void:
	var odd := []
	for row: String in ["kn_kitchen", "kn_camping", "kn_combat"]:
		for e: Array in ItemKinds.GOODS[row].slice(1):
			var it := Items.make(e[0])
			if not e[0] in Foods.KNIVES or (ItemLooks.of(it).box as AABB).size.x > 0.40 or Items.weight(it) > 1.7 or not (e[0] in ItemKinds.ON_BELT or Items.weight(it) < 0.35):
				odd.append(e[0])
	_check("knives are knives", odd.is_empty(), str(odd))
	var kinds := {"kitchen drawers": ["kitchen", "drawers", "", "kn_kitchen"], "camping tote": ["garage", "tote", "", "kn_camping"], "footlocker": ["mb_bunks", "mb_footlocker", "", "kn_combat"],
		"shelf": ["garage", "shelf", "", "kn_camping"], "tent": ["tent", "tent", "", "kn_camping"]}
	for n: String in kinds:
		var got := {}
		var with := 0
		for q in 400:
			var c := {"key": "test_%d/%s" % [q, n], "name": n, "lb": 100.0, "room": kinds[n][0], "design": kinds[n][1]}
			var list := []
			FoodLoot.put_in(c, list)
			GearLoot.put_in(c, list)
			var mine := list.filter(func(it): return ItemKinds.in_row(kinds[n][3], it.id))
			with += int(not mine.is_empty())
			for it: Dictionary in mine:
				got[it.id] = int(got.get(it.id, 0)) + 1
		_check("knives in a %s" % n, with > 4 and got.size() >= 3, "%.0f of 100: %s" % [with / 4.0, got])
	var blocks := {}
	for q in 100:
		for it: Dictionary in Stash._in_block("house_%d" % q):
			blocks[it.id] = int(blocks.get(it.id, 0)) + 1
	_check("a knife block has knives", blocks.size() == 6, str(blocks))


# ------------------------------------------------------------------ in the game

func _stand_free() -> void:
	player.set_flying(false)
	main.residents.on = false
	main.residents.send_away_or_back()


func _ground(at: Vector3) -> Vector3:
	var g: float = main.crowd.ground(at)
	return Vector3(at.x, g if not is_nan(g) else at.y, at.z)


## A zombie that stands somewhere, with this in it.
func _put(at: Vector3, id := "", where := 0, kind := "zombie_man", yaw := 0.0) -> ZombieShow:
	var share := pockets.share
	pockets.share = 0.0
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(world, kind)
	z.stand(at, yaw)
	for _k in 6:
		await get_tree().physics_frame
	pockets.share = share
	if id != "":
		pockets.stick(z, id, where)
	return z


func _kill(z: ZombieShow) -> void:
	z.injuries.hurt("brain", 100000.0)
	z.react(true)
	await _wait(3.0)


func _open_place(far := 6.0) -> Vector3:
	var from := player.global_position
	for ring in 40:
		for k in 8:
			var p := _ground(from + Vector3(4.0 + ring * 4.0, 0, 0).rotated(Vector3.UP, TAU * k / 8.0))
			var fine := true
			for q in 12:
				var a := _ground(p + Vector3(far * (0.5 if q % 2 == 0 else 1.0), 0, 0).rotated(Vector3.UP, TAU * q / 12.0))
				if absf(a.y - p.y) > 0.5 or not main.crowd.paths.is_free(a + Vector3.UP * 0.05) or not main.crowd.paths.is_clear(p, a):
					fine = false
					break
			if fine:
				return p
	return from


func _stand(at: Vector3, look: Vector3) -> void:
	player.set_flying(false)
	player.global_position = at + Vector3.UP * 0.03
	player.velocity = Vector3.ZERO
	await _wait(0.2)
	var d := look - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.25)


## Beside a body, looking at its chest.
func _stand_at(z: ZombieShow) -> void:
	var chest := z.actor.bone_place("spine_03").origin
	var along := chest - z.actor.bone_place("pelvis").origin
	var side := Vector3(along.z, 0, -along.x).normalized()
	if (chest + side).distance_to(player.global_position) > (chest - side).distance_to(player.global_position):
		side = -side
	await _stand(_ground(chest + side * 0.9), chest)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


func _bodies() -> void:
	var at := _open_place()
	await _stand(at, at + Vector3(0, 1, -3))
	var z := await _put(_ground(at + Vector3(0, 0, -1.6)))
	_check("nothing to search while it stands", pockets.fallen.is_empty())
	await _kill(z)
	_check("it is dead and lies there", z.dead and pockets.fallen.has(z))
	z.has.assign([Items.make("wallet"), Items.make("lighter", {"flame": 0.5}), Items.make("cigarettes")])
	await _stand_at(z)
	var t: Dictionary = main.searcher.target
	_check("one looks at the body", t.has("body") and is_same(t.body, z), str(t.get("name", t)))
	_check("the prompt says so", (main.prompt.text as String).contains("body"), main.prompt.text)
	await _press(JOY_BUTTON_X)
	var s: Searcher = main.searcher
	_check("X searches it", s.is_open() and s.lists.place != null and s.lists.place.c.has("body"), "%s / %s" % [s._title.text, s._where.text])
	if s.is_open():
		var had := carry.count("wallet")
		var before := z.has.size()
		s.lists.move()
		await get_tree().process_frame
		_check("A takes one thing", z.has.size() == before - 1, "%d wallets more" % (carry.count("wallet") - had))
		s.lists.move_all()
		await get_tree().process_frame
		_check("RT takes the rest", z.has.is_empty() and carry.has("wallet") and carry.has("lighter") and carry.has("cigarettes"))
		_check("nothing goes back in", s.lists.place.why_not(Items.make("gum"), ItemPlace.hands(stash)) != "")
		s.close()
	await _wait(0.4)
	_check("an empty body says so", String(main.searcher.target.get("name", "")).contains("nothing"), str(main.searcher.target.get("name", "")))
	z.queue_free()
	await _wait(0.1)
	_check("a body that is gone is forgotten", pockets.fallen.is_empty())


func _knife() -> void:
	var at := player.global_position
	for id: String in Pockets.BLADES:
		for where in Pockets.PLACES.size():
			var z := await _put(_ground(at + Vector3(0, 0, -1.6)), id, where, ["zombie_man", "zombie_woman"][where % 2])
			var far := INF
			if not z.stuck.is_empty():
				far = (z.stuck.model as MeshInstance3D).global_transform.origin.distance_to(z.actor.bone_place(Pockets.PLACES[where][0]).origin)
			if z.stuck.is_empty() or far > 0.5:
				_check("a %s sticks at %d" % [id, where], false, "%.2f m" % far)
			z.queue_free()
			await get_tree().process_frame
	var z := await _put(_ground(at + Vector3(0, 0, -1.6)), "kitchen_knife", 3)
	_check("a knife sticks out of its chest", not z.stuck.is_empty())
	await _kill(z)
	var it: Dictionary = z.stuck.get("it", {})
	_check("it is among what it has", z.has.any(func(o): return is_same(o, it)) and Items.note(it).contains("stick"), Items.note(it))
	var model: Node3D = z.stuck.on
	var place := ItemPlace.inside(stash, pockets.container(z))
	var got := place.give(it)
	carry.list.append(got)
	carry.tell()
	await get_tree().process_frame
	await get_tree().process_frame
	_check("taken, it no longer sticks there", z.stuck.is_empty() and not is_instance_valid(model) and not got.has("stuck"), Items.note(got))
	_check("it opens cans", not Foods.opener([got]).is_empty())
	z.queue_free()
	await get_tree().process_frame


func _house() -> void:
	var entry := EntryTest.new()
	add_child(entry)
	entry.main = main
	entry.player = player
	entry.world = world
	entry.openings = world.openings
	entry.entry = main.entry
	var tried := false
	for e: Array in entry._around("house").slice(0, 12):
		if not await entry._visit(e[1], e[2]):
			continue
		var key := Openings.key_of(e[1], e[2])
		var d := world.door_of(e[1], e[2])
		var inward := Vector3(d.in.x, 0, d.in.y)
		var middle: Vector3 = main.entry._door_middle({"door": d, "k": world._interiors[key].k})
		var under: Dictionary = world.openings._ray(middle - inward * 1.2, middle - inward * 1.2 + Vector3.DOWN * 3.0, [player.get_rid()])
		if under.is_empty() or float(d.floor) - float(d.ground) > 0.5:
			continue
		tried = true
		var it := pockets._house_key(e[1], e[2], RandomNumberGenerator.new())
		var t := Time.get_ticks_msec()
		await _until(func(): return String(it.title).contains(":"), 5.0)
		_check("the key has its address", String(it.title).contains(":"), "%s after %d ms" % [it.title, Time.get_ticks_msec() - t])
		world.openings._door(key, 0).locked = true
		await entry._stand(under.position, middle)
		await _press(JOY_BUTTON_X)
		_check("without a key: %s" % [main.entry.choices], main.entry.choices == ["open_door"])
		await _press(JOY_BUTTON_B)
		await _wait(0.2)
		carry.list.append(it)
		carry.tell()
		_check("it says where it is from", pockets.says(it) != "", pockets.says(it))
		await _press(JOY_BUTTON_X)
		_check("with it: %s, %s" % [main.entry.choices, main.entry._note.text], main.entry.choices == ["open_door", "unlock"])
		await _press(JOY_BUTTON_B)
		await _wait(0.2)
		await entry._choose("open_door")
		await _wait(0.6)
		_check("the door opens: \"%s\"" % main.entry._message.text, d.open == 1.0 and not world.openings.is_locked(key, 0))
		await entry._choose("close_door")
		await _wait(0.6)
		await entry._choose("lock")
		await _wait(0.4)
		_check("and can be locked from outside", d.open == 0.0 and world.openings.is_locked(key, 0))
		carry.take_out(it)
		_check("not without the key", not carry.door_key(key))
		break
	_check("found a house", tried)
	# A resident of a house has its key now and then, always the same.
	var k := world.tile_of(world.to_world(player.global_position))
	var people: Dictionary = world._loaded[k].people
	var z := await _put(_ground(player.global_position + Vector3(0, 0, -1.6)))
	var right := 0
	var keys := 0
	var own := 0
	var n := 0
	var same := true
	for bi: int in people.get("in", {}):
		for id: int in people["in"][bi]:
			n += 1
			z.who = Vector3i(k.x, k.y, id)
			z.has = []
			var list := pockets._what(z)
			for it: Dictionary in list:
				if it.has("door"):
					keys += 1
					right += 1 if world.door_of(k, int(String(it.door).get_slice("_", 2))).get("kind", "") != "" else 0
					own += 1 if it.door == Openings.key_of(k, bi) else 0
				if it.has("car"):
					main.cars.on_bodies.erase(it.car)
			if n % 50 == 0:
				var again := pockets._what(z)
				same = same and again.map(func(o): return o.id) == list.map(func(o): return o.id)
				for it: Dictionary in again:
					if it.has("car"):
						main.cars.on_bodies.erase(it.car)
	_check("the people of this tile have keys to real doors", n == 0 or (keys > 0 and right == keys), "%d people, %d keys, %d to where they were" % [n, keys, own])
	_check("and the same things each time", same)
	z.queue_free()


func _car() -> void:
	var cars: Cars = main.cars
	var w := world.to_world(player.global_position)
	var z := await _put(_ground(player.global_position + Vector3(0, 0, -1.6)))
	var r: Dictionary = {}
	for o: Dictionary in cars.around(w, 150.0):
		var s := cars.state_of(o)
		if o.home != "" and s.key_at == "house" and not o.how in ["wreck", "new"] and not s.key_in and not s.wired:
			r = o
			break
	if r.is_empty():
		_check("found a car whose key is in the house", false)
		return
	var s := cars.state_of(r)
	_check("its key is in the house at first", cars.keys_in(r.home).any(func(i): return i.id == r.id))
	var it := {}
	for q in 400:
		var rng := RandomNumberGenerator.new()
		rng.seed = q
		var got := pockets._car(r.w, r.home, rng, 1.0, true)
		if not got.is_empty() and got.id == r.id:
			it = CarLoot.key(s)
			break
	_check("somebody from there has it", not it.is_empty())
	cars.on_bodies[r.id] = true
	_check("then it isn't in the house", not cars.keys_in(r.home).any(func(i): return i.id == r.id))
	_check("nobody else has it", pockets._car(r.w, r.home, RandomNumberGenerator.new(), 1.0, true).get("id", "") != r.id)
	z.has = [it]
	pockets.fallen.append(z)
	pockets._gone(z)
	_check("it is back in the house when the body is gone", cars.keys_in(r.home).any(func(i): return i.id == r.id))
	cars.on_bodies[r.id] = true
	var got := ItemPlace.inside(stash, pockets.container(z)).give(it)
	carry.list.append(got)
	carry.tell()
	_check("taken, it opens and starts the car", carry.key_for(r.id) and s.key_at == "found" and s.touched and not cars.on_bodies.has(r.id) and cars.keys_in(r.home).all(func(i): return i.id != r.id), "%s. %s" % [Items.title(got), pockets.says(got)])
	z.queue_free()


## A heap of them: the oldest go, but not from under the player's hands.
func _many() -> void:
	var at := player.global_position
	for z in pockets.fallen.duplicate():
		z.queue_free()
	await get_tree().process_frame
	var first: ZombieShow = null
	for k in Pockets.MOST + 6:
		var z := ZombieShow.new()
		main.add_child(z)
		z.setup(world, "zombie_man")
		z.stand(_ground(at + Vector3(1.0, 0, 0) if k == 0 else at + Vector3(8.0 + k * 0.2, 0, (k % 5) - 2.0)), 0.0)
		if k == 0:
			first = z
		z.injuries.sever("head")
		z.dead = true
		pockets.fell(z)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("at most %d bodies lie about, the near one stays" % Pockets.MOST, pockets.fallen.size() == Pockets.MOST and is_instance_valid(first), str(pockets.fallen.size()))
	var t := Time.get_ticks_usec()
	for _k in 100:
		pockets.meant(player.eyes(), Vector3(0.6, -0.6, 0).normalized(), Searcher.FAR)
	_check("looking for them costs little", Time.get_ticks_usec() - t < 100000, "%.2f ms a look" % ((Time.get_ticks_usec() - t) * 0.00001))


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(0.4).timeout
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	for _k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	path = path.replace(".png", "_%s.png" % name_)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false


func _bare() -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	main.prompt.modulate.a = 0.0
	for a: Array in player._arms():
		a[1].put(false)


func _sheet(path: String) -> void:
	RenderingServer.render_loop_enabled = false
	_bare()
	var lit := func(id: String, v: int) -> Dictionary: return Items.make(id, {"v": v, "shines": Foods.clock})
	var food := FoodTest.new()
	add_child(food)
	food.main = main
	food.player = player
	var cam := food._table([[Items.make("lighter", {"v": 0}), Items.make("lighter", {"v": 1}), Items.make("lighter", {"v": 2}), lit.call("lighter", 3), Items.make("zappo_lighter"), lit.call("zappo_lighter", 1), Items.make("zappo_lighter", {"v": 2}), Items.make("torch_lighter"), lit.call("torch_lighter", 1)],
		[Items.make("lighter_fluid"), Items.make("butane_can"), Items.make("matches"), Items.make("cigarettes"), Items.make("wallet"), Items.make("wallet", {"v": 3}), Items.make("house_key"), Items.make("house_key", {"v": 1})]])
	await _save(path, "lighters")
	cam.get_parent().queue_free()
	var cook := CookTest.new()
	add_child(cook)
	cook.player = player
	for k: String in KNIVES:
		cam = cook._bench((KNIVES[k] as Array).map(func(row): return row.map(func(id): return Items.make(id, {"v": row.find(id)}))), 0.05)
		cam.position = Vector3(0, 1.45, 0.38)
		cam.rotation = Vector3(-1.32, 0, 0)
		await _save(path, k)
		cam.get_parent().queue_free()
	cam = food._table([Pockets.BLADES.keys().map(func(id): return Items.make(id))])
	await _save(path, "blades")


func _views(path: String, only: String) -> void:
	RenderingServer.render_loop_enabled = false
	_bare()
	_stand_free()
	main.crowd.paths.space = player.get_world_3d().direct_space_state
	var at := _open_place()
	await _stand(at, at + Vector3(0, 1, -3))
	var side := Camera3D.new()
	side.fov = 45.0
	main.add_child(side)
	if only in ["", "stuck"]:
		player.global_position = at + Vector3(0, 0, 30)
		for back in [false, true]:
			var list := []
			for k in 5:
				# Half of them turned so that one sees the place.
				var where: int = [3, 4, 5, 6, 7][k] if not back else [0, 1, 2, 0, 1][k]
				list.append(await _put(_ground(at + Vector3((k - 2) * 0.9, 0, 0)), (["kitchen_knife", "steak_knife", "carving_knife", "tanto_knife", "hunting_knife"] if not back else ["hatchet", "boning_knife", "cleaver", "bushcraft_knife", "boot_knife"])[k], where, "zombie_man" if k % 2 == 0 else "zombie_woman", (0.0 if back else PI) + [0.0, 0.0, 0.0, 0.9, -0.9][k] * (0.0 if back else 1.0)))
			side.look_at_from_position(at + Vector3(0, 1.45, 4.2), at + Vector3(0, 1.05, 0))
			side.make_current()
			await _save(path, "stuck_back" if back else "stuck_front")
			side.look_at_from_position(at + Vector3(-0.9, 1.5, 1.7), at + Vector3(-1.1, 1.25, 0))
			await _save(path, "near_back" if back else "near_front")
			for z: ZombieShow in list:
				z.queue_free()
	if only in ["", "body"]:
		player.camera.make_current()
		await _stand(at, at + Vector3(0, 0.6, -2))
		var z := await _put(_ground(at + Vector3(0.1, 0, -1.9)), "kitchen_knife", 0, "zombie_man", PI)
		await _kill(z)
		z.has.resize(1)
		var w := world.to_world(player.global_position)
		var k := world.tile_of(w)
		var it := pockets._house_key(k, pockets._some_home(k, world._local(k, w), RandomNumberGenerator.new()), RandomNumberGenerator.new())
		await _until(func(): return String(it.title).contains(":"), 5.0)
		z.has.append_array([it, Items.make("wallet"), Items.make("cigarettes"), Items.make("lighter", {"flame": 0.6})])
		await _stand_at(z)
		main.prompt.modulate.a = 1.0
		main.hud.visible = true
		await _save(path, "body")
		main.searcher.open(main.searcher.target)
		main.searcher.lists.at[0] = 1
		main.searcher.lists.paint()
		await _save(path, "search")
		main.searcher.close()
