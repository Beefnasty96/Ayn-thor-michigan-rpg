class_name ItemPlace
extends RefCounted
## Where things are, for LootLists: on the player, in a bag or a box (carried or not), in a piece of furniture or a trunk, or lying
## about around the player.

enum {AROUND, FURNITURE, BAG, THING, CARRY}

var kind := AROUND
var title := "Around you"
var stash: Stash
var c := {}                          ## FURNITURE: the container
var bag := {}                        ## BAG: the box or bag, an item
var thing := {}                      ## THING: a box or bag that still stands where the furniture was made, see Props ...
var house := ""                      ## ... and the key of its building
var _found := []                     ## AROUND: [item, thing or laid thing, key of the building], ...


static func inside(stash_: Stash, container: Dictionary) -> ItemPlace:
	var p := ItemPlace.new()
	p.kind = FURNITURE
	p.stash = stash_
	p.c = container
	p.title = "In here" if not container.has("name") else String(container.name)[0].to_upper() + String(container.name).substr(1)
	return p


static func around(stash_: Stash) -> ItemPlace:
	var p := ItemPlace.new()
	p.stash = stash_
	return p


## What the player has on them.
static func hands(stash_: Stash) -> ItemPlace:
	var p := ItemPlace.new()
	p.kind = CARRY
	p.stash = stash_
	p.title = "You carry"
	return p


## A box or bag that is an item: carried, in something, or put down.
static func in_bag(stash_: Stash, it: Dictionary) -> ItemPlace:
	var p := ItemPlace.new()
	p.kind = BAG
	p.stash = stash_
	p.bag = it
	p.title = Items.title(it)
	return p


## A box or bag nobody has moved yet.
static func in_thing(stash_: Stash, t: Dictionary, house_: String) -> ItemPlace:
	var p := ItemPlace.new()
	p.kind = THING
	p.stash = stash_
	p.thing = t
	p.house = house_
	p.title = Items.info(t.id).n
	return p


## Is this the same place as that one?
func same(o: ItemPlace) -> bool:
	if o == null or o.kind != kind:
		return false
	match kind:
		FURNITURE:
			return c.get("key", "") == o.c.get("key", "-") or is_same(c, o.c)
		BAG:
			return is_same(bag, o.bag)
		THING:
			return house == o.house and thing.key == o.thing.key
	return true


func items() -> Array:
	match kind:
		FURNITURE:
			return stash.of(c)
		BAG:
			return Items.inside(bag)
		THING:
			return stash.in_thing(house, thing)
		CARRY:
			return stash.carry.list
	return _found.map(func(e): return e[0])


## Does what is in here weigh on the player?
func carried() -> bool:
	return kind == CARRY or (kind == BAG and stash.carry.every().any(func(o): return is_same(o, bag)))


## [pounds in it, pounds that go in], or [] where nobody counts.
func load() -> Array:
	match kind:
		FURNITURE:
			if c.has("body"):
				return []                # nobody weighs that
			return [Items.weight_of(items()), float(c.lb)]
		BAG:
			return [Items.weight_of(items()), Items.cap(bag.id)]
		THING:
			return [Items.weight_of(items()), Items.cap(thing.id)]
		CARRY:
			return [stash.carry.weight(), stash.carry.limit()]
	return []


## Look again at what is there.
func look() -> void:
	if kind != AROUND:
		return
	_found = []
	var player := stash.carry.player
	if player.vehicle != null:
		return
	var at := player.global_position + Vector3.UP * 0.9
	for e: Array in stash.laid.near(at, Searcher.AROUND):
		# (What was dropped at the feet may lie where only a hand gets to.)
		var p: Vector3 = e[1] * (ItemLooks.of(e[0].it).box as AABB).get_center()
		if Searcher.clear(player, p) or Searcher.clear(player, p, player.global_position + Vector3.UP * 0.5):
			_found.append([e[0].it, e[0], "", (e[1] as Transform3D).origin.distance_squared_to(at)])
	for e: Array in stash.world.things_near(at, Searcher.AROUND):
		var there: Vector3 = (e[1] as Transform3D) * (e[0].box as AABB).get_center()
		var it := stash.seen(e[0], e[2])
		if not it.is_empty() and Searcher.clear(player, there):
			_found.append([it, e[0], e[2], there.distance_squared_to(at)])
	_found.sort_custom(func(a, b): return a[3] < b[3])


## The boxes and bags among what lies around, as places of their own.
func bags() -> Array:
	var out := []
	for e: Array in _found:
		if Items.opens(e[0]):
			out.append(in_bag(stash, e[0]) if e[2] == "" else in_thing(stash, e[1], e[2]))
	return out


## Why something from `from` can't go in here, or "".
func why_not(it: Dictionary, from: ItemPlace) -> String:
	if carried() and not from.carried() and not stash.carry.room_for(it, bag):
		return "That is too heavy to carry with all the rest."
	match kind:
		AROUND:
			if stash.carry.player.vehicle != null:
				return "Get out first."
		FURNITURE:
			if c.has("body"):
				return "You don't put anything back in there."
			if Items.weight_of(items()) + Items.weight(it) > float(c.lb) + 0.01:
				return "There is no room for it in here."
		BAG:
			return Items.no_room(bag, it)
		THING:
			if from.kind == AROUND and from._found.any(func(e): return is_same(e[0], it) and e[2] == house and e[1].key == thing.key):
				return "It can't go into itself."
			return Items.no_room({"id": thing.id, "holds": items()}, it)
	return ""


## Somebody takes it from here. Returns what they have then: a thing that was part of the furniture is only now a thing of its own.
func give(it: Dictionary) -> Dictionary:
	match kind:
		FURNITURE:
			_strike(items(), it)
			it.erase("stuck")
			if c.has("body"):
				stash.pockets.took(it)
			stash.changed(c)
		BAG:
			_strike(items(), it)
		THING:
			_strike(items(), it)
			stash.thing_changed(house, thing)
		CARRY:
			stash.carry.drop(it)
		AROUND:
			for q in _found.size():
				var e: Array = _found[q]
				if is_same(e[0], it):
					_found.remove_at(q)
					return stash.laid.take(e[1]) if e[2] == "" else stash.take_thing(e[1], e[2])
	return it


static func _strike(list: Array, it: Dictionary) -> void:
	for q in list.size():
		if is_same(list[q], it):
			list.remove_at(q)
			return


## Puts something here: ask why_not() first.
func add(it: Dictionary) -> void:
	if kind in [FURNITURE, BAG, THING]:
		Lighters.put_out(it)
	match kind:
		AROUND:
			stash.put_down(it, stash.carry.player.global_position)
		FURNITURE:
			Items.add(items(), it)
			stash.changed(c)
		BAG:
			Items.add(items(), it)
		THING:
			Items.add(items(), it)
			stash.thing_changed(house, thing)
		CARRY:
			if it.id == "pistol" and not stash.carry.has("pistol"):
				stash.carry._hand_gun(it)
			Items.add(stash.carry.list, it)


## Puts something here. Says why not, or "".
func put(it: Dictionary) -> String:
	var why := why_not(it, self)
	if why == "":
		add(it)
		look()
	return why
