extends SceneTree
## What the clothes do for the body, for Resources/clothes.json: every piece with its numbers, and which parts each shape is over. And clothes.bytes, to compare.
func _init() -> void:
	var c := Wardrobe.catalog()
	var items := {}
	for i: Dictionary in c.items:
		items[i.id] = {"name": i.name, "slot": i.slot, "shape": i.shape, "bite": i.bite, "scratch": i.scratch, "r": i.r, "lb": i.lb, "made": i.get("made", ""), "sex": i.sex}
	var over := {}
	for s: String in c.shapes:
		over[s] = c.shapes[s].get("over", {})
	var spots := {}
	for kind: String in ["man", "woman"]:
		spots[kind] = {}
		for part: String in BodyHealth.PARTS:
			var at := BodyFigure.spot(kind, part)
			spots[kind][part] = [at.x, at.y, at.z]
	var to := String(OS.get_cmdline_user_args()[0])
	FileAccess.open(to.path_join("clothes.json"), FileAccess.WRITE).store_string(JSON.stringify({"start": Wardrobe.START, "slots": Wardrobe.SLOTS, "items": items, "over": over, "spots": spots}, "", false, true))
	var out := PackedFloat64Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = 99
	for n in 300:
		var wears := {}
		for slot: String in Wardrobe.SLOTS:
			var list := Wardrobe.pieces(slot, false)
			if not list.is_empty() and dice.randf() < 0.6:
				wears[slot] = list[dice.randi() % list.size()].id
				out.append(c.items.find(Wardrobe.items[wears[slot]]))
			else:
				out.append(-1)
		for part: String in BodyHealth.PARTS:
			out.append(ClothesGuard.stops(wears, part, true))
			out.append(ClothesGuard.stops(wears, part, false))
		out.append(ClothesGuard.insulation(wears))
		out.append(Wardrobe.pounds(wears))
	FileAccess.open(to.path_join("clothes.bytes"), FileAccess.WRITE).store_buffer(out.to_byte_array())
	print("GOLDEN clothes ok ", items.size(), " pieces, ", over.size(), " shapes")
	quit()
