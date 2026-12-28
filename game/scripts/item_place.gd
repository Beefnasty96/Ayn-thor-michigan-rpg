class_name ItemPlace
extends RefCounted
## Where things are while they are not carried, for LootLists: in a container, or lying about around the player.

var title := "In here"
var stash: Stash
var c := {}                          ## the container, {} for what is around the player
var _found := []                     ## around: [item, thing or laid thing, key of the building], ...


static func inside(stash_: Stash, container: Dictionary) -> ItemPlace:
	var p := ItemPlace.new()
	p.stash = stash_
	p.c = container
	return p


static func around(stash_: Stash) -> ItemPlace:
	var p := ItemPlace.new()
	p.stash = stash_
	p.title = "Around you"
	return p


func items() -> Array:
	if not c.is_empty():
		return stash.of(c)
	return _found.map(func(e): return e[0])


## Look again at what is there.
func look() -> void:
	if not c.is_empty():
		return
	_found = []
	var player := stash.carry.player
	if player.vehicle != null:
		return
	var at := player.global_position + Vector3.UP * 0.9
	for e: Array in stash.laid.near(at, Searcher.AROUND):
		if Searcher.clear(player, e[1] * (ItemLooks.of(e[0].it).box as AABB).get_center()):
			_found.append([e[0].it, e[0], "", (e[1] as Transform3D).origin.distance_squared_to(at)])
	for e: Array in stash.world.things_near(at, Searcher.AROUND):
		var there: Vector3 = (e[1] as Transform3D) * (e[0].box as AABB).get_center()
		var props: Props = (e[0].props as WeakRef).get_ref()
		if props != null and Searcher.clear(player, there):
			_found.append([props.item(e[0]), e[0], e[2], there.distance_squared_to(at)])
	_found.sort_custom(func(a, b): return a[3] < b[3])


## Somebody takes it from here.
func give(it: Dictionary) -> void:
	if not c.is_empty():
		_strike(stash.of(c), it)
		stash.changed(c)
		return
	for q in _found.size():
		var e: Array = _found[q]
		if is_same(e[0], it):
			if e[2] == "":
				stash.laid.take(e[1])
			else:
				stash.take_thing(e[1], e[2])
			_found.remove_at(q)
			return


## Of several that lie as one somebody took some.
func fewer() -> void:
	if not c.is_empty():
		stash.changed(c)


static func _strike(list: Array, it: Dictionary) -> void:
	for q in list.size():
		if is_same(list[q], it):
			list.remove_at(q)
			return


## Puts something here. Says why not, or "".
func put(it: Dictionary) -> String:
	if c.is_empty():
		if stash.carry.player.vehicle != null:
			return "Get out first."
		stash.put_down(it, stash.carry.player.global_position)
		look()
		return ""
	var list := stash.of(c)
	if Items.weight_of(list) + Items.weight(it) > float(c.lb) + 0.01:
		return "There is no room for it in here."
	Items.add(list, it)
	stash.changed(c)
	return ""
