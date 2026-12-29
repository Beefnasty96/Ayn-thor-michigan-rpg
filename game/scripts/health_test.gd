class_name HealthTest
extends Node
## Automated check of the player's body, breath and skills.
##   godot --headless --fixed-fps 60 -- --health=1        the rules, then the game with the Thor's buttons
##   godot --headless -- --health=rules                   only the rules (seconds)
##   godot --headless --fixed-fps 60 -- --health=walk --at=LON,LAT     sprints about there: does the ground itself hurt?
##   godot -- --health=views --shot=out.png               pictures: hurt, health page, treatments, skills, clothes, the end

var main: Node3D
var player: Player
var life: Survivor
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	life = main.survivor
	player.set_flying(false)
	if args.has("path"):
		await _wait(1.5)
		await _views(args.path)
	elif args.health == "walk":
		await _wait(1.5)
		await _sprint_about()
	else:
		_rules()
		_dangers()
		if args.health != "rules":
			await _wait(1.5)
			await _play()
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST health %s: %s" % ["ok" if ok else "FAILED", what])


func _press(b: JoyButton, hold := 0.05) -> void:
	_button(b, true)
	await _wait(hold)
	_button(b, false)
	await _wait(0.1)


func _button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _stick(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)


# ------------------------------------------------------------------ the rules

## A body of its own, with luck that is the same each time.
static func _body(seed_ := 1) -> BodyHealth:
	var b := BodyHealth.new()
	b.use_seed(seed_)
	return b


## Lets minutes go by; stops at death. Returns how many passed.
static func _pass(b: BodyHealth, minutes: float, until := Callable()) -> float:
	var t := 0.0
	while t < minutes and not b.dead:
		if until.is_valid() and until.call():
			break
		b.pass_time(1.0)
		t += 1.0 / 60.0
	return t


static func _middle(of: Array) -> float:
	of.sort()
	return of[of.size() / 2]


