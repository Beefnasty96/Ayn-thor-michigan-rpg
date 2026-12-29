class_name ItemTest
extends Node
## Automated checks of picking things up, putting them down and keeping them:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --items=1 [--in=house] [--at=LON,LAT]     takes everything in a building,
##       puts things on the floor, tables and walls, into cupboards, goes away and comes back, closes the game and starts again
##   ... --items=reach --in=office       how many of the small things in a building somebody can get at
##   ... --items=list                    every kind of thing there is, and whether its model can be made
##   ... --items=views --in=house --shot=out.png      pictures: before and after taking, placing, menus
##   ... --items=worn --shot=out.png                  pictures of what is worn on the back and the belt

var main: Node
var world: WorldStreamer
var player: Player
var carry: Carry
var stash: Stash
var searcher: Searcher
var placer: Placer
var good := 0
var bad := 0
var asked := {}


func _check(what: String, ok: bool, more := "") -> void:
	print("ITEMS %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	asked = args
	world = main.streamer
	player = main.player
	carry = main.carry
	stash = main.searcher.stash
	searcher = main.searcher
	placer = main.placer
	var what: String = args.items
	if what == "list":
		_all_looks()
	elif what == "worn":
		await _until(func(): return world.pending_count() == 0, 30.0)
		await _worn_views(args.get("path", "items.png"))
	else:
		await _until(func(): return world.pending_count() == 0, 30.0)
		await get_tree().create_timer(1.0).timeout
		var it := await _go_in(args.get("in", "house"))
		if it.is_empty():
			_check("somewhere to go in", false)
		elif what == "reach":
			await _reach(it)
		elif what == "views":
			await _views(it, args.get("path", "items.png"))
		else:
			await _all(it)
	print("ITEMS %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


## Waits until something is so, in real time: what worker threads do takes as long as it takes.
func _until(so: Callable, seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false          # nobody sees these frames, and drawing them without a graphics card takes long
	while not so.call() and Time.get_ticks_msec() - t0 < seconds * 4000.0:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


# ------------------------------------------------------------------ what there is

func _all_looks() -> void:
	var ids := Items.ALL.keys() + ItemKinds.ALL.keys() + CarTools.ALL.keys()
	var t0 := Time.get_ticks_msec()
	for id: String in ids:
		var look := ItemLooks.of(Items.make(id, {"v": 1}))
		var box: AABB = look.box
		if look.mesh == null or box.size.length() < 0.01 or box.size.length() > 4.0 or absf(box.position.y) > 0.002:
			_check(id, false, str(box))
	var pieces := 0
	for d: Dictionary in FurnitureCatalog.all():
		var id: String = d.id
		if not d.has("item"):
			continue
		pieces += 1
		var it := Items.make(id, {"of": {"d": id, "s": FurnitureCatalog.size(RandomNumberGenerator.new(), d), "l": FurnitureTest._look(RandomNumberGenerator.new(), d, FurnitureCatalog.styles(d)[0]), "r": 5, "n": -1}})
		var look := ItemLooks.of(it)
		if look.mesh == null or (look.box as AABB).size.length() < 0.03 or absf((look.box as AABB).position.y) > 0.01:
			_check("%s, %s" % [id, d.get("name", "")], false, str(look.box))
	_check("looks", bad == 0, "%d kinds of things, %d pieces of furniture, %d ms" % [ids.size(), pieces, Time.get_ticks_msec() - t0])
	for kind: String in ItemKinds.GOODS:
		for e: Array in ItemKinds.GOODS[kind].slice(1):
			if not Items.known(e[0]):
				_check("goods " + kind, false, e[0])
	# Every piece of furniture there is, three of each: what lies on it and in it must be things the game knows.
	var met := {}
	var rows := {}
	var rng := RandomNumberGenerator.new()
	for d: Dictionary in FurnitureCatalog.all():
		for k in 3:
			rng.seed = 77 + k
			var m := StorageMaker.new()
			m.make(d, FurnitureCatalog.size(rng, d), FurnitureTest._look(rng, d, FurnitureCatalog.styles(d)[k % FurnitureCatalog.styles(d).size()]), Transform3D.IDENTITY, rng.randi())
			for t: Dictionary in m.things:
				met[t.id] = int(met.get(t.id, 0)) + 1
				if not Items.known(t.id):
					_check("a thing nobody knows: %s on %s" % [t.id, d.id], false)
			for c: Dictionary in m.containers:
				for g: Dictionary in c.get("goods", []):
					rows[g.k] = int(rows.get(g.k, 0)) + 1
					if not ItemKinds.GOODS.has(g.k):
						_check("goods nobody knows: %s in %s" % [g.k, d.id], false)
	_check("every piece of furniture", bad == 0, "%d kinds of loose things on them, %d kinds of goods" % [met.size(), rows.size()])
	if asked.has("which"):
		var names := met.keys()
		names.sort()
		print("THINGS ", names)
		print("NEVER ", ItemKinds.ALL.keys().filter(func(id): return not met.has(id) and not ItemKinds.ALL[id].has("shelf")))


# ------------------------------------------------------------------ getting there

## Goes to the nearest building of a kind and waits until it is furnished.
func _go_in(kind: String) -> Dictionary:
	var f := world.find_kind(world.to_world(player.global_position), kind)
	if f.is_empty():
		print("no %s here" % kind)
		return {}
	var d := world.door_of(f.k, f.bi)
	var w := Vector2(f.k.x * WorldStreamer.TILE + d.c.x, (f.k.y + 1) * WorldStreamer.TILE - d.c.y)
	player.set_flying(true)
	player.global_position = world.to_scene(w, float(d.floor) + 1.2)
	player.velocity = Vector3.ZERO
	var key := "%d_%d_%d" % [f.k.x, f.k.y, f.bi]
	await _until(func(): return world._interiors.get(key, {}).has("props") and world.interiors_pending() == 0, 60.0)
	var it: Dictionary = world._interiors.get(key, {})
	if not it.has("props"):
		print("nothing to take in %s: %s" % [key, it.keys()])
		return {}
	it["key"] = key
	await get_tree().physics_frame
	await get_tree().physics_frame
	return it


func _things(it: Dictionary) -> Array:
	var out := []
	for p: Props in it.props:
		out.append_array(p.things)
	return out


## How many things lie in each part of a building. (Big shops are built in parts, only those near the player.)
func _counts(it: Dictionary) -> Dictionary:
	var out := {}
	if it.has("mart"):
		for n: int in it.mart:
			if it.mart[n] is Dictionary and it.mart[n].props != null:
				out[n] = (it.mart[n].props as Props).things.size()
	else:
		out[-1] = _things(it).size()
	return out


func _census(it: Dictionary) -> String:
	var n := {}
	for t: Dictionary in _things(it):
		n[t.id] = int(n.get(t.id, 0)) + 1
	var ids := n.keys()
	ids.sort_custom(func(a, b): return n[a] > n[b])
	return ", ".join(ids.map(func(id): return "%d %s" % [n[id], id]))


## Stands somebody where they see a thing: [place of the feet, direction] or [].
func _place_for(it: Dictionary, at: Transform3D, box: AABB, spots: Array, fits: Callable) -> Array:
	var mid := at * box.get_center()
	var near := spots.filter(func(s): return (s + Player.EYE).distance_to(mid) < Searcher.FAR + box.size.length() * 0.5)
	near.sort_custom(func(a, b): return absf(a.distance_to(mid) - 1.3) < absf(b.distance_to(mid) - 1.3))
	for s: Vector3 in near.slice(0, 60):
		for lean: float in [0.0, 0.7]:          # squatting down shows what is low
			var eye := s + Player.EYE - Vector3.UP * lean
			for o: Vector3 in [Vector3(0.5, 0.5, 0.5), Vector3(0.5, 0.95, 0.5), Vector3(0.1, 0.5, 0.9), Vector3(0.9, 0.5, 0.9)]:
				var to := at * (box.position + box.size * o)
				if fits.call(searcher.find(eye, (to - eye).normalized())):
					return [s, to, lean]
	return []


func _reach(it: Dictionary) -> void:
	print(_census(it))
	var spots := HomeTest._walk(it, player, 0.25, world.door_of(it.k, it.bi), InteriorBuilder._ring(world._loaded[it.k].data.vec.buildings[it.bi]))
	var cells := HomeTest._by_place(spots)
	var no := {}
	var n := 0
	var all := _things(it)
	for t: Dictionary in all:
		var at: Transform3D = it.node.global_transform * t.at
		var m := at * (t.box as AABB).get_center()
		var near := []
		for y in range(-1, 2):
			for x in range(-1, 2):
				near.append_array(cells.get(Vector2i(floori(m.x / 4.0) + x, floori(m.z / 4.0) + y), []))
		if _place_for(it, at, t.box, near, func(r): return r.has("thing") and is_same(r.thing, t)).is_empty():
			var name_ := "%s on %s" % [t.id, it.props.filter(func(p): return p.things.has(t))[0].made[t.of].d if t.has("of") else "?"]
			no[name_] = int(no.get(name_, 0)) + 1
		else:
			n += 1
	_check("reach", n > all.size() * 0.9, "%d of %d things, from %d places; not: %s" % [n, all.size(), spots.size(), no])
	var t0 := Time.get_ticks_usec()
	for q in 50:
		searcher.find(player.eyes(), Vector3(sin(q * 0.4), -0.4, cos(q * 0.4)).normalized())
	print("ITEMS looking takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))


# ------------------------------------------------------------------ all of it

func _stand(at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = at + Vector3.UP * 0.02
	player.velocity = Vector3.ZERO
	for _k in 3:
		await get_tree().physics_frame


func _look(at: Vector3) -> void:
	var d := at - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await get_tree().physics_frame


func _all(it: Dictionary) -> void:
	print(_census(it))
	player.set_flying(false)
	# The axe on the back and the pistol on the belt weigh three tenths; shovel, pry bar, pickaxe and flashlight are in the hands, pole and tackle in the pockets.
	_check("starts with", carry.list.size() == Carry.TOOLS.size() + 5 and absf(carry.weight() - (4.4 + 4.1 + 7.5 + 0.8 + 0.3 * (Guns.weight(player.gun.item) + 5.9) + Items.weight_of(carry.list.slice(Carry.TOOLS.size())))) < 0.01
		and carry.worn("back").get("id", "") == "fire_axe" and carry.worn("belt1").get("id", "") == "pistol", "%.1f lb; free: %s" % [carry.weight(), carry.free_places()])
	var spots := HomeTest._walk(it, player, 0.25, world.door_of(it.k, it.bi), InteriorBuilder._ring(world._loaded[it.k].data.vec.buildings[it.bi]))
	# Pick up a few of everything.
	var had := {}
	var took := []
	var refused := []
	var slowest := 0
	for t: Dictionary in _things(it).duplicate():
		if had.has(t.id):
			continue
		var at: Transform3D = it.node.global_transform * t.at
		var e := _place_for(it, at, t.box, spots, func(r): return r.has("thing") and is_same(r.thing, t))
		if e.is_empty():
			continue
		had[t.id] = true
		searcher.target = searcher.find(e[0] + Player.EYE - Vector3.UP * float(e[2]), (e[1] - e[0] - Player.EYE + Vector3.UP * float(e[2])).normalized())
		if not searcher.target.has("it"):
			continue
		var before := carry.list.size()
		var could := carry.room_for(searcher.target.it)
		var t0 := Time.get_ticks_usec()
		searcher.pick_up()
		slowest = maxi(slowest, Time.get_ticks_usec() - t0)
		if carry.list.size() > before:
			took.append(t)
		elif could:
			refused.append(t.id)
		if carry.weight() > carry.limit() * 0.6:
			# Too much to carry them all: these go on the floor at once.
			await _stand(e[0])
			for item: Dictionary in carry.list.slice(Carry.TOOLS.size() + 6):
				carry.drop(item)
				stash.put_down(item, player.global_position)
	var things := carry.list.size() - Carry.TOOLS.size()
	_check("picks up", things > 0 and refused.is_empty() and not _things(it).any(func(t): return took.any(func(o): return is_same(o, t))), "%d of %d kinds, %.1f lb, slowest %.1f ms; not: %s" % [took.size(), had.size(), carry.weight(), slowest / 1000.0, refused])
	_check("remembered", (stash.gone.get(it.key, {}) as Dictionary).size() == took.size())
	# Put them down again: on the floor, and on what stands there.
	var mids := spots.filter(func(s): return absf(s.y - spots[0].y) < 0.2)
	var put := 0
	var on := {"floor": 0, "above": 0, "wall": 0}
	var off := []
	var miss := []
	for k in range(carry.list.size() - 1, Carry.TOOLS.size() - 1, -1):
		var item: Dictionary = carry.list[k]
		var s: Vector3 = mids[(k * 37) % mids.size()]
		await _stand(s)
		placer.begin(item)
		var there := {}
		var good := 0
		for q in 24:
			player.set_look(q * TAU / 12.0, -0.45 - 0.35 * (q / 12))
			placer._aim()
			if not placer.where.is_empty():
				there = placer.where
				good = q
				if (there.at as Transform3D).origin.y > s.y + 0.1:
					break
		if there.is_empty():
			miss.append("%s: %s" % [item.id, placer.why])
			placer.stop()
			continue
		player.set_look(good * TAU / 12.0, -0.45 - 0.35 * (good / 12))
		placer._aim()
		if placer.where.is_empty():
			miss.append("%s: %s" % [item.id, placer.why])
			placer.stop()
			continue
		there = placer.where
		var from := stash.laid.count()
		if placer.put() and stash.laid.count() == from + 1:
			put += 1
			var o: Vector3 = (there.at as Transform3D).origin
			on["wall" if absf(player.eyes().y - o.y) < 0.4 and Items.info(item.id).get("wall", false) else "floor" if absf(o.y - s.y) < 0.03 else "above"] += 1
			# It stands on something: right under it is a floor or a board.
			if not Items.info(item.id).get("wall", false) and not stash.laid.list.values()[-1][-1].node == null:
				var under := placer.meet(o + Vector3.UP * 0.002, o + Vector3.DOWN * 0.05)
				if under.is_empty():
					off.append("%s at %s" % [item.id, (o - s).snappedf(0.01)])
		placer.stop()
	_check("puts down", put >= things * 0.8 and off.size() == 0, "%d of %d: %s; hanging in the air: %s; not: %s" % [put, things, on, off, miss])
	_check("hands", not player.placing and carry.list.size() == Carry.TOOLS.size() + things - put)
	# And take one of those.
	var found := 0
	var tried := 0
	for k: Vector2i in stash.laid.list:
		for r: Dictionary in stash.laid.list[k].slice(0, 12):
			tried += 1
			var at: Transform3D = world._loaded[k].node.global_transform * r.at
			if not _place_for(it, at, ItemLooks.of(r.it).box, spots, func(e): return e.has("laid") and is_same(e.laid, r)).is_empty():
				found += 1
	_check("found again", found >= tried * 0.8, "%d of %d" % [found, tried])
	await _boxes(it, spots)
	await _around(it, spots)
	await _bags()
	await _worn()
	await _back_again(it)
	await _kept(it)
	await _death()


## In and out of furniture.
func _boxes(it: Dictionary, _spots: Array) -> void:
	var c := {}
	for o: Dictionary in it.containers:
		if o.has("goods") and stash.of(o).size() > 1:
			c = o
			break
	if c.is_empty():
		_check("open shelves", false, "none with anything on them")
		c = it.containers[0]
	await _stand(it.node.global_transform * (c.at as Transform3D) * Vector3(0, 0, 1.0))
	searcher.open(c)
	var lists := searcher.lists
	var inside: int = lists.there.size()
	var lb := Items.weight_of(lists.there)
	print("  %s holds %s" % [c.name, ", ".join(lists._groups[0].map(func(g): return "%s %s" % [g.title, g.note]))])
	var had := carry.list.size()
	lists.side = 0
	var ok := lists.move()
	_check("out of the %s" % c.design, ok and carry.list.size() == had + 1, "%d things, %.1f lb" % [inside, lb])
	if c.has("goods"):
		var left: Dictionary = stash.less.values()[-1].values()[-1]
		_check("its shelves show it", not left.is_empty(), str(left))
	lists.side = 1
	lists.at[1] = lists._groups[1].size() - 1
	ok = lists.move()
	_check("back in", ok and absf(Items.weight_of(lists.there) - lb) < 0.01)
	lists.side = 0
	lists.move_all()
	_check("all of it", lists.there.is_empty() or carry.weight() > carry.limit() - 12.0, "%d left, %.1f lb carried of %.0f" % [lists.there.size(), carry.weight(), carry.limit()])
	lists.side = 1
	lists.move_all()
	_check("and back", carry.list.size() == Carry.TOOLS.size() or absf(Items.weight_of(lists.there) - float(c.lb)) < 5.0, "%d things carried" % (carry.list.size() - Carry.TOOLS.size()))
	searcher.close()
	await get_tree().physics_frame


## The Things page.
func _around(it: Dictionary, spots: Array) -> void:
	var screen: CharacterScreen = main.survivor.screen
	var best := Vector3.INF
	var most := 0
	for s: Vector3 in spots:
		var n := world.things_near(s + Vector3.UP * 0.9, Searcher.AROUND).size()
		if n > most:
			most = n
			best = s
	if best == Vector3.INF:
		return
	await _stand(best)
	screen.open(CharacterScreen.THINGS)
	var lists := screen.things_page.lists
	lists.on[0] = 0                          # (not the piece of furniture that happens to be looked at)
	lists.paint()
	_check("around", screen.is_open() and not lists.there.is_empty(), "%d of %d things in reach: %s" % [lists.there.size(), most, ", ".join(lists._groups[0].map(func(g): return g.title)).left(200)])
	var had := carry.list.size()
	lists.side = 0
	lists.move()
	_check("taken from around", carry.list.size() == had + 1)
	lists.side = 1
	lists.at[1] = lists._groups[1].size() - 1
	var lay := stash.laid.count()
	lists.move()
	_check("put at the feet", carry.list.size() == had and stash.laid.count() == lay + 1)
	screen.close()
	for _k in 8:
		await get_tree().physics_frame
	_check("walks on", player.process_mode == Node.PROCESS_MODE_INHERIT)


## Boxes and bags have room of their own, bottles hold liquids, and the inventory shows every place within reach.
func _bags() -> void:
	# Bottles.
	var soda := Items.make("soda_bottle")
	var full := Items.weight(soda)
	Items.pour_out(soda, 8.0)
	var some := [Items.title(soda), Items.note(soda), Items.weight(soda)]
	Items.pour_out(soda, 99.0)
	var none := [Items.title(soda), Items.note(soda), Items.weight(soda)]
	var went := Items.pour_in(soda, "gas", 99.0)
	_check("a bottle", absf(full - 1.4) < 0.05 and some[0] == "Bottle of soda" and some[1] == "12 / 20 oz   140 cal" and some[2] < full - 0.4 and none[0] == "Plastic bottle"
		and none[1] == "empty" and none[2] < 0.2 and went == 20.0 and Items.room(soda, "water") == 0.0 and Items.note(soda) == "gasoline   20 oz",
		"%s; %s; %s, then %s" % [some, none, Items.note(soda), Items.title(soda)])
	var can := Items.make("gas_can", {"fuel": 2.5})
	_check("a gas can", absf(Items.gas(can) - 2.5) < 0.001 and absf(Items.weight(can) - 2.0 - 2.5 * Items.FUEL_LB) < 0.01 and Items.note(can) == "gasoline   2.5 / 5 gal", Items.note(can))
	for id: String in ItemKinds.VESSELS:
		var v: Array = ItemKinds.VESSELS[id]
		if not Items.known(id) or (v[1] != "" and not ItemKinds.LIQUIDS.has(v[1])) or Items.dry(id) > float(Items.info(id).lb) + 0.001:
			_check("the bottle %s" % id, false)
	for id: String in ItemKinds.HOLDS:
		if not Items.known(id):
			_check("the bag %s" % id, false)
	# Bags.
	var lunch := Items.make("lunch_box")
	var pack := Items.make("backpack")
	_check("what goes into what", Items.no_room(pack, Items.make("windshield")).contains("too big") and Items.no_room(lunch, Items.make("dumbbell")) != "" and Items.no_room(lunch, pack) != ""
		and Items.no_room(pack, lunch) == "" and Items.no_room(pack, pack) != "" and Items.no_room(lunch, Items.make("apple")) == "",
		Items.no_room(pack, Items.make("windshield")))
	carry.take(pack)
	carry.take(soda)
	carry.take(Items.make("screwdriver"))
	var screen: CharacterScreen = main.survivor.screen
	screen.open(CharacterScreen.THINGS)
	var lists := screen.things_page.lists
	var names := func(k: int) -> Array: return lists.spots[k].map(func(p): return p.title)
	_check("places", lists.spots[1].size() == 2 and lists.spots[0].size() >= 2 and lists.spots[0][0].kind == ItemPlace.AROUND and (lists.spots[0][-1] as ItemPlace).kind == ItemPlace.BAG,
		"around: %s; on you: %s" % [names.call(0), names.call(1)])
	# What is in the hands goes into the backpack, and weighs as much there.
	lists.on[0] = lists.spots[0].size() - 1
	lists.side = 1
	lists.paint()
	var lb := carry.weight()
	var refused := []
	var hear := func(why: String) -> void: refused.append(why)
	lists.refused.connect(hear)
	for id: String in ["soda_bottle", "screwdriver", "backpack"]:
		lists.at[1] = lists._groups[1].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == id)
		lists.paint()
		lists.move()
	_check("into the backpack", (pack.get("holds", []) as Array).size() == 2 and absf(carry.weight() - lb) < 0.01 and refused.size() == 1 and carry.list.has(pack)
		and not carry.list.any(func(o): return o.id == "screwdriver") and carry.has("screwdriver") and is_same(carry.can(true), soda) and Items.note(pack).ends_with("/ 30 lb"),
		"%s in it, %s, %.1f lb carried; refused: %s" % [pack.get("holds", []).map(func(o): return o.id), Items.note(pack), carry.weight(), refused])
	# The backpack goes on the floor: there it is a place on the left, and what is in it comes out again.
	lists.on[0] = 0
	lists.at[1] = lists._groups[1].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == "backpack")
	lists.paint()
	var lay := stash.laid.count()
	lists.move()
	var down: bool = lists.spots[1].size() == 1 and not carry.has("screwdriver") and stash.laid.count() == lay + 1
	var at_: int = lists.spots[0].find_custom(func(p): return p.kind == ItemPlace.BAG and is_same(p.bag, pack))
	lists.on[0] = maxi(at_, 0)
	lists.side = 0
	lists.at[0] = 0
	lists.paint()
	var seen := lists.there.size()
	lists.move()
	_check("on the floor", down and at_ > 0 and seen == 2 and (pack.holds as Array).size() == 1 and carry.list.size() == Carry.TOOLS.size() + 1,
		"%s; %d in it, then %s" % [names.call(0), seen, pack.holds.map(func(o): return o.id)])
	# Up again with what is in it, and through LT to the next place.
	lists.on[0] = 0
	lists.paint()
	lists.at[0] = lists._groups[0].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == "backpack")
	lists.paint()
	lists.move()
	var was: int = lists.on[0]
	lists.next_place()
	_check("up again", carry.list.has(pack) and (pack.holds as Array).size() == 1 and stash.laid.count() == lay and lists.on[0] != was, "%s" % [names.call(0)])
	# A basket that still stands where the furniture was made takes things as it stands, and keeps them when somebody takes it.
	var basket: int = lists.spots[0].find_custom(func(p): return p.kind == ItemPlace.THING)
	if basket > 0:
		lists.on[0] = basket
		lists.side = 1
		lists.on[1] = 0
		lists.paint()
		lists.at[1] = lists._groups[1].find_custom(func(g): return not g.all.is_empty() and g.all[-1].id == "soda_bottle")
		lists.paint()
		lists.move()
		var in_it := lists.there.size()
		lists.on[0] = 0
		lists.side = 0
		lists.paint()
		lists.at[0] = lists._groups[0].find_custom(func(g): return not g.all.is_empty() and g.all[-1].has("holds") and g.all[-1].id != "backpack")
		lists.paint()
		var name_: String = lists.picked().get("title", "nothing")
		lists.move()
		var got: Array = carry.list.filter(func(o): return o.id != "backpack" and o.has("holds") and (o.holds as Array).any(func(i): return is_same(i, soda)))
		_check("a basket in its place", in_it == 1 and got.size() == 1,
			"%d in it, then %s taken: %s" % [in_it, name_, got.map(func(o): return "%s with %s" % [o.id, o.holds.map(func(i): return i.id)])])
	lists.refused.disconnect(hear)
	screen.close()
	for _k in 8:
		await get_tree().physics_frame
	# Y on the gamepad: a tap is the inventory, held it is flying, and whoever flies lands with a tap.
	await _pad_y(0.1)
	var opened: bool = screen.is_open() and screen.page == CharacterScreen.THINGS and not player.flying
	screen.close()
	for _k in 8:
		await get_tree().physics_frame
	await _pad_y(0.8)
	var flew: bool = player.flying and not screen.is_open()
	await _pad_y(0.1)
	_check("the inventory button", opened and flew and not player.flying and not screen.is_open(), "opened %s, flew %s, flies %s" % [opened, flew, player.flying])
	for _k in 8:
		await get_tree().physics_frame


## A pack on the back that makes what is in it lighter, a long weapon across the back, two small ones on the belt.
func _worn() -> void:
	for old: Dictionary in carry.list.filter(func(o): return o.id == "backpack"):
		carry.drop(old)
	var lunch := Items.make("lunch_box")
	var pack := Items.make("backpack", {"holds": [Items.make("hammer"), Items.make("hatchet"), Items.make("canned_soup"), lunch]})
	var bat := Items.make("baseball_bat")
	carry.list.append(pack)
	carry.list.append(bat)
	carry.tell()
	var screen: CharacterScreen = main.survivor.screen
	screen.open(CharacterScreen.THINGS)
	var lists := screen.things_page.lists
	var refused := []
	var hear := func(why: String) -> void: refused.append(why)
	lists.refused.connect(hear)
	# Picks a thing of a side by its name; in: the bag whose place to show there first.
	var pick := func(k: int, id: String, in_ := {}, the := {}) -> void:
		lists.side = k
		lists.on[k] = maxi(lists.spots[k].find_custom(func(p): return p.kind == ItemPlace.BAG and is_same(p.bag, in_)), 0)
		lists.paint()
		lists.at[k] = maxi(lists._groups[k].find_custom(func(g): return not g.all.is_empty() and (g.all[-1].id == id if the.is_empty() else is_same(g.all[-1], the))), 0)
		lists.paint()
	var loose := carry.weight()
	var inside := Items.weight_of(pack.holds)
	var own := Items.weight(pack) - inside
	pick.call(1, "backpack")
	lists.wear()
	var top: Dictionary = lists._groups[1][0]
	_check("a pack on the back", is_same(carry.worn("pack"), pack) and absf(loose - carry.weight() - own * 0.7 - inside * 0.6) < 0.01 and Items.note(pack).begins_with("worn   weight -60 %")
		and is_same(top.all[-1], pack) and absf(carry.eases(pack) - 0.4) < 0.001 and absf(carry.eases(lunch) - 0.4) < 0.001 and carry.eases(bat) == 1.0,
		"%.1f lb, then %.1f: %s" % [loose, carry.weight(), Items.note(pack)])
	# A hammer out of the pack onto the belt, but no third thing there.
	pick.call(1, "hammer", pack)
	lists.wear()
	var hammer := carry.worn("belt2")
	pick.call(1, "hatchet", pack)
	lists.wear()
	var full: bool = refused.size() == 1 and (pack.holds as Array).any(func(o): return o.id == "hatchet")
	pick.call(1, "pistol")
	lists.wear()
	var off: bool = carry.worn("belt1").is_empty() and carry.has("pistol") and lists._groups[1].any(func(g): return g.title == "Free: chest, waist, belt")
	pick.call(1, "hatchet", pack)
	lists.wear()
	_check("two on the belt", hammer.get("id", "") == "hammer" and not (pack.holds as Array).has(hammer) and full and off and carry.worn("belt1").get("id", "") == "hatchet"
		and (pack.holds as Array).size() == 2, "%s and %s; refused: %s" % [carry.worn("belt1").get("id", ""), carry.worn("belt2").get("id", ""), refused])
	# The bat takes the place of the axe, which is still there for the hands.
	pick.call(1, "baseball_bat")
	lists.wear()
	_check("a bat on the back", is_same(carry.worn("back"), bat) and carry.has("fire_axe") and not carry.list.any(func(o): return o.id == "fire_axe" and o.has("on"))
		and Items.note(bat) == "on your back" and carry.free_places() == "chest, waist", "free: %s" % carry.free_places())
	await get_tree().process_frame
	await get_tree().process_frame
	var seen: Array = main.worn_looks.shown.map(func(s): return s[0].id)
	_check("to be seen on the body", seen.size() == 4 and seen.has("backpack") and seen.has("baseball_bat") and seen.has("hammer") and seen.has("hatchet")
		and main.worn_looks.shown.all(func(s): return (s[1] as Node3D).is_inside_tree()), "%s" % [seen])
	# Everything else goes on the floor with RT; what is worn and the tools stay. Then the pack itself: it is no longer worn there.
	lists.on[0] = 0
	pick.call(1, "backpack")
	lists.move_all()
	var stays: bool = carry.list.all(func(o): return o.has("on") or o.id in Carry.TOOLS) and carry.list.size() == 4 + Carry.TOOLS.size()
	pick.call(1, "backpack")
	lists.move()
	var down: bool = not pack.has("on") and carry.worn("pack").is_empty() and not carry.list.has(pack)
	pick.call(0, "backpack", {}, pack)
	lists.wear()
	_check("off and on again", stays and down and is_same(carry.worn("pack"), pack) and carry.list.has(pack), "stays %s, down %s, %d things carried" % [stays, down, carry.list.size()])
	lists.refused.disconnect(hear)
	screen.close()
	# Whoever played before there were such places has the pistol and the axe where everybody starts with them.
	var old := Carry.new()
	old.player = player
	old.list = [Items.make("flashlight"), Items.make("fire_axe"), Items.make("pistol"), Items.make("backpack", {"on": "belt1"})]
	old.wear(old.list)
	var cleared: bool = not old.list[3].has("on")
	old.hang_first()
	_check("an old game", cleared and old.worn("back").get("id", "") == "fire_axe" and old.worn("belt1").get("id", "") == "pistol" and old.worn("pack").is_empty())
	old.free()
	carry.tell()
	for _k in 8:
		await get_tree().physics_frame


func _pad_y(seconds: float) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_Y
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(seconds if down else 0.15).timeout


## Away and back: what was taken is gone, what was put down is there.
func _back_again(it: Dictionary) -> void:
	var key: String = it.key
	var took: int = stash.gone[key].size()
	var all := _counts(it)
	var lay := stash.laid.count()
	var here := player.global_position
	var w := world.to_world(here)
	player.set_flying(true)
	player.global_position += Vector3(260, 40, 0)
	await _until(func(): return not world._interiors.has(key), 20.0)
	_check("left", not world._interiors.has(key))
	player.global_position = world.to_scene(w, here.y)
	await _until(func(): return world._interiors.get(key, {}).has("props") and world.interiors_pending() == 0, 60.0)
	var again: Dictionary = world._interiors.get(key, {})
	var now := _counts(again) if again.has("props") else {}
	var same := 0
	for n: int in now:
		same += int(now[n] == all.get(n, now[n]))
	_check("back", same > 0 and same == now.size() and stash.gone[key].size() == took, "%d parts with as many things as before, of %d" % [same, now.size()])
	await get_tree().create_timer(1.0).timeout
	var shown := 0
	for k: Vector2i in stash.laid.list:
		for r: Dictionary in stash.laid.list[k]:
			shown += 1 if r.has("node") and is_instance_valid(r.node) else 0
	_check("still lies there", stash.laid.count() == lay and shown == lay, "%d of %d" % [shown, lay])
	it.merge(again, true)
	player.set_flying(false)


## On the disk and back.
func _kept(it: Dictionary) -> void:
	var kept: ThingsKept = main.kept
	kept.file = "user://things_test.dat"
	player.gun.rounds = 3
	carry.take(Items.make("wrench"))
	var before := [carry.list.size(), stash.laid.count(), stash.gone.duplicate(true), stash.less.duplicate(true), stash.touched.size(), stash.laid.list.duplicate(true)]
	var packed := [Items.all_in(carry.list).size(), carry.weight(), Carry.SLOTS.map(func(s): return carry.worn(s).get("id", ""))]
	var t0 := Time.get_ticks_usec()
	kept.save()
	var size := FileAccess.get_file_as_bytes(kept.file).size()
	var took := Time.get_ticks_usec() - t0
	for k: Vector2i in stash.laid.list:
		for r: Dictionary in stash.laid.list[k]:
			stash.laid._hide(r)
	stash.laid.list.clear()
	stash.gone.clear()
	stash.less.clear()
	stash.contents.clear()
	stash.touched.clear()
	carry.begin()
	kept.restore()
	await get_tree().create_timer(1.0).timeout
	# (A few of them are shown at a time.)
	await _until(func(): return stash.laid.list.values().all(func(here): return here.all(func(r): return r.has("node"))), 10.0)
	_check("kept", before[0] == carry.list.size() and before[1] == stash.laid.count() and before[2] == stash.gone and before[3] == stash.less and before[4] == stash.touched.size() and player.gun.rounds == 3,
		"%d bytes, %.1f ms, %d cars" % [size, took / 1000.0, main.cars.records.values().filter(func(r): return r.state != null and r.state.touched).size()])
	var same := true
	var odd := []
	for k: Vector2i in stash.laid.list:
		for n in stash.laid.list[k].size():
			var r: Dictionary = stash.laid.list[k][n]
			var o: Dictionary = before[5][k][n]
			var this: bool = r.at.is_equal_approx(o.at) and ItemLooks.key_of(r.it) == ItemLooks.key_of(o.it) and r.has("node")
			if not this:
				odd.append("%s (%s%s%s)" % [r.it.id, "" if r.at.is_equal_approx(o.at) else "moved ", "" if ItemLooks.key_of(r.it) == ItemLooks.key_of(o.it) else "another look ", "" if r.has("node") else "not shown"])
			same = same and this
	_check("the same things", same, ", ".join(odd))
	_check("and what is in the bags and bottles", packed[0] == Items.all_in(carry.list).size() and absf(packed[1] - carry.weight()) < 0.01,
		"%d things with those in bags, %.1f lb" % [Items.all_in(carry.list).size(), carry.weight()])
	_check("and what is worn", packed[2] == Carry.SLOTS.map(func(s): return carry.worn(s).get("id", "")) and packed[2].count("") == 2, "%s" % [packed[2]])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))


