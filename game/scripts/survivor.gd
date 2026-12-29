class_name Survivor
extends Node
## The life of the player: lets time work on the body, breath come and go, and gives experience for what they do. Brings
## in what hurts (zombies, falls, glass) and what uses up calories, keeps it all on the disk, and starts over with somebody new when they die.
## The rules themselves are in BodyHealth, Stamina, Nourishment, Skills and Abilities.

const FILE := "user://survivor.json"
const KEEP_EVERY := 30.0             ## seconds
const BEAT := 0.25                   ## seconds: how often the body moves on
const WORN := 0.3                    ## clothes on the body count for so much of their weight, as in Project Zomboid
const GRACE := 8.0                   ## seconds in which zombies leave a new survivor alone
const NEAR := 26.0                   ## meters from where the last one died the new one starts, if there is room
## Where glass in a window frame catches somebody who climbs through, and how often.
const GLASS := {"hand_l": 3, "hand_r": 3, "forearm_l": 2, "forearm_r": 2, "thigh_l": 2, "thigh_r": 2, "lower_leg_l": 2, "lower_leg_r": 2, "foot_l": 1, "foot_r": 1, "belly": 1}
const HIT := 3.0                     ## experience for a blow that lands on a zombie, ...
const KILL := 3.0                    ## ... and more for one that ends it or takes a limb off
const SHOT := 2.7                    ## for a hit with a gun, up to level 5, then 1
const SHOT_KILL := 2.0

const WORMS := 0.16                  ## how often there are worms in a shovelful
const DIGGING := 0.006               ## how much dirtier a shovelful makes the clothes, ...
const FALLING := 0.10                ## ... a bad fall ...
const GRABBED := 0.015               ## ... and the hands of a zombie
const SPLASHES := 0.018              ## blood that a blow at close quarters leaves on them
const SOAKS := 0.09                  ## what a percent of their own blood does to the clothes over the wound

const THRILL := 20.0                 ## seconds in which nobody is bored after a blow or a shot that hit
const EXCITES := [1.0, 3.0]          ## boredom less for a hit, and for one that ends it
const DEPRESSES := 0.08              ## sadness for each point of damage a wound does, at most 4

const STAINS := {"scratch": 0.022, "cut": 0.040, "deep": 0.055, "bite": 0.055, "bullet": 0.055, "glass": 0.045, "burn": 0.050}       ## meters, on the skin and clothes

signal began                         ## a new survivor

var main: Node
var player: Player
var grabs: ZombieGrabs
var hud: SurvivorHud
var screen: CharacterScreen
var end: DeathScreen
var sleeper: Sleeper
var eater: Eater
var mender: Mender
var reader: BookReader
var maps: MapReader
var lived := 0.0                     ## seconds
var kills := 0
var live := true                     ## things hurt and teach (not in tests of other things)
var keeps := true                    ## on the disk
var file := FILE
var _beat := 0.0
var _since := 0.0
var _worked := 0.0                   ## what they did since the last beat, times seconds: see Nourishment.STAND
var _weighed := ""                   ## what was last said about their weight
var _turned := {}                    ## what the dead one wore and where, if the illness was in them
var _thrill := 0.0
var _was_third := false
var _shown := ""                     ## how the clothes look that are drawn
var _marked: Character               ## the body whose wounds are drawn as they are now
var _rng := RandomNumberGenerator.new()