func _rules() -> void:
	var b := _body()
	var s := Skills.new()
	var breath := Stamina.new(s, b)
	var can := Abilities.new(s, b, breath)
	_say("%d parts, %d kinds of wounds, %d skills" % [b.parts.size(), BodyHealth.KINDS.size(), Skills.LIST.size()], b.parts.size() == 17 and b.health() == 100.0)
	var same := {"walk": can.walk(), "jump": can.jump(), "climb": can.climb(), "blow": can.blow("axe"), "swing": can.swing_rate("axe"), "dig": can.work_rate(), "pull": can.pull(),
		"aim": can.aim_rate(), "shake": can.shaking(), "reload": can.reload_rate()}
	_say("somebody new, unhurt and rested, moves as before: %s" % same, same.values().all(func(v): return is_equal_approx(v, 1.0)) and can.sprint() == 1.0)

	# One arm hurts: only what needs that arm suffers.
	b.hurt("forearm_l", 35.0, "deep")
	_say("a deep wound in the left forearm: that part %d, all of them %.0f, pain %d, bleeding %.1f %% a minute; blows %.2f, walking %.2f" % [
		b.parts.forearm_l.left, b.health(), b.pain(), b.bleeding(), can.blow("axe"), can.walk()],
		b.parts.forearm_l.left < 70.0 and b.parts.forearm_r.left == 100.0 and b.arm("l") < 0.8 and b.arm("r") == 1.0 and can.blow("axe") < 0.85 and can.walk() > 0.9)
	var names := func(id: String) -> Array: return b.treatments(id).map(func(t): return t[0])
	_say("it needs %s" % [names.call("forearm_l")], names.call("forearm_l") == ["clean", "stitch", "bandage"] and "stitch" in names.call("forearm_l") and b.treatments("forearm_r").is_empty())
	var flow := b.bleeding()
	b.treat("forearm_l", "bandage")
	_say("a bandage slows the bleeding from %.1f to %.2f; to clean and stitch it has to come off: %s" % [flow, b.bleeding(), b.todo("forearm_l")], b.bleeding() < flow * 0.1 and b.todo("forearm_l")[0][0] == "unwrap")
	for what: String in ["unwrap", "clean", "stitch", "bandage"]:
		b.treat("forearm_l", what)
	_say("cleaned, stitched and bandaged there is nothing left to do", b.todo("forearm_l").is_empty())
	b.hurt("hand_r", 0.0, "scratch")
	b.treat("hand_r", "bandage")
	var needs := b.todo("hand_r").map(func(t): return t[0])
	b.treat("hand_r", "redo")
	_say("bandaged without cleaning it needs %s, then nothing" % [needs], needs == ["redo"] and b.todo("hand_r").is_empty())

	# How long things take.
	var heal := func(part: String, kind: String, what: Array, care: bool) -> float:
		var times := []
		for n in 9:
			var one := _body(n)
			one.hurt(part, 0.0, kind)
			for t: String in what:
				one.treat(part, t)
			times.append(_pass(one, 400.0, func():
				if care and one.parts[part].dirty():
					one.treat(part, "redo")
				return one.parts[part].wounds.is_empty()) if not one.dead else 999.0)
		return _middle(times)
	var t := {"scratch": heal.call("hand_l", "scratch", ["clean", "bandage"], true), "cut": heal.call("hand_l", "cut", ["clean", "bandage"], true), "cut, left alone": heal.call("hand_l", "cut", [], false),
		"deep, stitched": heal.call("thigh_l", "deep", ["clean", "stitch", "bandage"], true), "bullet": heal.call("thigh_l", "bullet", ["pull", "clean", "stitch", "bandage"], true),
		"fracture, splint": heal.call("lower_leg_l", "fracture", ["splint"], false), "fracture": heal.call("lower_leg_l", "fracture", [], false), "bruise": heal.call("chest", "bruise", [], false)}
	_say("minutes to heal: %s" % [t.keys().map(func(k): return "%s %d" % [k, roundi(t[k])])], t.scratch > 5.0 and t.scratch < 16.0 and t["cut, left alone"] > t.cut * 1.6 and t["deep, stitched"] < 25.0
		and t.bullet < 28.0 and t["fracture, splint"] > 45.0 and t.fracture > t["fracture, splint"] * 2.0 and t.bruise < 10.0)
	var last := func(part: String, kind: String, what: Array) -> float:
		var times := []
		for n in 9:
			var one := _body(n)
			one.hurt(part, 0.0, kind)
			for w: String in what:
				one.treat(part, w)
			times.append(_pass(one, 60.0))
		return _middle(times)
	var d := {"cut arm": last.call("forearm_r", "cut", []), "deep leg": last.call("thigh_l", "deep", []), "deep leg, bandaged": last.call("thigh_l", "deep", ["bandage"]),
		"bullet in the belly": last.call("belly", "bullet", []), "cut neck": last.call("neck", "cut", []), "bite in the neck": last.call("neck", "bite", []), "bite in the neck, bandaged": last.call("neck", "bite", ["bandage"])}
	_say("minutes to live after one wound (60: it doesn't kill): %s" % [d.keys().map(func(k): return "%s %.1f" % [k, d[k]])], d["cut arm"] >= 60.0 and d["deep leg"] < 14.0 and d["deep leg, bandaged"] >= 30.0
		and d["bite in the neck"] < 3.0 and d["bite in the neck, bandaged"] >= 30.0)

	# Germs, and what helps against them.
	var ways := {"left alone": [], "bandaged dirty": ["bandage"], "cleaned": ["clean"], "cleaned and bandaged": ["clean", "bandage"], "a dirty rag": ["clean", "rag"]}
	var got := {}
	for way: String in ways:
		got[way] = 0
		for n in 200:
			var one := _body(n)
			one.hurt("hand_l", 0.0, "cut")
			for what: String in ways[way]:
				one.treat("hand_l", "bandage" if what == "rag" else what, 0.0 if what == "rag" else 1.0)
			_pass(one, 12.0, func():
				if way == "cleaned and bandaged" and one.parts.hand_l.dirty():
					one.treat("hand_l", "redo")
				return one.infected())
			got[way] += 0.5 if one.infected() else 0.0
	_say("percent of cuts infected within 12 minutes: %s" % [got], got["left alone"] > 35.0 and got["bandaged dirty"] > 30.0 and got["cleaned"] < got["left alone"] * 0.4 and got["cleaned and bandaged"] == 0.0 and got["a dirty rag"] > got["cleaned"])
	var sick := func(care: Callable) -> Array:
		var one := _body(3)
		one.hurt("hand_l", 0.0, "cut")
		one.parts.hand_l.wounds[0].germs = 0.05
		one.parts.hand_l.wounds[0].whole = 1000.0
		one.parts.hand_l.wounds[0].left = 1000.0
		var worst := [0, 100.0, 0.0]
		worst[2] = _pass(one, 90.0, func():
			worst[0] = maxi(worst[0], one.sickness())
			worst[1] = minf(worst[1], one.health())
			care.call(one)
			return not one.infected() and one.blood <= 0.0)
		return worst
	var alone: Array = sick.call(func(_one): return)
	var early: Array = sick.call(func(one):
		if one.parts.hand_l.wounds[0].germs > 0.2 and one.parts.hand_l.wounds[0].needs_cleaning():
			one.treat("hand_l", "clean"))
	var cared := [false]
	var late: Array = sick.call(func(one):
		cared[0] = cared[0] or one.blood > 0.5
		if cared[0]:
			if one.antibiotics <= 0.0:
				one.treat("", "antibiotics")
			for what: Array in one.todo("hand_l"):
				one.treat("hand_l", what[0]))
	_say("an infected cut left alone: sick to step %d of 4, health down to %d; cleaned early: step %d, over in %d minutes; antibiotics and care when already sick: step %d, over in %d minutes" % [alone[0], alone[1], early[0], early[2], late[0], late[2]],
		alone[0] == 4 and alone[1] < 55.0 and alone[1] > 5.0 and early[0] == 0 and early[2] < 15.0 and late[0] < 4 and late[2] < 60.0)

	# Spoiled food.
	var meals := {}
	for how: Array in [["fresh", 0.0, 1], ["a little off", 0.5, 1], ["rotten", 1.0, 1], ["three rotten ones", 1.0, 3]]:
		var one := _body(2)
		var up := [0]
		one.threw_up.connect(func(): up[0] += 1)
		for _k in how[2]:
			one.eat_spoiled(how[1])
		var out := [0, 100.0, 0.0, 0]
		_pass(one, 2.0)
		var soon := one.sickness()
		out[2] = 2.0 + _pass(one, 120.0, func():
			out[0] = maxi(out[0], one.sickness())
			out[1] = minf(out[1], one.health())
			return one.gut <= 0.0 and one.eaten <= 0.0)
		meals[how[0]] = [out[0], roundi(out[1]) if not one.dead else 0, roundi(out[2]), up[0], one.cause, soon]
	_say("food, [how sick of 4, health down to, minutes, threw up, died of]: %s" % [meals], meals.fresh[0] == 0 and meals["a little off"][0] in [1, 2] and meals.rotten[0] == 3 and meals.rotten[1] > 50 and meals.rotten[5] == 0 and meals.rotten[3] >= 1
		and meals["three rotten ones"][4] == "spoiled food")

	# The bite.
	var ends := []
	var turned := {"scratch": 0, "cut": 0, "bite": 0}
	for n in 300:
		var one := _body(n)
		for kind: String in turned:
			one.ill = -1.0
			turned[kind] += 1 if one.catch_illness(kind) else 0
		if n < 7:
			one.hurt("forearm_l", 0.0, "bite")
			one.treat("forearm_l", "clean")
			one.treat("forearm_l", "bandage")
			one.catch_illness("bite")
			var queasy := _pass(one, 300.0, func():
				if not one.todo("forearm_l").is_empty():
					one.treat("forearm_l", "redo")
				return one.ill >= 0.25)
			ends.append([queasy, queasy + _pass(one, 300.0), one.cause])
	_say("ill after 300 scratches %d, tears %d, bites %d; a bite: queasy after %d minutes, dead after %d (%s)" % [turned.scratch, turned.cut, turned.bite, ends[0][0], ends[0][1], ends[0][2]],
		turned.bite == 300 and absi(turned.cut - 75) < 25 and absi(turned.scratch - 21) < 15 and ends.all(func(e): return e[1] > 115.0 and e[1] < 185.0 and e[0] > 20.0))

	# Breath.
	var run := func(fitness: int, sprinting: int) -> Array:
		var sk := Skills.new()
		sk.points.fitness = Skills.sum_to("fitness", fitness)
		sk.points.sprinting = Skills.sum_to("sprinting", sprinting)
		var br := Stamina.new(sk, _body())
		var ab := Abilities.new(sk, br.health, br)
		br.loads = {"all": 21.0}
		var out := [0.0, 0.0, 0.0]
		while ab.can_sprint() and out[0] < 1000.0:
			br.spend(ab.sprint_cost() * 0.1)
			out[0] += 0.1
			out[2] += 0.1 * Player.SPRINT_SPEED * ab.sprint()
		while br.left < 99.0 and out[1] < 1000.0:
			br.rest(Stamina.STAND, 0.1)
			out[1] += 0.1
		return out
	var usual: Array = run.call(5, 0)
	var weak: Array = run.call(0, 0)
	var strong: Array = run.call(10, 10)
	_say("sprints %d s (%d m) and rests %d s; with fitness 0 %d s and %d s, with all the best %d s (%d m) and %d s" % [usual[0], usual[2], usual[1], weak[0], weak[1], strong[0], strong[2], strong[1]],
		usual[0] > 45.0 and usual[0] < 75.0 and weak[0] < usual[0] * 0.75 and strong[0] > usual[0] * 1.8 and usual[1] < 120.0)
	breath = Stamina.new(s, _body())
	can = Abilities.new(s, breath.health, breath)
	var swings := 0
	while can.blow("axe") > 0.5:
		breath.spend(2.2)
		swings += 1
	_say("after %d swings of the axe the blows are half as hard; resting half a minute brings back %d points" % [swings, _rested(breath, 30.0)], swings > 15 and swings < 40)
	breath.loads = {"a": 60.0}
	_say("60 lb: %s, walking %.2f, sprinting %s" % [Stamina.LOADS[breath.burden() - 1][1], can.walk(), can.can_sprint()], breath.burden() == 2 and can.walk() < 0.8)
	s.points.strength = Skills.sum_to("strength", 9)
	_say("with strength 9 the same is no trouble, and blows are %.2f as hard" % (0.75 + 0.05 * s.level("strength")), breath.burden() == 0 and s.level("strength") == 9)

	# Skills.
	var rose := []
	s = Skills.new()
	s.rose.connect(func(id: String, level: int): rose.append([id, level]))
	s.gain("axe", 74.0)
	var before := s.level("axe")
	s.gain("axe", 1.0)
	s.gain("axe", 160.0)
	_say("axe: %d points make level %d, 235 make %d and %s on the way" % [74, before, s.level("axe"), s.progress("axe")], before == 0 and s.level("axe") == 2 and rose == [["axe", 1], ["axe", 2]] and s.progress("axe")[0] == 10.0)
	s.gain("mechanics", 1e9)
	_say("nobody gets above 10", s.level("mechanics") == 10 and s.level("nonsense") == 0)

	# Kept on the disk as text.
	b = _body(5)
	b.hurt("foot_l", 0.0, "glass")
	b.treat("foot_l", "bandage")
	b.hurt("chest", 0.0, "fracture")
	b.catch_illness("bite")
	_pass(b, 3.0)
	var copy := _body()
	copy.restore(JSON.parse_string(JSON.stringify(b.save())))
	_say("saved and loaded: health %.2f and %.2f" % [b.health(), copy.health()], absf(b.health() - copy.health()) < 0.01 and copy.parts.foot_l.bandaged and copy.parts.foot_l.wounds[0].lodged and is_equal_approx(copy.ill, b.ill)
		and absf(copy.pain() - b.pain()) < 0.01)
	copy.restore(JSON.parse_string('{"parts": {"nose": {}, "head": {"wounds": [{"kind": "curse"}]}}}'))
	_say("nonsense in the file does no harm", copy.health() == 100.0)


