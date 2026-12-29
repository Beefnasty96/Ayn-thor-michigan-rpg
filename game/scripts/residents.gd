class_name Residents
extends Node
## The people of Michigan are the zombies: every one of the ten million the census counts, in the city, village or township,
## the block and as far as one can tell the house they lived in (PeopleData). Those around the player walk about, nearest
## first and as many at once as the Performance page allows. The others are only numbers until somebody comes near. Whoever
## is put down stays dead for good, whoever walked off is found again where they went.

const FILE := "user://people.dat"
const VERSION := 1
const KEEP_EVERY := 30.0             ## seconds
const REACH := 220.0                 ## those outside exist from here on, if there aren't too many of them, meters
const SLACK := 40.0                  ## and until they are this much farther away
const GIVE_UP := 40.0                ## with too many about, those who hunt out of sight and further off than this leave as well
const LOOK := 0.3                    ## seconds between two looks at who is around
const SPEND := 2500                  ## microseconds of a frame for putting them down ...
const SPEND_NEW := 9000              ## ... and when the player just came here
const NOT_CLOSER := 18.0             ## nobody appears closer to the player than this ...
const NOT_CLOSER_IN := 6.0           ## ... or this behind a wall, when a building's inside was just built
const FAR := 90.0                    ## from here on one doesn't see it when somebody appears
const HOLDS := 25.0                  ## those who are here already count as this much nearer
const JUMP := 120.0                  ## a step this long means that the player was put elsewhere, meters
const STRAYED := 5.0                 ## whoever is farther than this from their place has walked off
const MOST_STRAYED := 6000           ## so many of those are remembered
const GIVES_UP := 8                  ## times a place is looked for in vain before they have to wait longer
const COMES_FROM := 600.0            ## an alarm brings them from so far away, meters
const ARRIVED := 2.0                 ## seconds in a town before its name is shown

signal entered(place: int)

var world: WorldStreamer
var player: Player
var horde: ZombieHorde
var file := FILE
var on := false                      ## not in tests of other things
var keeps := false                   ## on the disk
var away := false                    ## the player sent them all away (hold D-pad up)
var most := 200                      ## at once
var here := -1                       ## the city, village or township the player is in
var live := {}                       ## Vector3i(tile, number) -> ZombieShow
var dead := {}                       ## tile -> {number: true}
var strayed := {}                    ## Vector3i(tile, number) -> Vector3(map x, map y, height)
var fallen := {}                     ## place -> how many of its people are dead
var _queue: Array[Vector3i] = []     ## those who should be here and aren't yet, nearest first
var _in_vain := {}                   ## who found no place -> how often
var _timer := 0.0
var _since := 0.0
var _new := true                     ## the player just came here: nobody saw what was here before
var _looked := false                 ## since then, has it been worked out who should be here, with everything built?
var _was := Vector2.INF
var _maybe := -1
var _maybe_for := 0.0
var _rng := RandomNumberGenerator.new()


func setup(who: Player, streamer: WorldStreamer, horde_: ZombieHorde, on_: bool, keeps_: bool) -> void:
	player = who
	world = streamer
	horde = horde_
	on = on_
	keeps = keeps_
	horde.residents = self
	_rng.randomize()
	if keeps:
		restore()


# ------------------------------------------------------------------ how many there are

static func _of(k: Vector3i) -> Vector2i:
	return Vector2i(k.x, k.y)


## The city, village or township somebody lived in.
static func lived_in(who: Vector3i) -> int:
	var c := PeopleData.cell_of(who.z)
	return PeopleData.place_of(_of(who), (Vector2(c % PeopleData.PER, c / PeopleData.PER) + Vector2(0.5, 0.5)) * PeopleData.CELL)


func dead_of(place: int) -> int:
	return fallen.get(place, 0)