## `live_`: the player can be hurt. `keeps_`: their state is loaded and saved.
func setup(main_: Node, live_: bool, keeps_: bool) -> void:
	main = main_
	player = main.player
	live = live_
	keeps = keeps_
	_rng.randomize()
	if not live:
		player.health.safe = true
		player.stamina.endless = true
		player.skills.still = true
		player.food.endless = true
		player.mood.endless = true
	Books.mind = player.mood
	grabs = ZombieGrabs.new()
	grabs.name = "Grabs"
	add_child(grabs)
	grabs.setup(player)
	hud = SurvivorHud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(self)
	screen = CharacterScreen.new()
	screen.name = "CharacterScreen"
	add_child(screen)
	screen.setup(self, main.wardrobe)
	end = DeathScreen.new()
	end.name = "DeathScreen"
	add_child(end)
	end.setup(self)
	end.again.connect(start_over)
	sleeper = Sleeper.new()
	sleeper.name = "Sleeper"
	add_child(sleeper)
	sleeper.setup(self)
	main.searcher.sleeper = sleeper
	sleeper.woke.connect(func(_hours: float):
		if keeps:
			save())
	eater = Eater.new()                  # after the screens it works in: it hears of the buttons before them
	eater.name = "Eater"
	add_child(eater)
	eater.setup(self)
	main.carry.eater = eater
	mender = Mender.new()
	mender.name = "Mender"
	add_child(mender)
	mender.setup(self)
	main.carry.mender = mender
	main.wardrobe.set_care(self)
	reader = BookReader.new()
	reader.name = "Reader"
	add_child(reader)
	reader.setup(self)
	main.carry.reader = reader
	maps = MapReader.new()
	maps.name = "Maps"
	add_child(maps)
	maps.setup(self)
	main.carry.maps = maps
	player.health.hurt_now.connect(func(_part: String, _kind: String, much: float): player.mood.cheer(0.0, -minf(much * DEPRESSES, 4.0)))
	player.landed.connect(_on_landed)
	player.health.died.connect(_on_died)
	player.skills.rose.connect(func(id: String, level: int):
		if id == "first_aid":
			player.health.skill = level
		hud.toast("%s is now level %d" % [Skills.LIST[id].name, level], SurvivorHud.GOOD))
	main.entry.cut_by_glass.connect(_on_glass)
	main.entry.broke_by_hand.connect(_on_punched)
	main.car_menu.broke_by_hand.connect(_on_punched)
	main.bullets.body_hit.connect(_on_shot)
	for tool: PlayerAxe in [player.axe, player.shovel, player.pry_bar, player.pickaxe, player.rod]:
		tool.landed.connect(_on_blow)
	player.hands.landed.connect(_on_blow)
	grabs.tried.connect(_on_grabbed)
	player.health.changed.connect(func(): _marked = null)
	player.health.hurt_now.connect(func(part: String, kind: String, _much: float): _tear(part, kind, false))
	main.streamer.digs.changed.connect(func(at: Vector3, _volume: float, _added: bool):
		if live and at.distance_to(player.global_position) < 4.0:
			player.care.soil(player.body.outfit, DIGGING)
			if not _added and _rng.randf() < WORMS and not main.streamer.under.inside:
				var found := Items.make("nightcrawlers", {"n": _rng.randi_range(1, 3)})
				if main.carry.take(found):
					hud.toast("You found worms in the dirt"))
	player.health.infected_now.connect(func(part: String): hud.toast("%s: the wound is infected" % BodyHealth.PARTS[part].name, SurvivorHud.BAD))
	player.health.threw_up.connect(_on_threw_up)
	if keeps:
		restore()
	_weigh()
	ClothesGuard.parts_of_body()         # takes a moment: not when the first zombie strikes


func _process(delta: float) -> void:
	if player == null or player.health.dead or sleeper.on:
		return
	_breathe(delta)
	_beat += delta
	if _beat < BEAT:
		return
	lived += _beat
	_since += _beat
	player.health.pass_time(_beat)
	if live:
		_wear_out(_beat)
	feed(_beat, _worked / _beat)
	_feel(_beat)
	_beat = 0.0
	_worked = 0.0
	_weigh()
	if live:
		var fresh := _marked != player.body
		if fresh:
			_marked = player.body
			_mark()
		show_clothes(fresh)
	if keeps and _since > KEEP_EVERY:
		save()


## Boredom and sadness.
func _feel(seconds: float) -> void:
	var mood := player.mood
	_thrill = maxf(_thrill - seconds, 0.0)
	mood.worse = 1.0 + (0.5 if player.food.step() >= 2 else 0.0) + (0.5 if player.health.health() < 60.0 else 0.0)
	var moves := Vector2(player.velocity.x, player.velocity.z).length() > 0.3 and player.process_mode != Node.PROCESS_MODE_DISABLED
	if player.vehicle != null:
		moves = player.vehicle.linear_velocity.length() > 1.0
	mood.pass_time(seconds, Mood.BUSY if reader.is_open() or _thrill > 0.0 else Mood.ACTIVE if moves or main.cook_menu.is_open() else Mood.IDLE)
	player.skills.keen = mood.keen()