static func _rested(b: Stamina, seconds: float) -> float:
	var was := b.left
	for _k in int(seconds * 10.0):
		b.rest(Stamina.STAND, 0.1)
	return b.left - was


## Falls, crashes, zombies and clothes, many times over.
func _dangers() -> void:
	var says := []
	var share := {}
	for high: float in [1.5, 3.0, 4.0, 6.0, 8.0, 10.0]:
		var dead := 0
		var broken := 0
		var left := 0.0
		for n in 200:
			var one := _body(n)
			one.fall(high)
			dead += 1 if one.dead else 0
			broken += 1 if one.has("fracture") else 0
			left += one.health() / 200.0
		share[high] = [dead / 2.0, broken / 2.0, left]
		says.append("%.1f m: %d %% dead, %d %% broken bones, health %d" % [high, share[high][0], share[high][1], left])
	_say("falls: %s" % "; ".join(says), share[1.5][2] == 100.0 and share[3.0][0] == 0.0 and share[4.0][0] == 0.0 and share[6.0][0] < 25.0 and share[6.0][1] > 60.0 and share[8.0][0] > 25.0 and share[10.0][0] > 85.0)
	says = []
	for speed: float in [6.0, 10.0, 15.0, 20.0, 27.0]:
		for belted: bool in [false, true]:
			var dead := 0
			var left := 0.0
			for n in 200:
				var one := _body(n)
				one.crash(speed, belted)
				dead += 1 if one.dead else 0
				left += one.health() / 200.0
			share[[speed, belted]] = [dead / 2.0, left]
			says.append("%d mph%s: %d %% dead, health %d" % [speed * 2.237, " belted" if belted else "", dead / 2.0, left])
	_say("crashes: %s" % "; ".join(says), share[[6.0, false]][1] == 100.0 and share[[10.0, false]][0] == 0.0 and share[[15.0, false]][0] < 20.0 and share[[27.0, false]][0] > 50.0 and share[[27.0, true]][0] < 20.0)

	var parts := {}
	for t in ClothesGuard.parts_of_body():
		parts[t] = parts.get(t, 0) + 1
	_say("all parts are on the model: %s" % [parts], parts.size() == 17 and parts.values().all(func(n): return n > 8))
	var guard := func(outfit: Dictionary) -> String:
		return ", ".join(["neck", "chest", "upper_arm_l", "forearm_l", "hand_l", "thigh_l", "lower_leg_l", "foot_l"].map(func(p): return "%s %d" % [p, roundi(100.0 * ClothesGuard.stops(outfit, p, true))]))
	var bare := ClothesGuard.stops({}, "chest", false)
	var start: Dictionary = Wardrobe.START.man
	says = ["nothing: %d" % bare, "to start with: " + guard.call(start)]
	var find := func(shape: String) -> String:
		return Wardrobe.catalog().items.filter(func(i): return i.shape == shape)[0].id
	for more: Array in [["outer", "jacket"], ["outer", "puffer"], ["hands", "gloves"]]:
		if Wardrobe.items.values().any(func(i): return i.shape == more[1]):
			var o := start.duplicate()
			o[more[0]] = find.call(more[1])
			says.append("and %s: %s" % [o[more[0]], guard.call(o)])
	var warm := start.duplicate()
	warm.outer = find.call("jacket")
	_say("percent of bites that clothes stop: %s" % "; ".join(says), bare == 0.0 and ClothesGuard.stops(warm, "forearm_l", true) > ClothesGuard.stops(start, "forearm_l", true) + 0.1 and ClothesGuard.stops(start, "head", true) < 0.05
		and ClothesGuard.stops(start, "thigh_l", true) > 0.1 and ClothesGuard.stops(start, "thigh_l", false) > ClothesGuard.stops(start, "thigh_l", true) and ClothesGuard.stops(warm, "chest", true) < 0.85)


