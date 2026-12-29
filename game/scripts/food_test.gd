class_name FoodTest
extends Node
## Automated checks of food, hunger and weight:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --food=rules     calories, days, hunger, weight, what they do
##   ... --food=1 [--in=house]         in the game: what is in kitchens, opening cans, eating from the lists, saving
##   ... --food=sheet --shot=out.png   pictures of all foods
##   ... --food=body --shot=out.png    pictures of thin and heavy people
##   ... --food=views --shot=out.png   pictures of a kitchen and the menus

var main: Node
var player: Player
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("FOOD %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	var path: String = args.get("path", "food.png")
	match args.food:
		"rules":
			_foods()
			_hunger()
			_weight()
		"sheet":
			await _sheet(path)
		"body":
			await _bodies(path)
		_:
			var items := ItemTest.new()
			add_child(items)
			items.main = main
			items.world = main.streamer
			items.player = player
			await items._until(func(): return main.streamer.pending_count() == 0, 30.0)
			var it: Dictionary = await items._go_in(args.get("in", "house"))
			if it.is_empty():
				_check("somewhere to go in", false)
			elif args.food == "views":
				await _views(items, it, path)
			else:
				_stocked(it)
				await _eating()
				await _living()
	print("FOOD %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ rules

func _foods() -> void:
	var cans := 0
	var fresh := 0
	var wrong := []
	for id: String in Foods.FOOD.keys() + Foods.MORE.keys():
		var f := Foods.of(id)
		var it := Items.make(id)
		cans += int(Foods.is_a(id, "c"))
		fresh += int(float(f[3]) > 0.0 and String(f[4]) == "")
		if Foods.pack(it):
			# A pack weighs at least what comes out of it.
			if f.size() != 5 or Foods.calories(it) < 1000.0 or Items.weight_of(Foods.parts(it)) > Items.weight(it) + 0.01:
				wrong.append("%s %d cal, %.2f lb in %.2f" % [id, Foods.calories(it), Items.weight_of(Foods.parts(it)), Items.weight(it)])
			continue
		if not Items.known(id) or f.size() != 5 or float(f[1]) < 5.0 or float(f[1]) > 905.0 or int(f[2]) < 1 or Foods.calories(it) < 1.0:
			wrong.append(id)
		# Nothing weighs less than what is in it.
		if not ItemKinds.VESSELS.has(id) and float(f[0]) / Foods.GRAMS > Items.weight(it) * 1.12 + 0.02:
			wrong.append("%s %.2f lb of food in %.2f lb" % [id, float(f[0]) / Foods.GRAMS, Items.weight(it)])
	_check("every food has calories, a weight and a model", wrong.is_empty(), "%d foods, %d in cans, %d fresh. %s" % [Foods.FOOD.size() + Foods.MORE.size(), cans, fresh, wrong])
	# What a kitchen scale and the labels say.
	var real := {"apple": [80, 115], "bananas": [80, 700], "canned_corn": [180, 330], "canned_tuna": [100, 200], "carrot": [20, 45], "tomato": [15, 35], "potato": [120, 280], "watermelon": [900, 2600], "cucumber": [30, 60]}
	var off := []
	for id: String in real:
		var c := Foods.calories(Items.make(id))
		if c < real[id][0] or c > real[id][1]:
			off.append("%s %d" % [id, c])
	_check("calories as in reality", off.is_empty(), "apple %d, can of corn %d, tuna %d. %s" % [Foods.calories(Items.make("apple")), Foods.calories(Items.make("canned_corn")), Foods.calories(Items.make("canned_tuna")), off])
	# Portion by portion a can gives what its label says, and gets lighter.
	var can := Items.make("canned_corn")
	can["open"] = 0.0
	var all := Foods.calories(can)
	var had := 0.0
	var lb := Items.weight(can)
	var gone := false
	var lighter := true
	while not gone:
		had += Foods.bite(can).kcal
		gone = Foods.take_bite(can)
		lighter = lighter and (gone or Items.weight(can) < lb)
		lb = Items.weight(can)
	_check("portions add up", absf(had - all) < 0.5 and lighter, "%d of %d" % [had, all])
	# Time.
	Foods.clock = 0.0
	var tomato := Items.make("tomato", {"born": 0.0})
	var corn := Items.make("canned_corn")
	var stages := []
	for days: float in [0.0, 1.1, 2.0]:
		Foods.clock = Foods.keeps(tomato) * days * Foods.DAY / Foods.PACE
		stages.append(Foods.stage(tomato))
	var shut_keeps := Foods.stage(corn) == 0
	corn["open"] = 0.0
	_check("fresh food spoils, a shut can does not", stages == [0, 1, 2] and shut_keeps and Foods.stage(corn) == 2 and Foods.bite(tomato).bad == 1.0, "a tomato lasts %s" % Foods._time(Foods.keeps(Items.make("tomato")) * Foods.ROTTEN_AT))
	Foods.clock = 0.0
	# Openers.
	var knife := Items.make("pocket_knife")
	var tool := Items.make("can_opener")
	_check("what opens a can", Foods.opener([]).is_empty() and Foods.opener([Items.make("hammer")]).is_empty() and Foods.opener([knife]).id == "pocket_knife" and Foods.opener([knife, tool]).id == "can_opener"
		and Foods.FOOD.keys().all(func(id): return not id.begins_with("canned_") or id == "canned_jar" or Foods.is_a(id, "c")) and Foods.MORE.keys().all(func(id): return not id.begins_with("can_") or Foods.is_a(id, "c")))
	# MREs: about 1,250 calories, and a case has each menu once.
	var mres := Foods.parts(Items.make("ration_carton"))
	var names := {}
	var kcal := []
	for m: Dictionary in mres:
		names[Items.title(m)] = true
		kcal.append(Foods.calories(m))
		if Items.weight_of(Foods.parts(m)) > Items.weight(m) + 0.01 or Foods.parts(m).any(func(p): return not Items.known(p.id) or Foods.why_not(p) != ""):
			_check("menu " + Items.title(m), false)
	_check("a case of MREs", mres.size() == 12 and names.size() == 12 and kcal.min() > 800.0 and kcal.max() < 1450.0 and Foods.verb(mres[0]) == "Open" and Foods.why_not(Items.make("rice")) != "" and Foods.why_not(Items.make("ramen")) == "",
		"%d to %d calories: %s" % [kcal.min(), kcal.max(), Foods.about(mres[1])])
	var lines := ItemKinds.COOKWARE.keys().map(func(id): return ItemKinds.about_pot(id))
	_check("pots and pans", ItemKinds.COOKWARE.size() >= 12 and ItemKinds.COOKWARE.keys().all(func(id): return Items.known(id) and (ItemLooks.of(Items.make(id)).box as AABB).size.length() > 0.12), "%d kinds. %s" % [lines.size(), " / ".join(lines)])
	# (All cans, also those that were there before.)
	for id: String in ["canned_soup", "canned_beans", "canned_corn", "canned_tuna", "canned_peaches"]:
		if Items.known(id) and not Foods.shut(Items.make(id)):
			_check("a can that is not shut: " + id, false)


## Lets time pass in steps of a minute.
static func _pass(n: Nourishment, hours: float, how: float, until := Callable()) -> float:
	for m in int(hours * 60.0):
		if until.is_valid() and until.call():
			return m / 60.0
		n.pass_time(60.0, how)
	return hours


func _hunger() -> void:
	var n := Nourishment.new()
	var day := Nourishment.new()
	_pass(day, 8.0, Nourishment.SLEEP)
	_pass(day, 13.0, Nourishment.STAND)
	_pass(day, 3.0, Nourishment.WALK)
	_check("a day costs what it costs", day.used_today() > 2000.0 and day.used_today() < 3400.0, "%d calories" % day.used_today())
	var times := []
	for s in [1, 2, 3, 4]:
		times.append(_pass(n, 200.0, Nourishment.STAND, func(): return n.step() >= s) + (times[-1] if s > 1 else 0.0))
	_check("hunger comes in steps", n.step() == 4 and times[0] > 2.0 and times[0] < 8.0 and times[2] < 16.0, "peckish after %.1f h, hungry %.1f, very hungry %.1f, starving %.1f, of standing" % times)
	var weak := [n.strong(), n.breath(), n.heals()]
	n.eat(900.0, 1.5)
	n.eat(900.0, 1.0)
	_check("a big meal ends it", n.step() < 2 and weak[0] < 0.85 and weak[2] < 0.5 and n.strong() > weak[0] and n.takes() == 0.0, "starving: strength x%.2f, breath x%.2f, healing x%.2f" % weak)
	n.begin()
	var bites := 0
	while n.room_for(0.5) and bites < 100:
		n.eat(100.0, 0.5)
		bites += 1
	var full := n.stomach
	_pass(n, 3.0, Nourishment.STAND)
	_check("nobody eats without end", bites >= 5 and bites <= 8 and n.room_for(0.5), "%.1f lb" % full)
	n.endless = true
	var fuel := n.fuel
	n.pass_time(36000.0, Nourishment.CLIMB)
	_check("other tests are never hungry", n.fuel == fuel and n.step() == 0)


func _weight() -> void:
	# A day at rest with 1,200 more than needed, one with 1,200 less.
	var res := []
	for extra: float in [1200.0, -1200.0, 0.0]:
		var n := Nourishment.new()
		n.fuel = 800.0
		var from := n.pounds()
		for d in 3:
			for h in 24:
				n.eat(n.kilos() * Nourishment.STAND + extra / 24.0, 0.1)
				_pass(n, 1.0, Nourishment.STAND)
		res.append((n.pounds() - from) / 3.0)
	_check("eating more or less than one uses", res[0] > 2.0 and res[0] < 5.0 and res[1] < -2.0 and res[1] > -5.0 and absf(res[2]) < 0.2, "%+.1f, %+.1f and %+.2f lb a day" % res)
	var n := Nourishment.new()
	var days := _pass(n, 24.0 * 60.0, 1.6, func(): return n.starved()) / 24.0
	_check("who never eats dies", n.starved() and days > 5.0 and days < 25.0 and n.takes() >= 60.0, "after %.1f days of play" % days)
	var out := []
	for b: float in [14.0, 17.5, 24.0, 34.0, 45.0]:
		n.begin()
		n.bmi = b
		out.append("%d lb %s: strength %.2f, speed %.2f, breath %.2f" % [n.pounds(), n.say_weight(), n.strong(), n.fast(), n.puffs()])
	n.bmi = 34.0
	var fat := [n.fast(), n.puffs()]
	n.bmi = 14.0
	_check("thin people are weak, heavy ones slow", fat[0] < 0.95 and fat[1] > 1.1 and n.strong() < 0.7 and n.fast() < 0.85, "; ".join(out))
	n.eat(300.0, 0.3)
	var again := Nourishment.new()
	again.restore(JSON.parse_string(JSON.stringify(n.save())))
	_check("kept", absf(again.bmi - n.bmi) < 0.001 and absf(again.fuel - n.fuel) < 0.1 and again.ate_today() == n.ate_today())
	# Starving goes to the health and kills.
	var b := BodyHealth.new()
	b.starving = 60.0
	var low := b.health()
	b.starve()
	_check("hunger is in the health", low < 45.0 and b.dead and b.cause.contains("hunger"), "%d, %s" % [low, b.cause])


# ------------------------------------------------------------------ in the game

## What there is in the kitchen, and what the whole house could feed.
func _stocked(it: Dictionary) -> void:
	var stash: Stash = main.searcher.stash
	var count := {}
	var kcal := 0.0
	var where := []
	for c: Dictionary in it.containers:
		var own := 0.0
		for thing: Dictionary in stash.of(c):
			if Foods.edible(thing):
				own += Foods.calories(thing)
				count[thing.id] = int(count.get(thing.id, 0)) + int(thing.get("n", 1))
			elif thing.id == "can_opener" or thing.id in Foods.KNIVES:
				count[thing.id] = int(count.get(thing.id, 0)) + 1
		kcal += own
		if own > 0.0:
			where.append("%s %d" % [c.name, own])
	print("FOOD in the kitchen: ", count)
	_check("food behind the doors", kcal > 500.0, "%d calories: %s" % [kcal, ", ".join(where)])


func _pick(lists: LootLists, it: Dictionary) -> bool:
	for k in 2:
		for s in lists.spots[k].size():
			lists.on[k] = s
			lists.side = k
			lists.paint()
			for q in lists._groups[k].size():
				if (lists._groups[k][q].all as Array).any(func(o): return is_same(o, it)):
					lists.at[k] = q
					lists.paint()
					return true
	return false


func _until_done(seconds := 20.0) -> void:
	var eater: Eater = main.survivor.eater
	var t := 0.0
	while not eater.doing.is_empty() and t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout


func _eating() -> void:
	var carry: Carry = main.carry
	var eater: Eater = main.survivor.eater
	var food := player.food
	player.velocity = Vector3.ZERO
	var corn := Items.make("canned_corn")
	var peas := Items.make("can_peas")
	var hammer := Items.make("hammer")
	carry.list.append_array([corn, hammer])
	carry.tell()
	food.begin()
	food.fuel = 500.0
	main.survivor.screen.open(CharacterScreen.THINGS)
	await get_tree().process_frame
	var lists: LootLists = main.survivor.screen.things_page.lists
	var refused := []
	lists.refused.connect(func(why: String): refused.append(why))
	var page: ThingsPage = main.survivor.screen.things_page
	_check("the can is in the list", _pick(lists, corn) and page._why.text.contains("need a can opener") and page._hint.text.contains("R3   Open") or page._hint.text.contains("F   Open"), page._why.text)
	lists.wear()
	_check("no opener, no knife: it stays shut", refused.size() == 1 and eater.doing.is_empty() and Foods.shut(corn), str(refused))
	# With the opener, by the button.
	var tool := Items.make("can_opener")
	carry.list.append(tool)
	carry.tell()
	_pick(lists, corn)
	await _press(JOY_BUTTON_RIGHT_STICK)
	var busy: bool = eater.doing.get("what", "") == "open" and eater._box.visible
	await _until_done()
	_check("opened with the can opener", busy and not Foods.shut(corn) and player.health.parts.hand_l.wounds.is_empty())
	var before := food.fuel
	var lb := carry.weight()
	_pick(lists, corn)
	await _press(JOY_BUTTON_RIGHT_STICK)
	await _until_done()
	_check("a portion of corn", food.fuel > before + 60.0 and carry.weight() < lb and Foods.portions(corn) == int(Foods.of("canned_corn")[2]) - 1, "%+d calories: %s" % [food.fuel - before, Items.note(corn)])
	var n := 0
	while carry.list.any(func(o): return is_same(o, corn)) and n < 6:
		_pick(lists, corn)
		lists.wear()
		await _until_done()
		n += 1
	_check("eaten up", not carry.list.any(func(o): return is_same(o, corn)) and food.ate_today() > Foods.calories(Items.make("canned_corn")) - 1.0, "%d calories" % food.ate_today())
	# The knife: 0.15 of the cans cost a cut hand.
	carry._out_of(carry.list, tool)
	var knife := Items.make("kitchen_knife")
	carry.list.append_array([knife, peas])
	carry.tell()
	_pick(lists, peas)
	var says := page._why.text
	lists.wear()
	var with: String = eater.doing.get("tool", "")
	eater._rng.seed = 5
	eater.doing.left = 0.01
	await _until_done()
	_check("opened with a knife", with == "kitchen_knife" and not Foods.shut(peas) and says.contains("slip"), says)
	player.health.begin()
	var cuts := 0
	var tries := 1000
	for k in tries:
		var again := Items.make("can_peas")
		eater.doing = {"it": again, "place": lists.spots[1][0], "lists": lists, "what": "open", "tool": "kitchen_knife", "left": 0.0, "whole": 1.0}
		eater._finish()
		if not player.health.parts.hand_l.wounds.is_empty():
			cuts += 1
			player.health.begin()
	_check("the knife slips now and then", cuts > tries * 0.10 and cuts < tries * 0.20, "%d of %d" % [cuts, tries])
	eater.slip("kitchen_knife")
	_check("and cuts the hand", player.health.parts.hand_l.wound("cut") != null, "health %d" % player.health.health())
	player.health.begin()
	# From the floor into the hands, rotten only on the second press, too full.
	var old := Items.make("tomato", {"born": -100.0 * Foods.DAY})
	carry.list.append(old)
	carry.tell()
	refused.clear()
	_pick(lists, old)
	lists.wear()
	var warned: bool = refused.size() == 1 and eater.doing.is_empty()
	lists.wear()
	await _until_done()
	_check("rotten food warns, then makes sick", warned and not carry.list.any(func(o): return is_same(o, old)) and player.health.eaten > 0.0, str(refused))
	player.health.begin()
	food.stomach = Nourishment.FULL
	var melon := Items.make("apple")
	carry.list.append(melon)
	carry.tell()
	_pick(lists, melon)
	refused.clear()
	lists.wear()
	_check("too full", refused == ["You are too full."], str(refused))
	food.stomach = 0.0
	_pick(lists, melon)
	lists.on[0] = 0                      # what lies around
	lists.paint()
	lists.move()
	await get_tree().create_timer(0.5).timeout
	await get_tree().physics_frame
	lists.show_around(main.searcher.stash, {})
	var lying := not carry.list.any(func(o): return is_same(o, melon))
	var ate := food.ate_today()
	lists.on = [0, 0]
	lists.side = 0
	lists.paint()
	lists.at[0] = maxi(lists._groups[0].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == "apple"), 0)
	lists.paint()
	lists.wear()
	await _until_done()
	_check("an apple from the floor", lying and absf(food.ate_today() - ate - Foods.calories(Items.make("apple"))) < 1.0, "%d calories; %s" % [food.ate_today() - ate, refused])
	# An MRE is opened, and its parts are there instead.
	var mre := Items.make("mre", {"v": 2})
	carry.list.append(mre)
	carry.tell()
	var weighs := carry.weight()
	_pick(lists, mre)
	var line := page._why.text
	lists.wear()
	await _until_done()
	_check("an MRE is opened", not carry.has("mre") and carry.has("mre_ravioli") and carry.has("mre_crackers") and carry.weight() <= weighs + 0.01, line)
	ate = food.ate_today()
	_pick(lists, carry.list.filter(func(o): return o.id == "mre_ravioli")[0])
	lists.wear()
	await _until_done()
	_check("and eaten", not carry.has("mre_ravioli") and food.ate_today() > ate + 200.0)
	# Milk is a drink with calories, water has none.
	var milk := Items.make("milk_jug", {"born": Foods.clock})
	carry.list.append(milk)
	carry.tell()
	ate = food.ate_today()
	_pick(lists, milk)
	lists.wear()
	await _until_done()
	_check("milk", food.ate_today() - ate > 150.0 and food.ate_today() - ate < 260.0 and not Foods.edible(Items.make("water_small")), "%d calories, %s" % [food.ate_today() - ate, Items.note(milk)])
	main.survivor.screen.close()


func _living() -> void:
	var s: Survivor = main.survivor
	var food := player.food
	food.begin()
	s._weighed = ""
	var clock := Foods.clock
	await get_tree().create_timer(5.0).timeout
	var used := food.used_today()
	_check("time uses calories", used > 0.03 and used < 1.5 and Foods.clock > clock + 4.0, "%.2f in 5 s, which is %d a day" % [used, used * 17280.0])
	food.fuel = 100.0
	await get_tree().create_timer(1.0).timeout
	_check("hunger in the corner", s.hud._signs.hunger.level == 2 and s.hud._signs.hunger.line.visible)
	# Weight on the body and the arms.
	var wide := {}
	for b: float in [15.0, 24.0, 40.0]:
		food.bmi = b
		s.feed(1.0, Nourishment.STAND)
		wide[b] = _girth(player.body)
	_check("to be seen on the body", wide[15.0] < wide[24.0] * 0.97 and wide[40.0] > wide[24.0] * 1.2, "belly %.2f, %.2f, %.2f m" % [wide[15.0], wide[24.0], wide[40.0]])
	_check("and on the arms", player.gun.arms.bulk == player.body.bulk or player.gun.arms.look == player.body.look, "%s" % player.gun.arms.look.right(20))
	food.bmi = 22.0
	food.fuel = 321.0
	var was: Dictionary = JSON.parse_string(JSON.stringify(food.save()))
	food.begin()
	food.restore(was)
	_check("saved", absf(food.fuel - 321.0) < 0.1 and absf(food.bmi - 22.0) < 0.01)
	food.bmi = Nourishment.THIN_END - 0.05
	s.feed(5.0, Nourishment.STAND)
	_check("starved to death", player.health.dead and player.health.cause.contains("hunger"), player.health.cause)


## How wide the belly is, over the clothes.
static func _girth(c: Character) -> float:
	var v: PackedVector3Array = c.body_mesh().mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := c.skeleton.get_bone_global_rest(c.skeleton.find_bone("spine_01")).origin.y
	var box := AABB(Vector3(0, top, 0), Vector3.ZERO)
	for p in v:
		if absf(p.y - top) < 0.08 and absf(p.x) < 0.35:
			box = box.expand(p)
	return box.size.z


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


## A bench in the air with things on it, and a camera before it.
func _table(rows: Array, gap := 0.05) -> Camera3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var wide := 0.0
	var made := []
	for row: Array in rows:
		var x := 0.0
		var list := []
		for it: Dictionary in row:
			var look := ItemLooks.of(it)
			var box: AABB = look.box
			list.append([look, x - box.position.x, box])
			x += box.size.x + gap
		made.append([list, x - gap])
		wide = maxf(wide, x - gap)
	var z := 0.0
	var y := 0.0
	var top := 0.0
	for r: Array in made:
		var deep := 0.0
		var high := 0.0
		for e: Array in r[0]:
			deep = maxf(deep, e[2].size.z)
			high = maxf(high, e[2].size.y)
		top = maxf(top, high) if y == 0.0 else top
		if r != made[0]:
			y -= high + 0.05
		var shelf := MeshInstance3D.new()
		var plank := BoxMesh.new()
		plank.size = Vector3(wide + 0.2, 0.02, deep + 0.08)
		shelf.mesh = plank
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.50, 0.36)
		shelf.material_override = m
		root.add_child(shelf)
		shelf.position = Vector3(0, y - 0.01, z)
		for e: Array in r[0]:
			var g := MeshInstance3D.new()
			g.mesh = e[0].mesh
			g.material_override = Laid.material(e[0], "out")
			root.add_child(g)
			g.position = Vector3(e[1] - r[1] * 0.5, y, z - e[2].get_center().z)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 30.0
	var mid := (y + top) * 0.5
	var need := maxf((wide + 0.15) / 1.7, top - y + 0.06)
	cam.position = Vector3(0, mid + need * 0.45, need * 1.95)
	cam.look_at(root.global_position + Vector3(0, mid, 0))
	cam.make_current()
	return cam