func _death() -> void:
	var lay := stash.laid.count()
	var had := carry.list.size()
	main.survivor._on_died("a test")
	_check("everything stays with the dead", carry.list.is_empty() and stash.laid.count() == lay + had, "%d things" % had)
	main.survivor.start_over()
	_check("somebody new has the tools", carry.list.size() == Carry.TOOLS.size() + 5 and player.gun.loaded() == 8)
	await get_tree().physics_frame


# ------------------------------------------------------------------ pictures

func _views(it: Dictionary, path: String) -> void:
	main.hud.visible = false
	var spots := HomeTest._walk(it, player, 0.25, world.door_of(it.k, it.bi), InteriorBuilder._ring(world._loaded[it.k].data.vec.buildings[it.bi]))
	# The place with the most to see.
	var ranked := []
	for s: Vector3 in spots:
		ranked.append([world.things_near(s + Vector3.UP * 0.9, 1.8).size(), s])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var where: Vector3 = ranked[0][1]
	await _stand(where)
	var near := world.things_near(player.eyes(), 1.9)
	near = near.filter(func(e): return Searcher.clear(player, e[1] * (e[0].box as AABB).get_center()))
	var mid := Vector3.ZERO
	for e: Array in near:
		mid += e[1] * (e[0].box as AABB).get_center() / near.size()
	await _look(mid)
	player.next_weapon()
	await _save(path, "1_before")
	for e: Array in near.slice(0, near.size() / 2):
		searcher.target = {}
		var item := stash.take_thing(e[0], e[2])
		carry.list.append(item)
	carry.tell()
	await _save(path, "2_after")
	# One of those left, looked at: its corners and what the button does.
	var left: Array = near[-1]
	await _look(left[1] * (left[0].box as AABB).get_center())
	main.hud.visible = true
	searcher._timer = 0.0
	await get_tree().create_timer(0.3).timeout
	await _save(path, "3_look")
	main.hud.visible = false
	await _look(mid)
	# The inventory: a backpack with something in it, bottles, and the furniture within reach.
	var pack := Items.make("backpack")
	Items.inside(pack).append_array([Items.make("flashlight"), Items.make("canned_soup"), Items.make("bandage_box")])
	var water := Items.make("water_small")
	Items.pour_out(water, 6.9)
	for more: Dictionary in [pack, water, Items.make("soda_bottle"), Items.make("mug"), Items.make("gas_can", {"fuel": 2.5}), Items.make("storage_box")]:
		carry.list.append(more)
	carry.put_on(pack)
	main.survivor.screen.open(CharacterScreen.THINGS)
	var lists: LootLists = main.survivor.screen.things_page.lists
	lists.side = 1
	lists.paint()
	await _save(path, "4_page")
	lists.side = 0
	lists.next_place()
	lists.side = 1
	lists.next_place()
	await _save(path, "4b_bag")
	main.survivor.screen.close()
	for more: Dictionary in carry.list.filter(func(o): return o.id in ["backpack", "storage_box", "gas_can", "mug", "soda_bottle", "water_small"]):
		carry.drop(more)
	for _k in 8:
		await get_tree().physics_frame
	# Everything in a row on the floor, and one still in the hands.
	var down := player.global_position - player.global_basis.z * 1.1
	var small := {}
	var n := 0
	for item: Dictionary in carry.list.slice(Carry.TOOLS.size()):
		if small.is_empty() and (ItemLooks.of(item).box as AABB).get_longest_axis_size() < 0.4:
			small = item
			continue
		carry.drop(item)
		if n < 9 and (ItemLooks.of(item).box as AABB).get_longest_axis_size() < 0.5:
			stash.put_down(item, down - player.global_basis.z * 0.5)
			n += 1
	await _look(down)
	placer.begin(small)
	await _save(path, "5_placing")
	placer.put()
	await _save(path, "6_floor")
	placer.stop()