## {"place", "county", "state"}, each [name, people, how many of them still walk]; {} outside of Michigan.
func numbers(place: int) -> Dictionary:
	if place < 0:
		return {}
	var all := PeopleData.places()
	var p: Array = all.places[place]
	var county := 0
	var total := 0
	for q: int in fallen:
		total += fallen[q]
		if q >= 0 and int(all.places[q][2]) == int(p[2]):
			county += fallen[q]
	var c: Array = all.counties[int(p[2])]
	var town := PeopleData.whole(place)
	return {"place": [PeopleData.title(place), town[1], town[1] - (town[0] as Array).reduce(func(sum, q): return sum + dead_of(q), 0)], "county": [c[0] + " County", int(c[1]), int(c[1]) - county],
		"state": ["Michigan", int(all.state), int(all.state) - total]}


## For the screen.
func report() -> String:
	var n := numbers(here)
	if n.is_empty() or not on:
		return ""
	var parts := PackedStringArray()
	for part: Array in n.values():
		parts.append("%s: %s" % [part[0], PeopleData.say(part[1]) if part[1] == part[2] else "%s of %s" % [PeopleData.say(part[2]), PeopleData.say(part[1])]])
	return "Zombies left   " + "   ".join(parts)


## What is said when one comes into a town.
static func welcome(place: int) -> String:
	var p: Array = PeopleData.places().places[place]
	return "%s, %s County   %s people lived here" % [PeopleData.title(place), PeopleData.places().counties[int(p[2])][0], PeopleData.say(PeopleData.whole(place)[1])]


## The player wants to be alone, or wants them back.
func send_away_or_back() -> void:
	away = on and (not away or horde.count() > 0)
	_new = not away
	_looked = false
	_timer = 0.0


# ------------------------------------------------------------------ who is here

func _process(delta: float) -> void:
	if not on or player == null:
		return
	_since += delta
	if keeps and _since > KEEP_EVERY:
		save()
	_timer -= delta
	if _timer <= 0.0:
		_timer = LOOK
		_where()
		var t0 := Time.get_ticks_usec()
		_look()
		PerformanceReadout.step("who is near", t0)
	var t1 := Time.get_ticks_usec()
	_bring()
	PerformanceReadout.step("people put there", t1)


func _notification(what: int) -> void:
	if on and keeps and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save()


func _where() -> void:
	var w := world.to_world(player.global_position)
	if _was != Vector2.INF and w.distance_to(_was) > JUMP:
		_new = true
		_looked = false
		_maybe = -1
	_was = w
	var place := PeopleData.place_at(w)
	if place != _maybe:
		_maybe = place
		_maybe_for = 0.0
	_maybe_for += LOOK
	if place != here and _maybe_for >= ARRIVED:
		here = place
		if here >= 0:
			entered.emit(here)


func is_dead(who: Vector3i) -> bool:
	return dead.has(_of(who)) and dead[_of(who)].has(who.z)


func _look() -> void:
	for who: Vector3i in live.keys():
		var z: ZombieShow = live[who] if is_instance_valid(live[who]) else null
		if z == null or z.is_queued_for_deletion() and not z.dead:
			live.erase(who)
		elif z.dead:
			_bury(who)
	if away or most <= 0:
		for who: Vector3i in live.keys():
			_send_off(who)
		_queue.clear()
		return
	var around := _around()
	var keys: Array[Vector3i] = around[0]
	var order: PackedInt64Array = around[1]
	order.sort()
	var wanted := {}
	_queue.clear()
	for o in order:
		if wanted.size() >= most:
			break
		var who := keys[o & 0xffffffff]
		wanted[who] = true
		if not live.has(who):
			_queue.append(who)
	_looked = _built()
	for who: Vector3i in live.keys():
		if wanted.has(who):
			continue
		var z: ZombieShow = live[who]
		var d := z.global_position.distance_to(player.global_position)
		if d > REACH + SLACK or not world.has_surface(world.to_world(z.global_position)) or (_homeless(z) or live.size() > most) and not _seen(z.global_position) \
				and (not horde._after_something(z) or live.size() > most and d > GIVE_UP):
			_send_off(who)
	# Those who hunt stay although nearer ones are wanted: newcomers wait, or there would be twice as many as the limit.
	_queue.resize(mini(_queue.size(), maxi(most + most / 4 - live.size(), 0)))


