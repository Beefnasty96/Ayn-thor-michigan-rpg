class_name Carry
extends Node
## What the player has on them, by weight. A small start for an inventory: so far there are only things for cars.

signal changed

const LIMIT := 50.0                  ## pounds, as long as there is no strength (Player.stamina)

var player: Node
var list: Array = []


func limit() -> float:
	var st: Variant = player.get("stamina") if player != null else null
	return float(st.carry_limit()) if st != null and st.has_method("carry_limit") else LIMIT


func weight() -> float:
	return Items.weight_of(list)


func room_for(it: Dictionary) -> bool:
	return weight() + Items.weight(it) <= limit() + 0.01


func take(it: Dictionary) -> bool:
	if not room_for(it):
		return false
	Items.add(list, it)
	tell()
	return true


func drop(it: Dictionary) -> void:
	list.erase(it)
	tell()


func has(id: String) -> bool:
	return Items.has(list, id)


func use(id: String, n := 1) -> bool:
	var did := Items.use(list, id, n)
	if did:
		tell()
	return did


func key_for(car: String) -> bool:
	return list.any(func(it): return it.id == "car_key" and it.get("car", "") == car)


## The gas can with the most in it, or with the most room.
func can(full: bool) -> Dictionary:
	var best := {}
	for it: Dictionary in list:
		if it.id == "gas_can":
			var g: float = it.get("fuel", 0.0)
			if (g > 0.01 if full else g < Items.GALLONS - 0.01) and (best.is_empty() or (g > float(best.get("fuel", 0.0))) == full):
				best = it
	return best


## After the weight changed: strength and stamina want to know.
func tell() -> void:
	var st: Variant = player.get("stamina") if player != null else null
	if st != null and st.get("loads") is Dictionary:
		st.loads["tools"] = weight()
	changed.emit()
