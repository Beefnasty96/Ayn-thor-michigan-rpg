class_name Stash
extends Node3D
## What lies in furniture and cars, what was put down (Laid) and what was taken from where it lay (Props). Every container has the
## same things in it in every game (CarLoot, and what its shelves show), until somebody took them.

var world: WorldStreamer
var cars: Cars
var carry: Carry
var laid: Laid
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
	world.furniture.gone = gone
	world.furniture.less = less


## The things in a container, a list to change.
func of(c: Dictionary) -> Array:
	if c.has("items"):
		return c.items
	var key: String = c.key
	if not contents.has(key):
		contents[key] = CarLoot.in_container(c)
		_stock(c, contents[key])
	_keys(c, contents[key])
	return contents[key]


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


## What stands on its open shelves for everybody to see is really in there, as far as it can hold it.
func _stock(c: Dictionary, list: Array) -> void:
	if not c.has("goods"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/goods")
	var room := float(c.lb) * 0.95 - Items.weight_of(list)
	full[c.key] = {}
	for g: Dictionary in c.goods:
		if g.get("also", false):
			continue
		for _k in int(g.n):
			var id := ItemKinds.one_of(g.k, rng)
			var it := Items.make(id, {"v": rng.randi() % 8})
			room -= Items.weight(it)
			if room < 0.0 and not list.is_empty():
				return
			Items.add(list, it)
			full[c.key][g.k] = int(full[c.key].get(g.k, 0)) + 1


## Something was taken out of a container or put in: its shelves show it.
func changed(c: Dictionary) -> void:
	if c.has("items"):
		return                               # a car: CarMenu knows
	touched[c.key] = true
	if not c.has("goods") or not full.has(c.key):
		return
	var have := {}
	for it: Dictionary in contents[c.key]:
		var kind: String = Items.info(it.id).get("shelf", "")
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
	var it := props.take(t)
	# A box goes with what somebody put into it.
	var key := _thing_key(house, t)
	if contents.has(key):
		if not (contents[key] as Array).is_empty():
			it["holds"] = contents[key]
		contents.erase(key)
		touched.erase(key)
	return it


## A thing that is still where the furniture was made, as it will be in the hands: a box with what somebody put into it.
func seen(t: Dictionary, house: String) -> Dictionary:
	var props: Props = (t.props as WeakRef).get_ref()
	if props == null:
		return {}
	var it := props.item(t)
	var key := _thing_key(house, t)
	if contents.has(key) and not (contents[key] as Array).is_empty():
		it["holds"] = contents[key]
	return it


## The things in a box or bag that still stands where the furniture was made: a list to change.
func in_thing(house: String, t: Dictionary) -> Array:
	var key := _thing_key(house, t)
	if not contents.has(key):
		contents[key] = []
	return contents[key]


func thing_changed(house: String, t: Dictionary) -> void:
	touched[_thing_key(house, t)] = true


static func _thing_key(house: String, t: Dictionary) -> String:
	return "%s//%s" % [house, t.key]


## Puts something on the floor beside somebody's feet.
func put_down(it: Dictionary, feet: Vector3) -> void:
	carry.sync()
	laid.drop(it, feet, carry.player.rotation.y)