## The player from outside with a pack, the axe, the pistol and a hatchet on them.
func _worn_views(path: String) -> void:
	main.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	for more: Dictionary in [Items.make("backpack"), Items.make("hatchet")]:
		carry.list.append(more)
		carry.put_on(more)
	player.set_look(deg_to_rad(-23.0), -0.06)        # with the sun behind us
	player.set_third_person(true)
	for _k in 10:
		await get_tree().physics_frame
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 50.0
	var b := Basis(Vector3.UP, player.rotation.y)
	for v: Array in [["behind", Vector3(0.6, 1.35, 2.3)], ["left", Vector3(-2.0, 1.2, 0.9)], ["right", Vector3(2.0, 1.2, 0.9)], ["woman", Vector3(-0.6, 1.35, 2.3)]]:
		if v[0] == "woman":
			player.set_body("woman" if player.body.kind == "man" else "man")
			for _k in 10:
				await get_tree().physics_frame
		cam.global_position = player.global_position + b * v[1]
		cam.look_at(player.global_position + Vector3.UP * 1.05)
		cam.make_current()
		await _save(path, "worn_" + v[0])
	cam.queue_free()


func _save(path: String, name_: String) -> void:
	await get_tree().create_timer(0.4).timeout
	await main._save_view(path.replace(".png", "_%s.png" % name_).replace(".jpg", "_%s.jpg" % name_))
