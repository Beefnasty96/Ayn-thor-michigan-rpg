class_name Stash
extends Node3D
## What lies in furniture and cars, what was put down (Laid) and what was taken from where it lay (Props). Every container has the
## same things in it in every game (CarLoot, and what its shelves show), until somebody took them.

var world: WorldStreamer
var cars: Cars
var boats: Boats
var trailers: Trailers
var carry: Carry
var laid: Laid
var pockets: Pockets                 ## what the dead have on them
var hearths: Hearths                 ## stoves, fires, generators
var contents := {}                   ## key of a container -> its things
var touched := {}                    ## keys of those somebody took something from or put something in
var full := {}                       ## key of a container -> how many of each kind of goods it had at first
var gone := {}                       ## key of a building -> {key of a thing somebody took from there: true}
var less := {}                       ## key of a building -> {short key of a container: what its shelves still show}


func setup(world_: WorldStreamer, cars_: Cars, carry_: Carry) -> void:
	world = world_
	cars = cars_
	carry = carry_
	laid = Laid.new()
	laid.name = "Laid"
	add_child(laid)
	laid.setup(world, carry.player)
	laid.stash = self
	world.laid = laid
	world.furniture.gone = gone
	world.furniture.less = less


## The things in a container, a list to change.
func of(c: Dictionary) -> Array:
	if c.has("items"):
		return c.items
	var key: String = c.key
	if not contents.has(key):
		contents[key] = CarLoot.in_container(c)
		FoodLoot.put_in(c, contents[key])
		BookLoot.put_in(c, contents[key])
		BookLoot.papers(c, contents[key])
		GearLoot.put_in(c, contents[key])
		MedLoot.put_in(c, contents[key])
		SewLoot.put_in(c, contents[key])
		ToolLoot.put_in(c, contents[key])
		GunLoot.add(c, contents[key])
		_stock(c, contents[key])
		Books.name_all(contents[key], hash(String(key) + "/titles"), BookLoot.likes(c))
		Stars.give(contents[key], key, luck_of(c))
	_keys(c, contents[key])
	return contents[key]


## How good the things in there may be: what was locked up is better.
static func luck_of(c: Dictionary) -> float:
	var n := String(c.get("name", "")).to_lower()
	return clampf(Stars.luck_in(String(c.get("room", ""))) + (0.3 if n.contains("safe") or n.contains("locker") else 0.0), -1.0, 1.0)


## Is this where the key of a car outside was put?
func _keys(c: Dictionary, list: Array) -> void:
	var house := String(c.key).get_slice("/", 0)
	if CarLoot.key_place(c) == 0:
		return
	for r: Dictionary in cars.keys_in(house):
		var all: Array = world._interiors.get(house, {}).get("containers", [])
		if CarLoot.place_of_key(r.id, all) == c.key:
			var s := cars.state_of(r)
			list.append(CarLoot.key(s))
			s.key_at = "found"
			s.touched = true
	for b: MotorBoat in world.get_tree().get_nodes_in_group("motor_boats"):
		if b.state.home == house and house != "" and b.state.key_at == "house" \
				and CarLoot.place_of_key(b.state.id, world._interiors.get(house, {}).get("containers", [])) == c.key:
			list.append(CarLoot.key(b.state))
			b.state.key_at = "found"
			b.state.touched = true