# ------------------------------------------------------------------ the game

func _ready_again() -> void:
	player.health.begin()
	player.stamina.left = 100.0
	player.stamina.winded = false
	life.grabs.wait = 1e9


## Turns to where there is most room to walk.
func _face_open() -> void:
	var from := player.global_position + Vector3.UP * 0.8
	var best := 0.0
	for k in 24:
		var way := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24.0)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 40.0, 1 | FenceKit.OPEN_LAYER, [player.get_rid()]))
		var far := 40.0 if hit.is_empty() else from.distance_to(hit.position)
		if far > best:
			best = far
			player.rotation.y = k * TAU / 24.0


## How fast they get along with the stick pushed forward, m/s. They end where they began.
func _pace(sprint: bool, seconds := 0.7) -> float:
	var from := player.global_position
	_face_open()
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	if sprint:
		_button(JOY_BUTTON_LEFT_STICK, true)
	await _wait(0.6)
	var fast := 0.0
	var steps := int(seconds * 10.0)
	for _k in steps:
		await _wait(0.1)
		fast = maxf(fast, Vector2(player.velocity.x, player.velocity.z).length())
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	_button(JOY_BUTTON_LEFT_STICK, false)
	await _wait(0.4)
	player.global_position = from
	await _wait(0.1)
	return fast