func _excite(killed: bool) -> void:
	_thrill = THRILL
	player.mood.cheer(EXCITES[int(killed)], 0.0)


func _weigh() -> void:
	player.stamina.loads["clothes"] = (Wardrobe.pounds(player.body.outfit) + player.care.pounds(player.body.outfit)) * WORN


## Dirt, water and their own blood get into the clothes, and what is in the clothes gets into wounds.
func _wear_out(seconds: float) -> void:
	var outfit := player.body.outfit
	var fast := Vector2(player.velocity.x, player.velocity.z).length()
	var still := player.process_mode == Node.PROCESS_MODE_DISABLED or player.vehicle != null or player.flying or fast < 0.3
	player.care.pass_time(outfit, seconds, 0.25 if still else 2.5 if player.sprinting else 1.0, player.swimming() and player.vehicle == null)
	var health := player.health
	health.filth.clear()
	for id: String in health.parts:
		if health.parts[id].wounds.is_empty():
			continue
		health.filth[id] = player.care.filth(outfit, id)
		var flows := health.bleeding_of(id)
		if flows > BodyHealth.SEEPS:
			player.care.bleed(outfit, id, flows * seconds / 60.0 * SOAKS)
	look_for_needle()
	if not still:
		main.carry.walked(seconds)
	if player.lamp.visible:
		player.shine(seconds)


## Is there anything to stitch a wound with?
func look_for_needle() -> void:
	if live:
		player.health.needle = not Sewing.for_wound(main.carry.every(), player.skills.level("sewing")).is_empty()


## What struck them may have torn the clothes there. held: it didn't get through.
func _tear(part: String, kind: String, held: bool) -> Array:
	if not live:
		return []
	var torn := player.care.rip(player.body.outfit, part, kind, held, _rng)
	if not torn.is_empty() and not held:
		hud.toast("A hole in your %s" % Items.low(Wardrobe.items[torn[0]].name), SurvivorHud.BAD)
	return torn


## Draws the clothes as they are now, on the body and on the arms they see.
func show_clothes(anyway := false) -> void:
	var how := player.care.look(player.body.kind, player.body.outfit)
	var now := _sum_up(how)
	if now == _shown and not anyway:
		return
	_shown = now
	for b in _bodies():
		b.show_care(how)


## In steps nobody sees, so that it isn't sent anew all the time.
static func _sum_up(how: Array) -> String:
	var s := ""
	for v: Vector4 in how[0]:
		s += "%d %d %d " % [roundi(v.x * 40.0), roundi(v.y * 40.0), roundi(v.z * 10.0)]
	return s + str(how[1], how[2])


## Hunger, and what it does. how: what they did meanwhile, see Nourishment.
func feed(seconds: float, how: float) -> void:
	if not live:
		return
	var food := player.food
	food.woman = Wardrobe.is_woman(player.body.kind)
	food.pass_time(seconds, how, player.stamina.carried(), player.stamina.spent)
	player.stamina.spent = 0.0
	Foods.clock += seconds
	player.health.starving = food.takes()
	player.health.heals = food.heals()
	if player.body.show_weight(food.bmi):
		player.dress_arms()
	var says := food.say_weight()
	if says != _weighed:
		if _weighed != "":
			hud.toast("Your weight now: %s" % says.to_lower(), SurvivorHud.GOOD if says.begins_with("Healthy") else SurvivorHud.BAD)
		_weighed = says
	if food.starved():
		player.health.starve()


## Wounds and bandages on the player's own body, and on the arms they see.
func _mark() -> void:
	var marks: Array[Vector4] = []
	for id: String in player.health.parts:
		var p: BodyHealth.Part = player.health.parts[id]
		var size := 0.0
		for w in p.wounds:
			size = maxf(size, float(STAINS.get(w.kind, 0.0)) * sqrt(w.size) * (0.4 + 0.6 * w.open_part()))
		if (size > 0.0 or p.bandaged) and marks.size() < 12:
			var at := BodyFigure.spot(player.body.kind, id)
			marks.append(Vector4(at.x, at.y, -at.z if p.dirty() else at.z, -clampf(size, 0.022, 0.045) if p.bandaged else size))
	for b in _bodies():
		if not marks.is_empty() or b.marked():
			b.show_wounds(marks)