func _large(id: String) -> float:
	return (ItemLooks.of(Items.make(id, {"v": 1})).box as AABB).size.length()


func _sheet(path: String) -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	var cans := Foods.MORE.keys().filter(func(id): return id.begins_with("can_"))
	var fresh := Foods.MORE.keys().filter(func(id): return Foods.MORE[id][3][0] == "veg" or Foods.MORE[id][3][0] == "veg_box")
	fresh.append_array(Foods.FOOD.keys().filter(func(id): return ItemKinds.ALL.get(id, {}).get("look", [""])[0] == "veg"))
	fresh.sort_custom(func(a, b): return _large(a) < _large(b))
	var only: PackedStringArray = str(main._shot.get("only", "")).split(",", false)
	var jars := Foods.MORE.keys().filter(func(id): return id.begins_with("jar_"))
	for e: Array in [["cans", cans + jars, 13], ["fresh1", fresh.slice(0, fresh.size() / 2), 8], ["fresh2", fresh.slice(fresh.size() / 2), 8],
			["mre", ["mre"] + Foods.MORE.keys().filter(func(id): return id.begins_with("mre_")), 11], ["preps", Foods.MORE.keys().filter(func(id): return Foods.MORE[id][2] == "preps" and not id.begins_with("mre")), 12],
			["pasta", ItemKinds.GOODS.g_pasta.slice(1).map(func(e): return e[0]).filter(func(id): return id != "rice_sack"), 10], ["pots", ItemKinds.COOKWARE.keys(), 6]]:
		if not only.is_empty() and not e[0] in only:
			continue
		var rows := []
		for k in range(0, e[1].size(), e[2]):
			rows.append(e[1].slice(k, k + e[2]).map(func(id): return Items.make(id, {"v": 1, "born": Foods.clock})))
		var cam := _table(rows)
		await _save(path, e[0])
		cam.get_parent().queue_free()
	# Shut, open, half eaten; fresh and rotten.
	var row := []
	for id: String in ["canned_fruit", "can_chili", "canned_corn"]:
		row.append(Items.make(id))
		row.append(Items.make(id, {"open": 0.0}))
	var old := []
	for id: String in ["tomato", "apple", "bell_pepper", "bananas", "corn_cob"]:
		old.append(Items.make(id, {"born": Foods.clock}))
		old.append(Items.make(id, {"born": -1000.0 * Foods.DAY}))
	_table([row, old])
	await _save(path, "states")