## Everybody who could be here now: [who, in order of distance: decimeters << 32 | index]
func _around() -> Array:
	var keys: Array[Vector3i] = []
	var order := PackedInt64Array()
	var w := world.to_world(player.global_position)
	var c := world.tile_of(w)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world.is_loaded(k) or WorldStreamer.away(k, w) > REACH or world._loaded[k].get("people", {}).is_empty():
				continue
			var people: Dictionary = world._loaded[k].people
			var gone: Dictionary = dead.get(k, {})
			var p := world._local(k, w)
			var lo := Vector2i(((p - Vector2(REACH, REACH)) / PeopleData.CELL).floor()).clampi(0, PeopleData.PER - 1)
			var up := Vector2i(((p + Vector2(REACH, REACH)) / PeopleData.CELL).floor()).clampi(0, PeopleData.PER - 1)
			for y in range(lo.y, up.y + 1):
				for x in range(lo.x, up.x + 1):
					for id: int in people.out.get(y * PeopleData.PER + x, PackedInt32Array()):
						var who := Vector3i(k.x, k.y, id)
						if gone.has(id) or live.has(who) or strayed.has(who) or _hopeless(who):
							continue
						var d := p.distance_to(people.at[id])
						if d < REACH:
							order.append(int(d * 10.0) << 32 | keys.size())
							keys.append(who)
	# Those in the buildings whose inside is there, as many as have room.
	for h: Dictionary in horde._houses():
		var k: Vector2i = h.it.k
		var inside: Dictionary = world._loaded[k].get("people", {}).get("in", {})
		var gone: Dictionary = dead.get(k, {})
		var room := int(h.size / ZombieHorde.FLOOR_EACH) - int(horde._in.get(h.key, 0))
		var d := WorldStreamer._rect_dist(h.plan.bb, world._local(k, w)) + 4.0
		for id: int in inside.get(h.it.bi, PackedInt32Array()):
			if room <= 0:
				break
			var who := Vector3i(k.x, k.y, id)
			if gone.has(id) or live.has(who) or strayed.has(who) or _hopeless(who):
				continue
			room -= 1
			order.append(int(d * 10.0) << 32 | keys.size())
			keys.append(who)
	for who: Vector3i in strayed:
		var s: Vector3 = strayed[who]
		var d := w.distance_to(Vector2(s.x, s.y))
		if d < REACH and not live.has(who) and not _hopeless(who) and world.has_surface(Vector2(s.x, s.y)):
			order.append(int(d * 10.0) << 32 | keys.size())
			keys.append(who)
	for who: Vector3i in live:
		var z: ZombieShow = live[who]
		var d := z.global_position.distance_to(player.global_position)
		if d < REACH + SLACK and not _homeless(z):
			order.append(int(maxf(d - HOLDS, 0.0) * 10.0) << 32 | keys.size())
			keys.append(who)
	return [keys, order]


## There was no room for them a few times: they are only tried now and then.
func _hopeless(who: Vector3i) -> bool:
	return int(_in_vain.get(who, 0)) >= GIVES_UP and _rng.randf() > 0.02


## Does it stand in a building whose inside is no longer there?
func _homeless(z: ZombieShow) -> bool:
	var key: String = horde._all.get(z, {}).get("key", "")
	return key != "" and not (world._interiors.has(key) and is_instance_valid(world._interiors[key].node))


func _built() -> bool:
	return world.pending_count() == 0 and world.interiors_pending() == 0 and world.has_surface(world.to_world(player.global_position))