func _play() -> void:
	life.file = "user://health_test.json"
	var h := player.health
	_ready_again()
	life.grabs.use_seed(3)
	var home := player.global_position

	# Walking and sprinting.
	var walk: float = await _pace(false)
	var was := player.stamina.left
	var taught: float = player.skills.points.sprinting
	var sprint: float = await _pace(true)
	_say("walks %.1f m/s, sprints %.1f, which costs %.1f points of breath and teaches %.1f" % [walk, sprint, was - player.stamina.left, player.skills.points.sprinting - taught],
		absf(walk - 4.5) < 0.15 and absf(sprint - 8.0) < 0.3 and player.stamina.left < was - 1.0 and player.skills.points.sprinting > taught)
	player.global_position = home
	h.hurt("lower_leg_r", 0.0, "fracture")
	var lame: float = await _pace(true)
	_say("with a broken leg %.1f m/s, also when trying to sprint" % lame, lame < 2.6 and lame > 0.7)
	h.treat("lower_leg_r", "splint")
	var better: float = await _pace(false)
	_say("with a splint %.1f m/s" % better, better > lame * 1.15)
	_ready_again()
	player.stamina.left = 24.0
	player.stamina.winded = true
	var tired: float = await _pace(true)
	_say("out of breath: no sprint, %.1f m/s" % tired, tired < 4.6)
	player.global_position = home

	# The screen, with a cut arm and a broken foot.
	_ready_again()
	h.hurt("forearm_l", 20.0, "cut")
	h.hurt("foot_r", 0.0, "fracture")
	for id: String in ["antiseptic_wipe", "bandage", "splint", "painkillers"]:
		main.carry.take(Items.make(id))
	await _wait(0.4)
	var signs: Array = life.hud._signs.keys().filter(func(k): return life.hud._signs[k].line.visible)
	_say("warnings on the screen: %s" % [signs], "blood" in signs and "pain" in signs and life.hud._signs.germs.text.text == "Dirty wound")
	var screen := life.screen
	await _press(JOY_BUTTON_START)
	var list: Array = screen.health_page._rows.duplicate()
	_say("START opens the health page: %s" % [list], screen.is_open() and screen.page == CharacterScreen.HEALTH and list[0] == "forearm_l" and "foot_r" in list and "pills" in list and player.process_mode == Node.PROCESS_MODE_DISABLED)
	await _press(JOY_BUTTON_A)
	_say("A on it: %s" % [screen.health_page._choices.map(func(c): return c[1])], screen.health_page.choosing == "forearm_l" and screen.health_page._choices.map(func(c): return [c[0], c[3]]) == [["clean", true], ["stitch", false], ["bandage", true]])
	was = player.skills.points.first_aid
	await _press(JOY_BUTTON_A)
	var busy: bool = not screen.health_page.doing.is_empty() and h.parts.forearm_l.wounds[0].dirt > 0.5
	await _wait(2.6)
	_say("A cleans it, which takes its time; the bandage is next", busy and h.parts.forearm_l.wounds[0].dirt == 0.0 and not h.parts.forearm_l.bandaged and screen.health_page._choices[screen.health_page.choice][0] == "bandage")
	await _press(JOY_BUTTON_A)
	await _wait(3.2)
	_say("A puts it on; both teach first aid", h.parts.forearm_l.bandaged and h.bleeding() < 0.5 and player.skills.points.first_aid > was + 5.0)
	_say("the next one is %s" % screen.health_page._rows[screen.health_page.picked], screen.health_page.choosing == "" and screen.health_page._rows[screen.health_page.picked] == "foot_r")
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_A)
	await _wait(1.0)
	await _press(JOY_BUTTON_B)
	var stopped: bool = not h.parts.foot_r.wounds[0].splinted and screen.health_page.choosing == "foot_r" and screen.health_page.doing.is_empty()
	await _press(JOY_BUTTON_A)
	await _wait(6.4)
	_say("B stops in the middle, A starts again: the foot is splinted", stopped and h.parts.foot_r.wounds[0].splinted)
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_DPAD_DOWN)
	var before := h.pain()
	_say("down: %s" % screen.health_page._rows[screen.health_page.picked], screen.health_page._rows[screen.health_page.picked] == "pills")
	await _press(JOY_BUTTON_A)
	await _wait(1.5)
	_say("painkillers: pain %d instead of %d" % [h.pain(), before], h.pain() < before - 15.0)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var skills_open: bool = screen.page == CharacterScreen.SKILLS and screen.skills_page.visible and not screen.health_page.visible
	await _press(JOY_BUTTON_DPAD_DOWN)
	_say("R1 turns to the skills, down goes to the next", skills_open and screen.skills_page.picked == 1)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var things: bool = screen.page == CharacterScreen.THINGS and not screen.skills_page.visible
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	things = things and screen.page == CharacterScreen.GUNS and screen.guns_page.visible and not screen.things_page.visible
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var dressed: bool = main.wardrobe.is_open() and get_viewport().get_camera_3d() == main.wardrobe._camera
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var sliders: bool = screen.page == CharacterScreen.PERFORMANCE and screen.performance_page.visible
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_say("then to the things, the guns, the clothes, the performance settings, then to health again", things and dressed and sliders and not main.wardrobe.is_open() and screen.page == CharacterScreen.HEALTH and get_viewport().get_camera_3d() == player.camera and player.process_mode == Node.PROCESS_MODE_DISABLED)
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	_say("B closes it and the player moves again", not screen.is_open() and player.process_mode == Node.PROCESS_MODE_INHERIT)
	await _press(JOY_BUTTON_START)
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await _press(JOY_BUTTON_START)
	await _wait(0.2)
	_say("START also closes it on the clothes", not screen.is_open() and not main.wardrobe.is_open() and player.process_mode == Node.PROCESS_MODE_INHERIT and get_viewport().get_camera_3d() == player.camera)

	# Falling.
	_ready_again()
	var hits := []
	h.hurt_now.connect(func(part: String, kind: String, much: float): hits.append([part, kind, roundi(much)]))
	await _drop(1.2)
	var low := hits.size()
	await _drop(4.5)
	_say("a fall from 1.2 m does nothing, one from 4.5 m: %s" % [hits], low == 0 and hits.size() >= 4 and hits.all(func(x): return "leg" in x[0] or "foot" in x[0] or "thigh" in x[0]))
	_ready_again()
	hits.clear()
	player.set_flying(true)
	player.global_position = home + Vector3.UP * 12.0
	player.set_flying(false)
	await _wait(2.0)
	_say("leaving the flying mode high up doesn't hurt", hits.is_empty() and player.is_on_floor())
	player.global_position = home

	# Glass.
	_ready_again()
	for _k in 12:
		main.entry.cut_by_glass.emit()
	_say("12 times through broken glass: %s" % [hits], hits.size() >= 5 and hits.all(func(x): return x[1] in ["cut", "glass", "scratch"]))

	# The ATV into a wall.
	_ready_again()
	hits.clear()
	await _crash()
	_say("the ATV into a wall: %s" % [hits], hits.size() >= 1)
	await _press(JOY_BUTTON_START)
	var riding: bool = screen.is_open() and player.vehicle != null and player.process_mode == Node.PROCESS_MODE_INHERIT
	screen.turn_to(CharacterScreen.GUNS)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(0.5)
	_stick(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_say("START on the ATV: after the guns come the settings, no clothes, and it doesn't drive off (%.1f m/s)" % player.vehicle.speed, riding and screen.page == CharacterScreen.PERFORMANCE and absf(player.vehicle.speed) < 0.3)
	await _press(JOY_BUTTON_START)
	_say("then it does again", not screen.is_open() and not player.hands_off and player.vehicle != null)
	if player.vehicle != null:
		player.get_off()
	await _wait(0.3)

	# A zombie within reach.
	_ready_again()
	hits.clear()
	player.global_position = home
	player.velocity = Vector3.ZERO
	await _wait(0.3)
	var tries := []
	life.grabs.tried.connect(func(_z: ZombieShow, part: String, kind: String): tries.append([part, kind]))
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(main.streamer, "zombie_man")
	z.stand(home + player.global_basis.z * -2.6 + Vector3.UP * 0.2, player.rotation.y)
	life.grabs.wait = 0.0
	await _wait(4.0)
	var far_off := tries.size()
	z.stand(home + player.global_basis.z * -1.0 + Vector3.UP * 0.2, player.rotation.y)
	await _wait(0.5)
	var at_it := z.lunging()
	await _wait(17.0)
	_say("a zombie 2.6 m away: %d times; 1 m away: %s" % [far_off, tries], far_off == 0 and at_it and tries.size() >= 3 and tries.any(func(x): return x[1] != ""))
	_say("which hurt: %s, health %.0f" % [hits, h.health()], hits.size() >= 1 and h.health() < 99.0)

	# It dies by the axe, and that teaches.
	life.grabs.wait = 1e9
	was = player.skills.points.axe
	taught = player.skills.points.strength
	while not player.axe.out:
		await _press(JOY_BUTTON_DPAD_RIGHT)
	player.stamina.left = 100.0
	player.health.begin()
	player.look_at_from_position(home, Vector3(z.global_position.x, home.y, z.global_position.z))
	player.set_look(player.rotation.y, -0.05)
	for _k in 14:
		if z.dead:
			break
		_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _wait(0.1)
		_stick(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _wait(0.9)
	_say("the axe: %d kills, %.0f points for the axe, %.0f for strength, breath %.0f" % [life.kills, player.skills.points.axe - was, player.skills.points.strength - taught, player.stamina.left],
		life.kills == 1 and player.skills.points.axe >= was + 6.0 and player.skills.points.strength > taught and player.stamina.left < 99.5)
	was = player.skills.points.axe
	player.axe.swing("axe_chop")
	await _wait(1.2)
	_say("the dead teach nothing", player.skills.points.axe == was)

	# A crowd costs little while nobody is close.
	life.grabs.wait = 0.0
	main.horde.add(300)
	await _wait(4.0)
	var spent := Time.get_ticks_usec()
	for _k in 200:
		life.grabs._physics_process(1.0 / 60.0)
	spent = Time.get_ticks_usec() - spent
	_say("with %d zombies around, looking for the player takes %.3f ms a step" % [life.grabs._all.size(), spent / 200000.0], spent < 200 * 1000 and life.grabs._all.size() > 100)
	main.horde.clear()
	await _wait(0.5)
	life.grabs.wait = 1e9

	# Kept, and started over.
	h.hurt("hand_l", 0.0, "scratch")
	life.lived = 754.0
	life.save()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(life.file))
	player.skills.begin()
	h.begin()
	life.lived = 0.0
	life.restore()
	_say("saved and loaded: %s, %d kills, axe %.0f, hand %.0f" % [Survivor.say_time(life.lived), life.kills, player.skills.points.axe, h.parts.hand_l.left], kept.version == 1 and life.lived == 754.0 and player.skills.points.axe == was and h.parts.hand_l.left < 99.0)

	# The end.
	life.keeps = true
	h.catch_illness("bite")
	h.hurt("neck", 200.0, "bite", "a zombie")
	await _wait(0.5)
	_say("they die: %s" % h.cause, h.dead and life.end.is_open() and player.process_mode == Node.PROCESS_MODE_DISABLED and not FileAccess.file_exists(life.file))
	await _press(JOY_BUTTON_A)
	_say("A does nothing before it can be read", life.end.is_open())
	await _wait(3.0)
	_say(life.end._cause.text + " / " + life.end._numbers.text, "zombie" in life.end._cause.text and "12 min" in life.end._numbers.text and "1 zombie" in life.end._numbers.text)
	var died_at := player.global_position
	var there := get_tree().get_nodes_in_group("zombies").size()
	await _press(JOY_BUTTON_A)
	await _wait(0.5)
	var up: Array = get_tree().get_nodes_in_group("zombies").filter(func(o): return o.global_position.distance_to(died_at) < 1.0)
	_say("a new survivor %.0f m away, unhurt, skills from the start; the last one is a zombie in the same clothes" % player.global_position.distance_to(died_at),
		not h.dead and h.health() == 100.0 and player.skills.points.axe == 0.0 and life.kills == 0 and player.process_mode == Node.PROCESS_MODE_INHERIT and up.size() == 1 and get_tree().get_nodes_in_group("zombies").size() == there + 1
		and up[0].actor.outfit.get("top", "") == player.body.outfit.get("top", "?") and absf(player.camera.rotation.z) < 0.01 and player.is_on_floor())
	life.keeps = false
	walk = await _pace(false)
	_say("and walks %.1f m/s" % walk, absf(walk - 4.5) < 0.2)
	if FileAccess.file_exists(life.file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(life.file))


## Nobody gets hurt by running over hills and curbs, only by what is a fall.
func _sprint_about() -> void:
	_ready_again()
	player.stamina.endless = true
	var world: WorldStreamer = main.streamer
	var home := world.to_world(player.global_position)
	var hits := []
	player.landed.connect(func(fast: float): hits.append("%.1f m/s at %s" % [fast, main.catalog.world_to_lonlat(main.streamer.to_world(player.global_position))]))
	var ups := []
	for k in 8:
		player.global_position = world.to_scene(home, float(world.surface_at(home, INF)[0]) + 0.1)
		player.velocity = Vector3.ZERO
		player.rotation.y = k * TAU / 8.0
		player.auto_move = Vector2(0, -1)
		Input.action_press("sprint")
		var high := player.global_position.y
		var low := high
		for _s in 100:
			await _wait(0.1)
			high = maxf(high, player.global_position.y)
			low = minf(low, player.global_position.y)
		ups.append("%d" % roundi(high - low))
	player.auto_move = Vector2.ZERO
	Input.action_release("sprint")
	_say("sprinted 10 s in 8 directions over heights of %s m; health %.0f, hard landings: %s" % [", ".join(ups), player.health.health(), hits], player.health.health() == 100.0)


## Lets the player fall from so high, in the open.
func _drop(meters: float) -> void:
	var from := player.global_position
	player.velocity = Vector3.ZERO
	player.global_position = from + Vector3.UP * meters
	await _wait(1.6)


func _crash() -> void:
	if main.atv == null:
		main.bring_atv()
	var atv: Vehicle = main.atv
	if atv == null:
		_say("no room for the ATV here", false)
		return
	player.get_on(atv)
	await _wait(0.5)
	var ahead := -atv.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(12, 8, 1)
	wall.add_child(shape)
	main.add_child(wall)
	wall.global_position = atv.global_position + ahead * 7.0
	wall.look_at(atv.global_position * Vector3(1, 0, 1) + Vector3.UP * wall.global_position.y)
	atv.linear_velocity = ahead * 15.0
	await _wait(1.0)
	wall.queue_free()


# ------------------------------------------------------------------ pictures

func _snap(path: String, name_: String) -> void:
	for _k in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name_))
	print("Saved ", name_)