## What stands on its open shelves for everybody to see is really in there, as far as it can hold it.
func _stock(c: Dictionary, list: Array) -> void:
	if not c.has("goods"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/goods")
	var luck := RandomNumberGenerator.new()
	luck.seed = rng.seed + 1
	var room := float(c.lb) * 0.95 - Items.weight_of(list)
	full[c.key] = {}
	for g: Dictionary in c.goods:
		if g.get("also", false):
			continue
		for _k in int(g.n):
			var id := BookLoot.instead(c, ItemKinds.one_of(g.k, rng), list.size())
			var it := Items.make(id, {"v": rng.randi() % 8})
			SewLoot.fill(it, luck)
			if id in Medicine.KITS:
				MedLoot.fill_kit(it, luck)
			room -= Items.weight(it)
			if room < 0.0 and not list.is_empty():
				return
			Items.add(list, it)
			full[c.key][g.k] = int(full[c.key].get(g.k, 0)) + 1


## Something was taken out of a container or put in: its shelves show it.
func changed(c: Dictionary) -> void:
	if c.has("body"):
		pockets.changed(c.body)
		return
	if c.has("items"):
		return                               # a car: CarMenu knows
	touched[c.key] = true
	if c.has("owner"):
		weigh(c.owner)
	if not c.has("goods") or not full.has(c.key):
		return
	var have := {}
	for it: Dictionary in contents[c.key]:
		# (A can of soup may stand in a kitchen as well as in a shop.)
		var kind: String = Items.info(it.id).get("shelf", "")
		if not full[c.key].has(kind):
			for k: String in full[c.key]:
				if ItemKinds.in_row(k, it.id) or Books.is_a(it) and k in Books.ROWS:
					kind = k
					break
		have[kind] = int(have.get(kind, 0)) + int(it.get("n", 1))
	var most := {}
	for g: Dictionary in c.goods:
		if not g.get("also", false):
			most[g.k] = int(most.get(g.k, 0)) + int(g.n)
	var left := {}
	for kind: String in most:
		var part := float(have.get(kind, 0)) / maxf(float(full[c.key].get(kind, 0)), 1.0)
		left[kind] = ceili(most[kind] * clampf(part, 0.0, 1.0))
	var at := String(c.key).rfind("/")
	var house := String(c.key).substr(0, at)
	if not less.has(house):
		less[house] = {}
	less[house][String(c.key).substr(at + 1)] = left
	var props: Props = (c.props as WeakRef).get_ref() if c.has("props") else null
	if props != null:
		props.show_goods(c, left)


## Takes a thing from where it belongs, for good. house: key of the building it is in.
func take_thing(t: Dictionary, house: String) -> Dictionary:
	var props: Props = (t.props as WeakRef).get_ref()
	if props == null:
		return {}
	if not gone.has(house):
		gone[house] = {}
	gone[house][t.key] = true
	if t.id in Medicine.KITS:
		in_thing(house, t)
	if t.id == "knife_block":
		in_thing(house, t)
	var it := props.take(t)
	# A box goes with what somebody put into it.
	var key := _thing_key(house, t)
	if contents.has(key):
		if not (contents[key] as Array).is_empty() or it.has("holds"):
			it["holds"] = contents[key]
		contents.erase(key)
		touched.erase(key)
	return Stars.grade(it, key)


## A thing that is still where the furniture was made, as it will be in the hands: a box with what somebody put into it.
func seen(t: Dictionary, house: String) -> Dictionary:
	var props: Props = (t.props as WeakRef).get_ref()
	if props == null:
		return {}
	if t.id == "knife_block":
		in_thing(house, t)
	var it := props.item(t)
	if t.id in Medicine.KITS:
		in_thing(house, t)
	var key := _thing_key(house, t)
	if contents.has(key) and (it.has("holds") or not (contents[key] as Array).is_empty()):
		it["holds"] = contents[key]
	return Stars.grade(it, key)


## The things in a box or bag that still stands where the furniture was made: a list to change.
func in_thing(house: String, t: Dictionary) -> Array:
	var key := _thing_key(house, t)
	if not contents.has(key):
		contents[key] = MedLoot.in_kit(t.id, key) if t.id in Medicine.KITS else _in_block(key) if t.id == "knife_block" else (t.more.get("holds", []) as Array).duplicate(true)       # (some are found with something in them)
		Stars.give(contents[key], key + "/in")
	return contents[key]


## Most of its slots still have their knife.
static func _in_block(key: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key + "/knives")
	var out := []
	for id: String in ["kitchen_knife", "bread_knife", "carving_knife", "boning_knife", "paring_knife", "steak_knife", "steak_knife"]:
		if rng.randf() < 0.45:
			out.append(Items.make(id, {"v": 0}))
	return out


func thing_changed(house: String, t: Dictionary) -> void:
	touched[_thing_key(house, t)] = true


static func _thing_key(house: String, t: Dictionary) -> String:
	return "%s//%s" % [house, t.key]


## Puts something on the floor beside somebody's feet.
func put_down(it: Dictionary, feet: Vector3) -> void:
	carry.sync()
	laid.drop(it, feet, carry.player.rotation.y)


# ------------------------------------------------------------------ moving furniture

## Adds up what is in a moved piece of furniture. What it stands on (a truck) feels it.
func weigh(it: Dictionary) -> void:
	var sum := 0.0
	for key: String in contents:
		if key.begins_with(String(it.f) + "/"):
			sum += Items.weight_of(contents[key])
	it["inside"] = sum
	laid.heavier(it)


## How good a piece of furniture is that still stands where it was made: 0 to 2, see Stars.
static func stars_of_piece(house: String, m: Dictionary) -> int:
	return Stars.at("%s/%s" % [house, Props.piece_key(m)])


## A name for a piece of furniture nobody has moved before.
func _name() -> String:
	_named += 1
	return "f%d_%d" % [int(Time.get_unix_time_from_system() * 10.0), _named]


var _named := 0


## What a piece of furniture in a building weighs with all that is in it.
func weight_of_piece(hit: Dictionary) -> float:
	var m: Dictionary = (hit.props as Props).made[hit.piece]
	var sum := FurnitureCatalog.heft(FurnitureCatalog.design(m.d), m.s)
	for c: Dictionary in _containers_of(hit):
		sum += Items.weight_of(of(c))
	return sum


func _containers_of(hit: Dictionary) -> Array:
	return (hit.home.get("containers", []) as Array).filter(func(c): return int(c.piece) == int(hit.piece) and c.has("props") and (c.props as WeakRef).get_ref() == hit.props)


## Takes a piece of furniture out of the building it was made in, for good, with everything in it. hit: from WorldStreamer.furniture_at().
## Returns it as an item. What stood on it stands on the floor now.
func take_piece(hit: Dictionary) -> Dictionary:
	var props: Props = hit.props
	var m: Dictionary = props.made[hit.piece]
	var it := {"id": m.d, "f": _name(), "made": {"d": m.d, "s": m.s, "l": (m.l as Dictionary).duplicate(), "r": m.r}}
	if m.has("fate"):
		it.made["fate"] = m.fate
	var house: String = hit.house
	it["q"] = stars_of_piece(house, m)
	# What is in it comes along under its new name.
	var n := 0
	var mine := _containers_of(hit)
	for c: Dictionary in mine:
		var key := "%s/%d" % [it.f, n]
		contents[key] = of(c)
		touched[key] = true
		if full.has(c.key):
			full[key] = full[c.key]
			full.erase(c.key)
		var short := String(c.key).get_slice("/", String(c.key).get_slice_count("/") - 1)
		if less.has(house) and less[house].has(short):
			if not less.has(it.f):
				less[it.f] = {}
			less[it.f][str(n)] = less[house][short]
			less[house].erase(short)
		contents.erase(c.key)
		touched.erase(c.key)
		n += 1
	hit.home["containers"] = (hit.home.containers as Array).filter(func(c): return not mine.any(func(o): return is_same(o, c)))
	# So do the small things that belong to it, except for those somebody took.
	var again := StorageMaker.new()
	again.sack = Ransack.again(m)
	again.make(FurnitureCatalog.design(m.d), m.s, m.l, Transform3D.IDENTITY, m.r)
	for t in again.things:
		var new_key := Props.key_of(t)
		if (m.get("lost", {}) as Dictionary).has(int(t.n)):
			if not gone.has(it.f):
				gone[it.f] = {}
			gone[it.f][new_key] = true
			continue
		for was in props.things:
			if int(was.get("of", -1)) == int(hit.piece) and int(was.n) == int(t.n) and contents.has(_thing_key(house, was)):
				contents["%s//%s" % [it.f, new_key]] = contents[_thing_key(house, was)]
				touched["%s//%s" % [it.f, new_key]] = true
				contents.erase(_thing_key(house, was))
				touched.erase(_thing_key(house, was))
	var here: Transform3D = hit.home.node.global_transform * (m.at as Transform3D)
	_put_off(here, m.s, props, house, int(hit.piece), hit.home.node.global_transform)
	if not gone.has(house):
		gone[house] = {}
	gone[house][Props.piece_key(m)] = true
	props.take_piece(hit.piece)
	if hearths != null:
		hearths.moved("%s/%s" % [house, Props.piece_key(m)], it.f)
	weigh(it)
	return it


## Whatever stands on a piece of furniture (its left back corner at `here`) goes straight down to where the piece stood.
func _put_off(here: Transform3D, size: Vector3, props: Props, house: String, piece: int, tile: Transform3D) -> void:
	var back := here.affine_inverse()
	var over := AABB(Vector3(0, 0.12, 0), Vector3(size.x, size.y + 0.5, size.z))
	if props != null:
		for t in props.things.duplicate():
			var at: Transform3D = tile * (t.at as Transform3D)
			var foot: Vector3 = back * (at * Vector3((t.box as AABB).get_center().x, (t.box as AABB).position.y, (t.box as AABB).get_center().z))
			if int(t.get("of", -1)) != piece and over.has_point(foot) and not Items.info(t.id).get("wall", false):
				var it := take_thing(t, house)
				laid.put(it, Transform3D(at.basis.orthonormalized(), here * Vector3(foot.x, 0.0, foot.z)))
	for e: Array in laid.near(here * (size * 0.5), size.length() * 0.5 + 0.3):
		var foot: Vector3 = back * (e[1] as Transform3D).origin
		if over.has_point(foot) and not Items.info(e[0].it.id).get("wall", false):
			var car: String = e[0].get("car", "")
			var it := laid.take(e[0])
			laid.put(it, Transform3D((e[1] as Transform3D).basis, here * Vector3(foot.x, 0.0, foot.z)), car)


## Takes up a piece of furniture somebody moved before. r: see Laid.
func take_moved(r: Dictionary) -> Dictionary:
	var here := laid.place_of(r) * ItemLooks.foot_of(r.it.made)
	var it := laid.take(r)
	_put_off(here, it.made.s, null, "", -1, Transform3D.IDENTITY)
	if hearths != null:
		hearths.moved(it.f, it.f)
	weigh(it)
	return it
