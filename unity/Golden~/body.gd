extends SceneTree
## The body (body_health.gd), breath, hunger, skills and what follows from them (abilities.gd), for the Unity game to do the same: body.bytes.
## 60 lives of 400 things that happen, drawn by dice. For each: what (number), up to 4 numbers that belong to it, then 30 numbers of how they are.

const PARTS := ["head", "neck", "chest", "belly", "groin", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "lower_leg_l", "lower_leg_r", "foot_l", "foot_r"]
const KINDS := ["bullet", "deep", "glass", "bite", "cut", "burn", "fracture", "scratch", "bruise"]
const DO := ["bandage", "rag", "unwrap", "clean", "rinse", "redo", "stitch", "pull", "splint", "unsplint", "pills", "antibiotics", "sleep"]

func _init() -> void:
	var out := PackedFloat64Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4711
	var ends := {}
	for life in 60:
		var health := BodyHealth.new()
		health.use_seed(1000 + life)
		var skills := Skills.new()
		var stamina := Stamina.new(skills, health)
		var able := Abilities.new(skills, health, stamina)
		var food := stamina.food
		food.woman = life % 2 == 1
		for n in 400:
			var what := dice.randi_range(0, 17)
			var a := [dice.randi_range(0, 16), dice.randi_range(0, 12), dice.randf(), dice.randf()]
			var k := 0.0
			match what:
				0: health.hurt(PARTS[a[0]], a[2] * 20.0 if a[3] < 0.5 else 0.0, KINDS[a[1] % 9], "a zombie" if a[3] < 0.3 else "") if life % 3 > 0 or a[3] < 0.3 else health.pass_time(a[2] * 10.0)
				1, 2, 3, 4, 5: health.pass_time(0.25 + a[2] * 90.0)
				6, 7, 8: k = health.treat(PARTS[a[0]], DO[a[1]], [0.3, 0.6, 1.0, 1.25][int(a[2] * 4.0)])
				9: k = health.treat(health.hurt_parts()[0].id, DO[a[1]], 1.0) if not health.hurt_parts().is_empty() else 0.0
				10: health.eat_spoiled(a[2]) if a[3] < 0.3 else food.eat(a[2] * 700.0, a[3])
				11: health.fall(1.0 + a[2] * (4.0 if a[3] < 0.9 else 9.0)) if a[3] > 0.7 else health.tire(PARTS[a[0]], a[2] * 30.0)
				12: health.crash(a[2] * 15.0, a[1] % 2 == 0) if a[3] > 0.8 else skills.gain(Skills.LIST.keys()[a[1]], a[2] * 800.0)
				13: k = float(health.catch_illness(["scratch", "cut", "bite"][a[1] % 3])) if a[3] > 0.8 else 0.0
				14: stamina.spend(a[2] * 40.0)
				15: stamina.rest([0.95, 0.38, 1.25][a[1] % 3], a[2] * 20.0)
				16:
					food.pass_time(a[2] * 7200.0, [0.95, 1.6, 4.3, 6.5][a[1] % 4], stamina.carried(), stamina.spent)
					stamina.spent = 0.0
					health.starving = food.takes()
					health.heals = food.heals()
				17:
					stamina.loads["x"] = a[2] * 120.0
					if a[3] > 0.9:
						skills.learn(Skills.LIST.keys()[a[1]], a[2] * 2.0)
			health.skill = skills.level("first_aid")
			out.append_array([what, a[0], a[1], a[2], a[3], k, health.health(), health.pain(), health.bleeding(), health.lost, health.blood, health.gut, health.ill, health.sickness(), health.soiled(), health.strain(),
				float(health.dead), health.use_of(PARTS[a[0]]), health.parts[PARTS[a[0]]].left, health.hurt_parts().size(), health.todo(PARTS[a[0]]).size(), health.treatments(PARTS[a[0]]).size(),
				stamina.left, stamina.step(), stamina.burden(), stamina.carry_limit(), food.fuel, food.bmi, food.step(), able.walk(), able.sprint(), able.jump(), able.climb(), able.blow("axe"), able.shaking(), able.strain("axe"), able.treat_rate(), able.pull()])
			if health.dead:
				break
		ends[health.cause] = int(ends.get(health.cause, 0)) + 1
	var f := FileAccess.open(String(OS.get_cmdline_user_args()[0]).path_join("body.bytes"), FileAccess.WRITE)
	f.store_buffer(out.to_byte_array().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print(out.size() / 38, " steps; ", ends)
	print("GOLDEN body ok")
	quit()