## Their own body, and all the arms and the leg that are seen in first person.
func _bodies() -> Array[Character]:
	var bodies: Array[Character] = [player.body]
	for tool: PlayerAxe in [player.axe, player.shovel, player.pry_bar, player.pickaxe, player.rod]:
		bodies.append(tool.arms)
	bodies.append(player.gun.arms)
	bodies.append(player.hands.arms)
	bodies.append(player.hands.leg)
	return bodies


## Breath for moving, and what moving teaches.
func _breathe(delta: float) -> void:
	var s := player.stamina
	var fast := Vector2(player.velocity.x, player.velocity.z).length()
	var busy := player.process_mode == Node.PROCESS_MODE_DISABLED        # a menu is open: they stand there
	var arms: float = s.loads.get("furniture", 0.0)
	_worked += delta * (Nourishment.SIT if player.vehicle != null or player.flying else Nourishment.STAND if busy
		else Nourishment.CLIMB if player.climbing() and absf(player.velocity.y) > 0.1 else Nourishment.SWIM if player.swimming() and fast > 0.3
		else lerpf(Nourishment.STAND, Nourishment.SNEAK if player.sneaking else Nourishment.WALK, clampf(fast / (1.6 if player.sneaking else 4.0), 0.0, 1.0)))
	if player.vehicle != null or player.flying:
		s.rest(Stamina.SIT, delta)
	elif arms > 0.0 and not busy and fast > 0.3:
		# With a piece of furniture in the arms.
		s.spend((0.10 + arms / 60.0) * delta)
		player.skills.gain("strength", 4.0 * delta)
	elif player.climbing():
		if player.ladder != null and player.ladder.on and absf(player.velocity.y) < 0.1:
			s.rest(Stamina.WALK, delta)
	elif busy or fast < 0.3:
		s.rest(Stamina.STAND, delta)
	elif player.swimming():
		s.spend(Stamina.SWIM * (2.0 if player.sprinting else 1.0) * delta)
		player.skills.gain("fitness", 5.0 * delta)
	elif player.sprinting:
		s.spend(player.able.sprint_cost() * delta)
		player.skills.gain("sprinting", 0.5 * delta)
		player.skills.gain("fitness", 6.0 * delta)
		player.skills.gain("strength", delta)
	else:
		if player.hauling != null:
			s.spend(0.35 * (1.0 - player.hauling.afloat) * delta)
			player.skills.gain("strength", 6.0 * (1.0 - player.hauling.afloat) * delta)
		else:
			s.rest(Stamina.WALK, delta)
		if player.gun.aim > 0.5:
			player.skills.gain("nimble", 0.5 * delta)
		if s.carried() > s.carry_limit() * 0.5:
			player.skills.gain("strength", 3.0 * delta)


# ------------------------------------------------------------------ what hurts

func _on_landed(fast: float) -> void:
	var high := fast * fast / (2.0 * Player.GRAVITY)
	if high < 2.0:
		return
	main.bullets.noise("wall", player.global_position, -4.0)
	player.health.fall(high)
	if live:
		player.care.soil(player.body.outfit, FALLING)


func _on_glass() -> void:
	var part: String = GLASS.keys()[_rng.rand_weighted(PackedFloat32Array(GLASS.values()))]
	_glass(part, 0.55, 0.25)


func _on_punched() -> void:
	if _rng.randf() < 0.45:
		_glass("hand_r" if _rng.randf() < 0.75 else "forearm_r", 0.40, 0.20)


## Glass gets to a part of the body, if the clothes let it.
func _glass(part: String, cuts: float, stays: float) -> void:
	if _rng.randf() < maxf(ClothesGuard.stops(player.body.outfit, part, false, player.care), float(player.armor.call(part))):
		var torn := _tear(part, "glass", true)
		hud.toast("Your clothes kept the glass out" + ("" if torn.is_empty() else ", but your %s tore" % Items.low(Wardrobe.items[torn[0]].name)))
		return
	var roll := _rng.randf()
	player.health.hurt(part, 0.0, "cut" if roll < cuts else "glass" if roll < cuts + stays else "scratch", "broken glass")