func _bring() -> void:
	if _queue.is_empty():
		if _looked:
			_new = false
		return
	var until := Time.get_ticks_usec() + (SPEND_NEW if _new else SPEND)
	var houses := {}
	for h: Dictionary in horde._houses():
		houses[h.key] = h
	var naked: Array[Vector3i] = []      # their clothes are still being sewn: again in the next frame
	while not _queue.is_empty() and naked.size() < 10 and Time.get_ticks_usec() < until:
		var who: Vector3i = _queue.pop_front()
		if live.has(who) or is_dead(who):
			continue
		if not Wardrobe.has_look(kind_of(who)):
			naked.append(who)
			continue
		var spot := _spot_for(who, houses)
		if spot.is_empty():
			_in_vain[who] = int(_in_vain.get(who, 0)) + 1
		elif not spot.has("later"):
			_put(who, spot)
	_queue = naked + _queue


## Always the same person: a man, a woman or a heavy one.
static func kind_of(who: Vector3i) -> String:
	var dice := posmod(hash(who), 100)
	return Character.ZOMBIES[0 if dice < 44 else 1 if dice < 88 else 2]


func _put(who: Vector3i, spot: Dictionary) -> void:
	_in_vain.erase(who)
	var z := horde._put(spot, kind_of(who))
	horde.settled[z] = who
	z.who = who
	live[who] = z


## Where somebody stands: {"at", "key"}, {} if there is no room, {"later"} if the player would see them appear.
func _spot_for(who: Vector3i, houses: Dictionary) -> Dictionary:
	var k := _of(who)
	if strayed.has(who):
		var s: Vector3 = strayed[who]
		var at := world.to_scene(Vector2(s.x, s.y), s.z)
		var key := ""
		if horde.in_building(Vector2(s.x, s.y)):
			for h: Dictionary in houses.values():
				if Geometry2D.is_point_in_polygon(world._local(h.it.k, Vector2(s.x, s.y)), h.ring):
					key = h.key
			if key == "":
				return {"later": true}           # its inside isn't there yet
		if not _may_appear(at, key != ""):
			return {"later": true}
		if horde._free(at):
			return {"at": at, "key": key}
		if int(_in_vain.get(who, 0)) >= 2:
			strayed.erase(who)               # something stands there now: back to where they were
		return {}
	var people: Dictionary = world._loaded[k].people if world.is_loaded(k) else {}
	if people.is_empty():
		return {"later": true}
	if people.at.has(who.z):
		var from: Vector2 = people.at[who.z]
		var wide := 1.5 * int(_in_vain.get(who, 0))
		for q in 5:
			var p := from + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * (wide + 1.2 * q)
			var w := Vector2(k.x * WorldStreamer.TILE + p.x, (k.y + 1) * WorldStreamer.TILE - p.y)
			if not world.has_surface(w):
				return {"later": true}
			if horde.in_building(w) or not world.water_at(w).is_empty():
				continue
			var ground := world.surface_at(w, INF)
			if ground.is_empty() or ground[1].y < 0.8:
				continue
			var at := world.to_scene(w, float(ground[0]))
			if not _may_appear(at, false):
				return {"later": true}
			if horde._free(at):
				return {"at": at, "key": ""}
		return {}
	for h: Dictionary in houses.values():
		if h.it.k == k and world._loaded[k].people["in"].get(h.it.bi, PackedInt32Array()).has(who.z):
			var spot := horde._spot_in(h)
			return spot if spot.is_empty() or _may_appear(spot.at, true) else {"later": true}
	return {"later": true}


## The player was put down somewhere: whoever is right beside them comes back later, from farther off.
func make_room() -> void:
	for who: Vector3i in live.keys():
		if is_instance_valid(live[who]) and (live[who] as ZombieShow).global_position.distance_to(player.global_position) < NOT_CLOSER:
			live[who].queue_free()
			live.erase(who)


## Would the player not notice that somebody appears here out of nothing?
func _may_appear(at: Vector3, inside: bool) -> bool:
	var off := at - player.global_position
	if _new:                             # (whoever arrives may still hover high over the place)
		return Vector2(off.x, off.z).length() > (NOT_CLOSER_IN if inside else NOT_CLOSER)
	var d := off.length()
	return d > FAR or d > (NOT_CLOSER_IN if inside else NOT_CLOSER) and not _seen(at)