func _bodies(path: String) -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	var root := Node3D.new()
	add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var x := -2.45
	for kind: String in ["man", "woman"]:
		for b: float in [14.0, 24.0, 33.0, 45.0]:
			var c := Character.create(kind)
			root.add_child(c)
			c.position.x = x
			c.show_weight(b)
			x += 0.7
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40.0
	for v: Array in [["back", 4.6], ["front", -4.6]]:
		cam.position = Vector3(0.0, 1.3, v[1])
		cam.look_at(root.global_position + Vector3(0, 0.9, 0))
		cam.make_current()
		await _save(path, v[0])


func _views(items: ItemTest, it: Dictionary, path: String) -> void:
	main.hud.visible = false
	player.food.begin()
	var stash: Stash = main.searcher.stash
	var fridge := {}
	for c: Dictionary in it.containers:
		if String(c.name).to_lower().contains("refrigerator") and (fridge.is_empty() or stash.of(c).size() > stash.of(fridge).size()):
			fridge = c
	var carry: Carry = main.carry
	for id: String in ["can_opener", "canned_corn", "canned_fruit", "canned_beans", "tomato", "apple", "carrot"]:
		carry.list.append(Items.make(id, {"born": Foods.clock} if not id.begins_with("can") else {}))
	carry.tell()
	main.hud.visible = true
	main.survivor.screen.open(CharacterScreen.THINGS)
	var lists: LootLists = main.survivor.screen.things_page.lists
	_pick(lists, carry.list[-6])
	await _save(path, "list")
	lists.wear()
	var eater: Eater = main.survivor.eater
	eater.doing.left *= 0.45
	eater._process(0.0)
	eater.set_process(false)
	await _save(path, "opening")
	eater.set_process(true)
	eater.stop()
	main.survivor.screen.close()
	player.food.fuel = 200.0
	player.food.bmi = 21.0
	main.survivor.screen.open(CharacterScreen.HEALTH)
	await _save(path, "health")
	main.survivor.screen.close()
	# The refrigerator, opened.
	if not fridge.is_empty():
		main.searcher.open(fridge)
		await _save(path, "fridge")
		main.searcher.close()
	await _save(path, "hud")