func _on_grabbed(z: ZombieShow, part: String, kind: String) -> void:
	if part == "":
		return
	main.bullets.noise("flesh" if kind != "" else "swish", z.global_position + Vector3.UP, -5.0 if kind != "" else -9.0)
	if kind == "":
		var torn: Array = _tear(part, "scratch", true) if _rng.randf() >= float(player.armor.call(part)) else []
		hud.toast("Your clothes held" + ("" if torn.is_empty() else ", but your %s tore" % Items.low(Wardrobe.items[torn[0]].name)))
	if live:
		player.care.soil(player.body.outfit, GRABBED)
	player.hands.struck()
	# Being held slows them, and turns the head.
	player.velocity *= 0.35
	player.nudge(Vector2(_rng.randf_range(-0.09, 0.09), _rng.randf_range(-0.03, 0.05)) * (1.0 if kind != "" else 0.5))


func _on_threw_up() -> void:
	hud.toast("You threw up", SurvivorHud.BAD)
	player.stamina.spend(12.0)
	if player.process_mode != Node.PROCESS_MODE_DISABLED and player.vehicle == null:
		player.velocity *= 0.2
		player.nudge(Vector2(_rng.randf_range(-0.05, 0.05), -0.35))


# ------------------------------------------------------------------ what teaches

func _on_blow(r: Dictionary) -> void:
	if r.has("wall") or r.get("corpse", false) or not live:
		return
	player.skills.gain(r.get("skill", ""), HIT + (KILL if r.killed or r.severed != "" else 0.0))
	var foot: bool = player.hands.move == "stomp"
	if foot or r.get("skill", "") != "":     # (a shove spills nothing)
		player.care.splash(player.body.outfit, SPLASHES * (2.5 if r.severed != "" else 1.5 if r.killed else 1.0) * _rng.randf_range(0.4, 1.6), foot)
	_excite(r.killed)
	if r.killed:
		kills += 1


func _on_shot(r: Dictionary) -> void:
	if r.get("corpse", false) or not live:
		return
	if r.has("at") and (r.at as Vector3).distance_to(player.global_position) < 2.5:
		player.care.splash(player.body.outfit, SPLASHES * _rng.randf_range(0.4, 1.6))
	player.skills.gain("aiming", (SHOT if player.skills.level("aiming") < 5 else 1.0) + (SHOT_KILL if r.killed else 0.0))
	_excite(r.killed)
	if r.killed:
		kills += 1


# ------------------------------------------------------------------ the end, and somebody new

func _on_died(_cause: String) -> void:
	for menu in [main.entry, main.searcher, main.travel, screen]:
		if menu.is_open():
			menu.close()
	if not main.entry.busy.is_empty():
		main.entry._free()
	main.car_menu.stop()
	player.let_go()
	player.get_off()
	# What they had on them stays there.
	main.placer.stop()
	for it: Dictionary in main.carry.list.duplicate():
		main.searcher.stash.put_down(it, player.global_position)
		main.carry.drop(it)
	if player.ladder != null and player.ladder.on:
		player.ladder.leave()
	player._end_climb()
	_was_third = player.third_person
	if not _was_third:
		player.set_third_person(false)
	player.body.visible = _was_third
	if _was_third:                       # it goes down where they see it
		player.body.process_mode = Node.PROCESS_MODE_ALWAYS
		player.body.act("die")
	for tool: Node in [player.gun, player.axe, player.shovel, player.pry_bar, player.pickaxe, player.rod, player.hands]:
		tool.arms.visible = false
	player.hands.leg.visible = false
	player.hands.move = ""
	player.velocity = Vector3.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_turned = {} if player.health.ill < 0.0 else {"at": player.global_position, "yaw": player.rotation.y, "wears": player.body.outfit.duplicate(),
		"kind": "zombie_woman" if Wardrobe.is_woman(player.body.kind) else "zombie_man"}
	if keeps and FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	end.show_end()


