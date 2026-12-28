class_name Carry
extends Node
## What the player has on them, by weight. The pistol and the tools they started with hang on their belt: one of each weighs on their
## stamina, but takes no room from the rest. Bags and boxes among it have things of their own in them (Items.inside()): those weigh as
## much as anything else, and tools, keys and gas in them can be used from there.

signal changed

const BELT := ["pistol", "fire_axe", "shovel", "pry_bar", "flashlight"]

var player: Player
var list: Array = []


## What everybody starts with.
func begin() -> void:
	list = []
	for id: String in BELT:
		list.append(Items.make(id))
	list[0].merge({"rounds": PlayerGun.MAGAZINE, "chamber": 1}, true)
	_hand_gun(list[0])
	tell()


## What they had on them in an earlier game.
func wear(list_: Array) -> void:
	list = list_
	for it: Dictionary in list:
		if it.id == "pistol":
			_hand_gun(it)
			break
	tell()


func limit() -> float:
	return player.stamina.carry_limit()


## Pounds of what is not on the belt.
func weight() -> float:
	return Items.weight_of(list) - belt_weight()


func belt_weight() -> float:
	var sum := 0.0
	for id: String in BELT:
		if has(id):
			sum += Items.info(id).lb
	return sum


func room_for(it: Dictionary) -> bool:
	return (it.id in BELT and not has(it.id)) or weight() + Items.weight(it) <= limit() + 0.01


func take(it: Dictionary) -> bool:
	if not room_for(it):
		return false
	if it.id == "pistol" and not has("pistol"):
		_hand_gun(it)
	Items.add(list, it)
	tell()
	return true


func drop(it: Dictionary) -> void:
	sync()
	_out_of(list, it)
	if it.id == "pistol" and has("pistol"):
		_hand_gun(list[list.find_custom(func(o): return o.id == "pistol")])
	tell()


## Everything, also what is in the bags.
func every() -> Array:
	return Items.all_in(list)


## What hangs on the belt must hang there; anything else may be in a bag.
func has(id: String) -> bool:
	return Items.has(list if id in BELT else every(), id)


func count(id: String) -> int:
	return Items.count(every(), id)


func use(id: String, n := 1) -> bool:
	var did := Items.use(list, id, n)
	for it: Dictionary in ([] if did else every()):
		if it.has("holds") and Items.use(it.holds, id, n):
			did = true
			break
	if did:
		tell()
	return did


func key_for(car: String) -> bool:
	return every().any(func(it): return it.id == "car_key" and it.get("car", "") == car)


## Takes something out of wherever it is on the player.
func take_out(it: Dictionary) -> void:
	sync()
	_out_of(list, it)
	tell()


func _out_of(from: Array, it: Dictionary) -> bool:
	for k in from.size():
		if is_same(from[k], it):
			from.remove_at(k)
			return true
		if from[k].has("holds") and _out_of(from[k].holds, it):
			return true
	return false


## Something to carry gas in: the one with the most in it, or the one with the most room for it. A gas can before a bottle.
func can(full: bool) -> Dictionary:
	var best := {}
	var most := 0.0
	for it: Dictionary in every():
		var g := Items.gas(it) if full else Items.room(it, "gas") / Items.OZ
		if g < 0.01:
			continue
		if it.id == "gas_can":
			g += 100.0
		if g > most:
			most = g
			best = it
	return best


## The rounds are in the pistol in the player's hands: write down how many before somebody looks at the item.
func sync() -> void:
	for it: Dictionary in list:
		if it.id == "pistol" and player.gun != null:
			it["rounds"] = player.gun.rounds
			it["chamber"] = 1 if player.gun.chamber else 0
			return


func _hand_gun(it: Dictionary) -> void:
	if player.gun != null:
		player.gun.rounds = int(it.get("rounds", 0))
		player.gun.chamber = int(it.get("chamber", 0)) > 0


## After something came or went: strength and stamina want to know, and what is no longer there can't be in the hands.
func tell() -> void:
	player.stamina.loads["tools"] = weight()
	player.stamina.loads["weapons"] = belt_weight()
	player.keep_only(self)
	changed.emit()
