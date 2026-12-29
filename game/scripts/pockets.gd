class_name Pockets
extends Node
## What the dead have on them: what somebody carries on a day like any other. A wallet, a phone, cigarettes and something to light them with,
## things of their work (their clothes tell what that was), and keys. A house key opens the building they lived in or worked at, a
## car key a car that stands there. Now and then something sticks out of them, a kitchen knife mostly: one sees it while they still walk,
## and can take it once they are down.
## What it is is only settled when they die. For residents it is the same every time.

const MOST := 40                     ## bodies that lie about at once: then the oldest go
const STUCK := 0.05                  ## share of them that something sticks out of
const SEEN := 45.0                   ## how far away that is drawn, meters
const NEXT_TO := 0.20                ## a look this close to a limb means the body, meters
const CLOTHES := 0.05                ## how far what they wear stands off the skin, meters
const LIMBS := [["pelvis", "spine_03"], ["spine_03", "head"], ["upperarm_l", "hand_l"], ["upperarm_r", "hand_r"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["thigh_r", "calf_r"], ["calf_r", "foot_r"]]

## thing: how many of a hundred have it. "w" and "m" only for women and men.
const DAILY := {"wallet": 46, "old_phone": 38, "wristwatch": 9, "pocket_knife": 3, "folding_knife": 3, "multitool": 1, "gum": 9, "candy_bar": 4, "sunglasses": 4, "gold_ring": 5, "painkillers": 3, "vape_pen": 5, "phone_charger": 2,
	"batteries": 1, "sauce_packet": 2, "flask": 1, "paperback": 1, "playing_cards": 1, "energy_bar": 2, "old_coin": 1, "prerolls": 2, "gummies": 2}
const WOMEN := {"lipstick": 9, "hairbrush": 6, "earrings": 5, "necklace": 4}
const SMOKERS := 0.17
## What a smoker lights them with, of a hundred. One in ten has nothing.
const LIGHTS_WITH := {"lighter": 66, "zappo_lighter": 14, "torch_lighter": 5, "matches": 6}
const OTHERS_LIGHT := {"lighter": 5, "zappo_lighter": 1, "matches": 1}          ## who doesn't smoke may have one, too

## What some have on them besides, by what they were up to (themes of the Wardrobe).
const TRADES := [
	[["police", "sheriff", "trooper", "swat", "security"], {"handcuffs": 40, "baton": 25, "police_radio": 25, "notepad": 15}],
	[["medical", "ems", "lab", "hazmat"], {"gauze": 30, "painkillers": 15, "face_masks": 15, "medicine_vial": 8, "surgical_tool": 6}],
	[["patient"], {"pill_bottle": 35}],
	[["construction", "mechanic", "painter", "miner", "lumberjack", "farm"], {"tape_measure": 16, "screwdriver": 14, "work_gloves": 22, "wrench": 8, "duct_tape": 6, "nails": 6, "pocket_knife": 10, "lighter": 8}],
	[["hunter"], {"hunting_knife": 12, "skinning_knife": 8, "folding_knife": 10, "deer_call": 18, "hand_warmers": 14, "matches": 12, "compass": 6}],
	[["fisher"], {"fishing_line": 30, "fish_hooks": 40, "bobber": 25, "nightcrawlers": 30, "spinner": 18, "jig": 18, "crankbait": 12, "trout_fly": 8, "fillet_knife": 14, "pocket_knife": 12, "jerky": 8}],
	[["army"], {"kn_combat": 16, "army_compass": 8, "energy_bar": 14, "matches": 8, "glow_stick": 8}],
	[["ranger", "scout"], {"compass": 20, "bushcraft_knife": 8, "pocket_knife": 14, "whistle": 16, "matches": 12, "energy_bar": 14}],
	[["food", "chef", "butcher"], {"sauce_packet": 28, "kn_kitchen": 9}],
	[["student", "graduate"], {"pencils": 16, "notepad": 16, "gummies": 8}],
	[["hippie"], {"prerolls": 28, "glass_pipe": 18, "rolling_papers": 24, "lighter": 40}],
	[["biker", "rock"], {"zappo_lighter": 14, "cigarettes": 14, "flask": 6, "folding_knife": 8, "boot_knife": 6}],
	[["homeless"], {"cigarettes": 25, "lighter": 30, "empty_bottle": 20}],
	[["office", "formal", "judge"], {"wristwatch": 22, "notepad": 8}],
	[["mail"], {"flyer": 50}],
	[["clown", "circus"], {"clown_horn": 40}],
]
## Who has hardly any pockets: how much of all that they have.
const FEW_POCKETS := {"undressed": 0.10, "beach": 0.15, "diver": 0.10, "patient": 0.15, "boxer": 0.10, "karate": 0.15, "gym": 0.40, "home": 0.30, "sport": 0.40, "soccer": 0.2, "football": 0.2, "hockey": 0.2,
	"wedding": 0.2, "prison": 0.15, "mascot": 0.4, "gladiator": 0.2, "knight": 0.3}

## What sticks out of them: [how often, how deep it is in, meters, which way it points: "x" its tip, "z" its edge (an axe)].
const BLADES := {"kitchen_knife": [20, 0.12, "x"], "steak_knife": [10, 0.08, "x"], "carving_knife": [7, 0.13, "x"], "bread_knife": [4, 0.13, "x"], "boning_knife": [4, 0.10, "x"], "cleaver": [5, 0.04, "z"], "bushcraft_knife": [4, 0.08, "x"], "boot_knife": [3, 0.08, "x"],
	"tanto_knife": [3, 0.10, "x"], "trench_knife": [1, 0.11, "x"], "hunting_knife": [14, 0.09, "x"], "screwdriver": [14, 0.09, "x"], "hatchet": [9, 0.045, "z"], "combat_knife": [6, 0.11, "x"], "bayonet": [2, 0.12, "x"]}
## Where: [bone, from where on that bone one looks at it (x to its left, y up, z the way it faces), how far beside the bone].
const PLACES := [["spine_03", Vector3(0.25, 0.45, -1.0), Vector3(0.07, 0.02, 0)], ["spine_03", Vector3(-0.25, 0.45, -1.0), Vector3(-0.07, 0.0, 0)], ["spine_02", Vector3(0.1, 0.35, -1.0), Vector3(-0.05, 0, 0)],
	["spine_03", Vector3(0.2, 0.45, 1.0), Vector3(0.07, 0.0, 0)], ["spine_03", Vector3(-0.2, 0.40, 1.0), Vector3(-0.08, 0.02, 0)], ["spine_01", Vector3(0.15, 0.30, 1.0), Vector3(0.05, 0.02, 0)],
	["spine_02", Vector3(1.0, 0.35, 0.2), Vector3(0, 0, 0)], ["spine_02", Vector3(-1.0, 0.35, 0.2), Vector3(0, 0, 0)]]

var world: WorldStreamer
var player: Player
var cars: Cars
var stash: Stash
var fallen: Array[ZombieShow] = []   ## the bodies that lie about, the oldest first
var share := STUCK
var _rng := RandomNumberGenerator.new()
var _asked := []                     ## keys that want to know their address: [item, tile, walls of the building], ...
var _job := []                       ## ... those a worker looks up now
var _task := -1


func setup(player_: Player, world_: WorldStreamer, cars_: Cars, stash_: Stash) -> void:
	player = player_
	world = world_
	cars = cars_
	stash = stash_
	stash.pockets = self
	add_to_group("pockets")
	_rng.randomize()


func _process(_delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_read_tags()
	if not _asked.is_empty():
		_job = _asked
		_asked = []
		_task = WorkerThreadPool.add_task(_look_up.bind(_job))


## In a worker: each gets its address as a fourth.
static func _look_up(job: Array) -> void:
	for e: Array in job:
		e.append(AddressBook.of_building(e[1], e[2]))


func _read_tags() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	for e: Array in _job:
		if e[3] != "":
			e[0]["title"] = "%s: %s" % [e[0].title, e[3]]
	_job = []


## (A task nobody waits for keeps the game from closing.)
func _exit_tree() -> void:
	if _task >= 0:
		_read_tags()


func _dice(z: ZombieShow, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([z.who, what]) if z.who.z >= 0 else _rng.randi()
	return rng


# ------------------------------------------------------------------ what sticks out of them

## A few of them have something sticking in them. Called once, when it first moves.
func stick(z: ZombieShow, id := "", where := -1) -> void:
	var rng := _dice(z, "stuck")
	if id == "":
		if z.dead or rng.randf() >= share:
			return
		id = BLADES.keys()[rng.rand_weighted(PackedFloat32Array(BLADES.values().map(func(b): return float(b[0]))))]
	var place: Array = PLACES[where if where >= 0 else rng.randi() % PLACES.size()]
	var b := z.actor.bone_place(place[0])
	var body := z.actor.global_basis.orthonormalized()
	# (A body looks along -z, its left is -x.)
	var out: Vector3 = (body * (Vector3(-1, 1, -1) * (place[1] as Vector3))).normalized()
	var from := b.origin + body * (Vector3(-1, 1, -1) * (place[2] as Vector3)) + body.y * 0.05
	var met := z.passes(from + out * 0.7, from - out * 0.3)
	if met.is_empty():
		return
	var it := Items.make(id, {"v": rng.randi() % 8, "stuck": true})
	var look := ItemLooks.of(it)
	var box: AABB = look.box
	var how: Array = BLADES[id]
	# Its tip goes in against the way one looks at the place, the flat of it more or less upright.
	var turn := Basis(out, rng.randf_range(-0.6, 0.6))
	var side := turn * (body.y - out * body.y.dot(out)).normalized()
	var basis := Basis(-out, side, (-out).cross(side))
	var tip := Vector3(box.end.x, box.get_center().y, box.get_center().z)
	if how[2] == "z":
		basis = Basis(side, out.cross(side) * -1.0, -out)
		tip = Vector3(box.end.x - 0.05, box.get_center().y, box.end.z)
		if basis.determinant() < 0.0:
			basis.y = -basis.y
		# The handle stands off, or it would be lost in the clothes.
		var lean := basis.rotated(basis.y, 0.5)
		basis = lean if lean.x.dot(out) < 0.0 else basis.rotated(basis.y, -0.5)
	var at := Transform3D(basis, Vector3.ZERO)
	at.origin = (met[0].enter as Vector3) - out * float(how[1]) - basis * tip
	var on := BoneAttachment3D.new()
	z.actor.skeleton.add_child(on)
	on.bone_idx = z.actor.skeleton.find_bone(place[0])
	var g := MeshInstance3D.new()
	g.mesh = look.mesh
	g.material_override = Laid.material(look, "out")
	g.visibility_range_end = SEEN
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(g)
	g.global_transform = at * (look.turn as Transform3D)
	# The blood is where it goes through the clothes, which is a little further out along the blade.
	var level := Vector3(out.x, 0, out.z).normalized()
	var cloth := z.passes(met[0].enter + out * CLOTHES + level * 0.3, met[0].enter + out * CLOTHES - level * 0.3)
	var spot: Dictionary = cloth[0] if not cloth.is_empty() else met[0]
	z._mark(spot.uv, spot.uv_scale, 0.035)
	z.stuck = {"it": it, "on": on, "model": g}


# ------------------------------------------------------------------ the dead

## One of them died: what does it have on it?
func fell(z: ZombieShow) -> void:
	if z in fallen:
		return                               # (shot again)
	fallen.append(z)
	z.has = _what(z)
	z.tree_exiting.connect(_gone.bind(z))
	if fallen.size() > MOST:
		for o in fallen:
			if o != z and player.global_position.distance_to(o.global_position) > Searcher.AROUND + 1.0:
				o.queue_free()
				fallen.erase(o)
				break


## Its body is no longer there. Car keys nobody took are where they would be without it.
func _gone(z: ZombieShow) -> void:
	fallen.erase(z)
	for it in z.has:
		if it.has("car"):
			cars.on_bodies.erase(it.car)


func _what(z: ZombieShow) -> Array:
	var out := []
	if not z.stuck.is_empty():
		out.append(z.stuck.it)
	var rng := _dice(z, "pockets")
	var theme: String = z.actor.theme
	var much: float = FEW_POCKETS.get(theme, 1.0)
	_keys(z, rng, maxf(much, 0.25), out)
	var odds := DAILY.duplicate()
	var more := [WOMEN if Wardrobe.is_woman(z.actor.kind) else {}]
	for t: Array in TRADES:
		if theme in t[0]:
			more.append(t[1])
	if rng.randf() < SMOKERS:
		more.append({"cigarettes": 88})
		var with := rng.randf() * 100.0
		for id: String in LIGHTS_WITH:
			with -= float(LIGHTS_WITH[id])
			if with < 0.0:
				more.append({id: 100})
				break
	else:
		more.append(OTHERS_LIGHT)
	for m: Dictionary in more:
		for id: String in m:
			odds[id] = float(odds.get(id, 0)) + float(m[id])
	for id: String in odds:
		if rng.randf() * 100.0 < float(odds[id]) * much:
			out.append(Lighters.used(Items.make(ItemKinds.one_of(id, rng) if ItemKinds.GOODS.has(id) else id, {"v": rng.randi() % 8}), rng))
	Stars.give(out, "body %s" % (z.who if z.who.z >= 0 else rng.randi()))
	return out


## Keys to the building they are from, and to a car that stands there.
func _keys(z: ZombieShow, rng: RandomNumberGenerator, much: float, out: Array) -> void:
	var w := world.to_world(z.global_position)
	var k := world.tile_of(w)
	var home := -1
	var out_there := true
	var at_work := false
	if z.who.z >= 0:
		k = Vector2i(z.who.x, z.who.y)
		at_work = (z.who.z >> 16) & 1 == 1
	if not world.is_loaded(k):
		return
	if z.who.z >= 0:
		var people: Dictionary = world._loaded[k].get("people", {})
		home = people.get("home", {}).get(z.who.z, -1)
		if home < 0:
			for bi: int in people.get("in", {}):
				if (people["in"][bi] as PackedInt32Array).has(z.who.z):
					home = bi
					out_there = false
					break
	var place := home
	if home < 0 or at_work:
		# Who was at work or in a shop lived somewhere else.
		home = _some_home(k, world._local(k, w), rng)
	if at_work and place >= 0 and rng.randf() < 0.15 * much:
		out.append(_house_key(k, place, rng))
	if home >= 0 and rng.randf() < (0.70 if out_there or at_work else 0.40) * much:
		out.append(_house_key(k, home, rng))
	var car := _car(w, Openings.key_of(k, place) if place >= 0 else "", rng, much, out_there)
	if not car.is_empty():
		cars.on_bodies[car.id] = true
		out.append(CarLoot.key(cars.state_of(car)))


## A house or an apartment not too far from here, or -1.
func _some_home(k: Vector2i, p: Vector2, rng: RandomNumberGenerator) -> int:
	var doors: Array = world._loaded[k].doors
	var rings: Array = world._loaded[k].occ.get("rings", [])
	var best := -1
	var best_d := INF
	for _q in mini(60, doors.size() * 2):
		var bi := rng.randi() % doors.size()
		if bi >= rings.size() or (doors[bi] as Dictionary).is_empty() or not String(doors[bi].get("kind", "")) in PeopleData.HOMES:
			continue
		var d := p.distance_squared_to((rings[bi] as PackedVector2Array)[0])
		if d < best_d:
			best_d = d
			best = bi
	return best


func _house_key(k: Vector2i, bi: int, rng: RandomNumberGenerator) -> Dictionary:
	var ring: PackedVector2Array = world._loaded[k].occ.rings[bi]
	var kind := String(world._loaded[k].doors[bi].get("kind", ""))
	var m := PeopleData.middle(ring)
	var it := Items.make("house_key", {"door": Openings.key_of(k, bi), "at": Vector2(k.x * WorldStreamer.TILE + m.x, (k.y + 1) * WorldStreamer.TILE - m.y), "v": rng.randi() % 8,
		"title": "House key" if kind == "house" else "Apartment key" if kind == "apartment" else "Door key"})
	# Its address takes a moment to look up: nobody reads the tag before they are down there.
	_asked.append([it, k, ring])
	return it


## One of the cars around whose key this one would have: of its own household, or, for who was out or at work, one of those that stand
## there without anybody knowing where the key is. {} for none.
func _car(w: Vector2, house: String, rng: RandomNumberGenerator, much: float, out_there: bool) -> Dictionary:
	var near := []
	for r: Dictionary in cars.around(w, 160.0):
		if cars.on_bodies.has(r.id) or r.how in ["wreck", "new"]:
			continue
		var s := cars.state_of(r)
		if s.key_in or s.wired:
			continue
		if house != "" and r.home == house and s.key_at in ["house", ""]:
			if rng.randf() < (0.55 if out_there else 0.35) * much:
				return r
		elif s.key_at == "" and r.home == "" and w.distance_to(r.w) < 70.0:
			near.append(r)
	return near[rng.randi() % near.size()] if not near.is_empty() and rng.randf() < 0.22 * much else {}


# ------------------------------------------------------------------ searching them

## The body somebody at `eye` looking along `dir` means: {"z", "at": how far, "p": where} or {}.
func meant(eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var best := {}
	for z in fallen:
		if not _lies(z) or z.global_position.distance_squared_to(eye) > 16.0:
			continue
		for l: Array in LIMBS:
			if not _there(z, l[0]) or not _there(z, l[1]):
				continue
			var p := Geometry3D.get_closest_points_between_segments(eye, eye + dir * reach, z.actor.bone_place(l[0]).origin, z.actor.bone_place(l[1]).origin)
			var at := eye.distance_to(p[0])
			if p[0].distance_to(p[1]) < NEXT_TO and at < reach - 0.02 and (best.is_empty() or at < float(best.at)):
				best = {"z": z, "at": at, "p": p[1] + Vector3.UP * 0.10}
	return best


func _there(z: ZombieShow, bone: String) -> bool:
	return z.actor.has_bone(z.actor.skeleton.find_bone(bone))


func _lies(z: ZombieShow) -> bool:
	return is_instance_valid(z) and z.dead and not z.is_queued_for_deletion() and z.is_inside_tree()


## Those within reach of somebody's hands.
func near(at: Vector3, within: float) -> Array:
	return fallen.filter(func(z): return _lies(z) and z.global_position.distance_squared_to(at) < 16.0 and ["head", "spine_03", "pelvis", "calf_l", "calf_r"].any(func(b):
		return z.actor.bone_place(b).origin.distance_to(at) < within) and Searcher.clear(player, z.actor.bone_place("pelvis").origin + Vector3.UP * 0.12))


## A body as something to look into, like a piece of furniture (Searcher).
func container(z: ZombieShow) -> Dictionary:
	return {"key": "body/%d" % z.get_instance_id(), "name": "body" if not z.has.is_empty() else "body, nothing on it", "lb": 60.0, "items": z.has, "body": z}


## Somebody took something.
func changed(z: Variant) -> void:
	if not is_instance_valid(z):
		return
	if not z.stuck.is_empty() and not (z.has as Array).any(func(it): return is_same(it, z.stuck.it)):
		var fx: Bullets = get_tree().get_first_node_in_group("effects")
		if fx != null:
			fx.puff((z.stuck.model as Node3D).global_position, Vector3.UP, Color(0.30, 0.02, 0.02), 8, 1.0)
		z.stuck.on.queue_free()
		z.stuck = {}


## The player has this car key now: it is no longer anywhere else, in this game and the next.
func took(it: Dictionary) -> void:
	if not cars.on_bodies.erase(it.get("car", "")) or not cars.records.has(it.car):
		return
	var s := cars.state_of(cars.records[it.car])
	s.key_at = "found"
	s.touched = true


## What a key is for, and where that is from here.
func says(it: Dictionary) -> String:
	var at := Vector2.INF
	var what := ""
	if it.has("door"):
		what = "Opens and locks the doors of this building"
		at = it.get("at", Vector2.INF)
	else:
		what = "Opens and starts this car"
		if cars.live.has(it.car):
			at = world.to_world((cars.live[it.car] as Node3D).global_position)
		elif cars.records.has(it.car):
			at = cars.records[it.car].w
	if at == Vector2.INF:
		return what + "."
	return "%s, %s." % [what, way_to(at - world.to_world(player.global_position))]


## "120 yards to the northeast"
static func way_to(d: Vector2) -> String:
	var m := d.length()
	if m < 12.0:
		return "right here"
	var side: String = ["east", "northeast", "north", "northwest", "west", "southwest", "south", "southeast"][posmod(roundi(d.angle() / (PI / 4.0)), 8)]
	return ("%.1f miles to the %s" % [m / 1609.34, side]) if m > 800.0 else "%d yards to the %s" % [roundi(m * 1.0936 / 5.0) * 5, side]