## Someone new, close by. Only what they wear stays, clean and whole again.
func start_over() -> void:
	player.health.begin()
	main.carry.begin()
	player.skills.begin()
	player.health.skill = player.skills.level("first_aid")
	player.stamina.left = 100.0
	player.stamina.winded = false
	player.food.begin()
	player.care.begin()
	player.mood.begin()
	player.rod.restore({})
	_thrill = 0.0
	_weighed = ""
	lived = 0.0
	sleeper.awake = Sleeper.RESTED * 3600.0
	kills = 0
	grabs.wait = GRACE
	var from := player.global_position
	player.global_position = _somewhere(from)
	player.camera.position = Player.EYE
	player.set_look(player.rotation.y, 0.0)
	player.camera.rotation.z = 0.0
	player.body.process_mode = Node.PROCESS_MODE_INHERIT
	player.body.play("idle", 0.0)
	player.set_third_person(_was_third)
	player.process_mode = Node.PROCESS_MODE_INHERIT
	if not _turned.is_empty():
		var z := ZombieShow.new()
		main.add_child(z)
		z.setup(main.streamer, _turned.kind)
		z.actor.wear(_turned.wears, 0.5)
		z.stand(from + Vector3.UP * 0.2, _turned.yaw)
		_turned = {}
	hud.fresh()
	began.emit()


## A free place in the open around there, or the same one.
func _somewhere(from: Vector3) -> Vector3:
	var world: WorldStreamer = main.streamer
	for k in 40:
		var w := world.to_world(from) + Vector2.from_angle(_rng.randf() * TAU) * NEAR * (1.0 if k < 20 else 0.5)
		if not world.has_surface(w) or not world.water_at(w).is_empty() or main.horde.in_building(w):
			continue
		var ground := world.surface_at(w, INF)
		if ground.is_empty() or ground[1].y < 0.8:
			continue
		var at := world.to_scene(w, float(ground[0]) + 0.1)
		if player.fits(at) and not get_tree().get_nodes_in_group("zombies").any(func(z): return z.global_position.distance_to(at) < 4.0):
			return at
	return from


# ------------------------------------------------------------------ on the disk

func save() -> void:
	_since = 0.0
	if player.health.dead:
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"version": 1, "lived": lived, "kills": kills, "breath": player.stamina.left, "awake": sleeper.awake,
			"skills": player.skills.save(), "health": player.health.save(), "food": player.food.save(), "outfits": _outfits(), "care": player.care.save(), "mood": player.mood.save(), "fishing": player.rod.save()}))


## What each kind of body wears.
func _outfits() -> Dictionary:
	var out := player.outfits.duplicate()
	out[player.body.kind] = player.body.outfit
	return out


func _dress(was: Dictionary) -> void:
	var c := Wardrobe.catalog()
	for kind: String in Character.PEOPLE:
		if not was.get(kind) is Dictionary:
			continue
		var o := {}
		for slot: String in Wardrobe.SLOTS:
			if Wardrobe.items.has(was[kind].get(slot, "")) and Wardrobe.items[was[kind][slot]].slot == slot:
				o[slot] = was[kind][slot]
		if c.hair.has(was[kind].get("hair", "")):
			o.hair = was[kind].hair
		if c.hair_colors.has(was[kind].get("hair_color", "")):
			o.hair_color = was[kind].hair_color
		elif o.has("hair"):
			o.hair_color = "brown"
		player.outfits[kind] = o
		if kind == player.body.kind:
			player.wear(o)
			player.dress_arms()


func restore() -> void:
	if not FileAccess.file_exists(file):
		return
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not was is Dictionary or not was.get("health") is Dictionary or not was.get("skills") is Dictionary:
		return
	lived = float(was.get("lived", 0.0))
	kills = int(was.get("kills", 0))
	sleeper.awake = float(was.get("awake", Sleeper.RESTED * 3600.0))
	player.skills.restore(was.skills)
	player.health.restore(was.health)
	if was.get("food") is Dictionary:
		player.food.restore(was.food)
	if was.get("outfits") is Dictionary:
		_dress(was.outfits)
	if was.get("care") is Dictionary:
		player.care.restore(was.care)
	if was.get("mood") is Dictionary:
		player.mood.restore(was.mood)
	if was.get("fishing") is Dictionary:
		player.rod.restore(was.fishing)
	player.health.skill = player.skills.level("first_aid")
	player.stamina.left = clampf(float(was.get("breath", 100.0)), 0.0, 100.0)


func _notification(what: int) -> void:
	if keeps and player != null and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save()


## "2 h 14 min"
static func say_time(seconds: float) -> String:
	var m := int(seconds / 60.0)
	return "%d min" % m if m < 60 else "%d h %02d min" % [m / 60, m % 60]