func _views(path: String) -> void:
	main.hud.visible = false
	var h := player.health
	life.grabs.wait = 1e9
	player.rotation.y += PI
	if main.atv != null:
		main.atv.visible = false
	var z := ZombieShow.new()
	main.add_child(z)
	z.setup(main.streamer, "zombie_man")
	z.stand(player.global_position + player.global_basis * Vector3(-0.25, 0.2, -1.05), player.rotation.y + PI)
	await _wait(0.5)
	z.lunge(player.global_position)
	await _wait(0.45)
	h.use_seed(9)
	h.hurt("forearm_l", 9.0, "scratch", "a zombie")
	await _snap(path, "grab")
	z.free()
	h.begin()
	life.hud.fresh()
	life.kills = 23
	life.lived = 7440.0
	player.skills.gain("axe", 340.0)
	player.skills.gain("aiming", 130.0)
	player.skills.gain("sprinting", 60.0)
	player.skills.gain("first_aid", 95.0)
	player.skills.gain("nimble", 20.0)
	player.skills.gain("reloading", 210.0)
	player.skills.gain("strength", 9000.0)
	h.use_seed(4)
	h.hurt("forearm_l", 24.0, "cut", "a zombie")
	h.hurt("hand_l", 9.0, "scratch", "a zombie")
	h.hurt("lower_leg_r", 0.0, "fracture")
	h.hurt("lower_leg_r", 22.0, "bruise")
	h.hurt("thigh_l", 0.0, "glass")
	h.hurt("chest", 16.0, "bruise")
	h.hurt("upper_arm_r", 0.0, "bite", "a zombie")
	h.treat("upper_arm_r", "clean")
	h.treat("upper_arm_r", "bandage")
	h.parts.hand_l.wounds[0].germs = 0.3
	player.stamina.left = 41.0
	await _wait(0.8)
	await _snap(path, "hud")
	life.screen.open()
	await _snap(path, "health")
	h.treat("lower_leg_r", "splint")
	life.screen.health_page.choosing = "thigh_l"
	life.screen.health_page.paint()
	await _snap(path, "treat")
	life.screen.turn_to(CharacterScreen.SKILLS)
	life.screen.skills_page.picked = 4
	life.screen.skills_page.paint()
	await _snap(path, "skills")
	life.screen.turn_to(CharacterScreen.CLOTHES)
	await _snap(path, "clothes")
	life.screen.close()
	player.set_third_person(true)
	player.set_look(player.rotation.y, -0.1)
	await _wait(0.6)
	await _snap(path, "third")
	player.set_third_person(false)
	h.lost = 30.0
	await _wait(0.6)
	await _snap(path, "low")
	h.hurt("neck", 200.0, "bite", "a zombie")
	await _wait(4.0)
	await _snap(path, "end")