func _seen(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or at.distance_to(cam.global_position) > FAR:
		return false
	var head := at + Vector3.UP * 1.6
	if not cam.is_position_in_frustum(head) and not cam.is_position_in_frustum(at + Vector3.UP * 0.4):
		return false
	var crowd: ZombieCrowd = player.crowd
	crowd.paths.space = player.get_world_3d().direct_space_state
	return crowd.clear_sight(cam.global_position, head) or crowd.clear_sight(cam.global_position, at + Vector3.UP * 0.8)


## The body goes, the person stays where they are now.
func _send_off(who: Vector3i) -> void:
	var z: ZombieShow = live[who]
	_note(who, z, strayed)
	live.erase(who)
	z.queue_free()


## Writes down where somebody is who walked off.
func _note(who: Vector3i, z: ZombieShow, where: Dictionary) -> void:
	var w := world.to_world(z.global_position)
	var people: Dictionary = world._loaded[_of(who)].get("people", {}) if world.is_loaded(_of(who)) else {}
	if not where.has(who):
		if people.is_empty():
			return
		var at: Vector2 = people.at.get(who.z, Vector2.INF)
		if at != Vector2.INF and world._local(_of(who), w).distance_to(at) < STRAYED:
			return
		if at == Vector2.INF:
			var a := String(horde._all.get(z, {}).get("key", "")).split("_")
			if a.size() == 3 and Vector2i(int(a[0]), int(a[1])) == _of(who) and people["in"].get(int(a[2]), PackedInt32Array()).has(who.z):
				return                       # still in their own building
	where.erase(who)
	where[who] = Vector3(w.x, w.y, z.global_position.y)
	if where.size() > MOST_STRAYED:
		where.erase(where.keys()[0])


func _bury(who: Vector3i) -> void:
	var k := _of(who)
	if not dead.has(k):
		dead[k] = {}
	dead[k][who.z] = true
	live.erase(who)
	strayed.erase(who)
	var place := lived_in(who)
	fallen[place] = int(fallen.get(place, 0)) + 1


## A noise draws some from farther off. Returns how many came: there may not be that many any more.
func come(count: int, at: Vector3) -> int:
	var w := world.to_world(at)
	var c := world.tile_of(w)
	var keys: Array[Vector3i] = []
	var order := PackedInt64Array()
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world.is_loaded(k):
				continue
			var people: Dictionary = world._loaded[k].get("people", {})
			for id: int in people.get("at", {}):
				var who := Vector3i(k.x, k.y, id)
				if not live.has(who) and not is_dead(who):
					var d := world._local(k, w).distance_to(people.at[id])
					if d < COMES_FROM:
						order.append(int(d * 10.0) << 32 | keys.size())
						keys.append(who)
	order.sort()
	var came := 0
	for o in order.slice(0, count):
		var spot := horde.spot_near(at)
		if spot.is_empty():
			break
		_put(keys[o & 0xffffffff], spot)
		came += 1
	return came


# ------------------------------------------------------------------ on the disk

func save() -> void:
	_since = 0.0
	var tiles := {}
	for k: Vector2i in dead:
		tiles[k] = PackedInt32Array(dead[k].keys())
	var where := strayed.duplicate()
	for who: Vector3i in live:
		if is_instance_valid(live[who]) and not (live[who] as ZombieShow).dead:
			_note(who, live[who], where)
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"version": VERSION, "dead": tiles, "strayed": where})
	f.close()
	if f.get_error() == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".new"), ProjectSettings.globalize_path(file))


func restore() -> void:
	if not FileAccess.file_exists(file):
		return
	var f := FileAccess.open(file, FileAccess.READ)
	var was: Variant = f.get_var() if f != null else null
	if not was is Dictionary or int(was.get("version", 0)) != VERSION:
		return
	strayed = was.strayed
	dead.clear()
	fallen.clear()
	for k: Vector2i in was.dead:
		dead[k] = {}
		for id: int in was.dead[k]:
			dead[k][id] = true
			var place := lived_in(Vector3i(k.x, k.y, id))
			fallen[place] = int(fallen.get(place, 0)) + 1
