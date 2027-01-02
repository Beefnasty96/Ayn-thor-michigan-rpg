extends SceneTree
## What clothes go through (clothes_care.gd, sewing.gd), to compare: care.bytes. Everything is thrown with one die that the test throws the same way.
func _init() -> void:
	var to := String(OS.get_cmdline_user_args()[0])
	var c := Wardrobe.catalog()
	var out := PackedFloat64Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4711
	var parts: Array = BodyHealth.PARTS.keys()
	var kinds := ["scratch", "cut", "bite", "glass", "deep", "bullet", "burn"]
	var cloths: Array = Sewing.CLOTH.keys()
	for n in 200:
		var woman := n % 2 == 1
		var wears := {}
		for slot: String in Wardrobe.SLOTS:
			var list := Wardrobe.pieces(slot, woman)
			if not list.is_empty() and dice.randf() < 0.6:
				wears[slot] = list[dice.randi() % list.size()].id
		if wears.is_empty():
			wears.top = Wardrobe.pieces("top", woman)[0].id
		var on := ClothesCare.worn(wears)
		var care := ClothesCare.new()
		for k in 40:
			var id: String = on[dice.randi() % on.size()]
			var part: String = parts[dice.randi() % parts.size()]
			var much := dice.randf()
			var level := int(dice.randi() % 11)
			match int(dice.randi() % 13):
				0: care.pass_time(wears, much * 4000.0, 1.0)
				1: care.pass_time(wears, much * 60.0, 1.0, true)
				2: care.soil(wears, much * 0.3)
				3: care.splash(wears, much * 0.3, level > 5)
				4: care.bleed(wears, part, much)
				5, 6: out.append(care.rip(wears, part, kinds[dice.randi() % kinds.size()], level > 5, dice).size())
				7: care.wash(id, level > 5, 1.0 if much > 0.5 else 0.4)
				8: care.shut(id, part, level, 0.85 + 0.3 * much)
				9: care.sew_on(id, part, cloths[dice.randi() % cloths.size()], level, much > 0.5, 1.0, level % 3)
				10: care.tape(id, part, level % 3)
				11:
					if care.peek(id).patch.has(part):
						care.take_off(id, part, false)
				12: care.hole(id, part)
		for id: String in on:
			var s := care.peek(id)
			out.append_array([s.dirt, s.blood, s.wet, care.holes(id), care.say(id).length(), 1.0 if care.needs_wash(id, false) else 0.0])
			for p: String in parts:
				out.append_array([care.through(id, p, true), care.through(id, p, false), care.warmth(id, p), care.say_part(id, p).length()])
		for p: String in parts:
			out.append_array([ClothesGuard.stops(wears, p, true, care), ClothesGuard.insulation(wears, p, care), care.filth(wears, p)])
		out.append_array([care.pounds(wears), ClothesGuard.insulation(wears, "", care), ClothesGuard.warm_to(wears, care)])
		var look := care.look("woman" if woman else "man", wears)
		out.append(look[1].size())
		for l: PackedVector4Array in look:
			for v: Vector4 in l:
				out.append_array([v.x, v.y, v.z, v.w])
	for n in 60:
		var o := Wardrobe.random_outfit("woman" if n % 2 == 1 else "man", dice)
		for slot: String in Wardrobe.SLOTS:
			out.append(c.items.find(Wardrobe.items[o[slot]]) if o.has(slot) else -1)
		out.append(c.hair.keys().find(o.get("hair", "")))
		out.append(c.hair_colors.keys().find(o.get("hair_color", "")))
	FileAccess.open(to.path_join("care.bytes"), FileAccess.WRITE).store_buffer(out.to_byte_array())
	print("GOLDEN care ok ", out.size(), " numbers")
	quit()
