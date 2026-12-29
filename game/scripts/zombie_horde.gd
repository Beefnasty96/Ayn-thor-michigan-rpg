class_name ZombieHorde
extends Node
## Puts hundreds of zombies around the player, in the streets and in the buildings, to find out how many the
## device can take. In the game they have a mind of their own (ZombieMind): here is only written down where they are.

const MORE := 200                    ## so many with each press
const INSIDE := 0.5                  ## part of them that goes into buildings, if there is room
const APART := 0.85                  ## meters between two of them
const NOT_CLOSER := 3.0              ## to the player, meters
const FLOOR_EACH := 5.0              ## m² of floor for each zombie: a building with less is full
const MOVE_IN := 12                  ## at most so many at a time go into the buildings the player comes to
const LEFT_BEHIND := 400.0           ## those farther away than this are taken away, meters
const SPEND := 6000                  ## microseconds of each frame for putting them down
const TRIES := 40                    ## places looked at in a frame for one zombie

var world: WorldStreamer
var player: Player
var residents: Residents             ## those who live here. They are written down here too, but Residents looks after them.
var settled := {}                    ## ZombieShow -> who it is, only of those
var asked := 0                       ## still to come
var _all := {}                       ## ZombieShow -> {"spot": its place in _taken, "key": of the building, or ""}
var _taken := {}                     ## Vector3i -> zombies standing there, in cells of APART meters
var _in := {}                        ## key of a building -> how many are in it
var _seen := {}                      ## key of a building -> which furniture it had when last looked at
var _room := CapsuleShape3D.new()
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _tidying := 0                    ## which third of _tidy() is next
var _stuck := 0                      ## tries in a row that found no place


func setup(who: Player, streamer: WorldStreamer) -> void:
	player = who
	world = streamer
	_room.radius = 0.32
	_room.height = 1.5
	_rng.randomize()


func add(count := MORE) -> void:
	if asked == 0:
		_stuck = 0
	asked += count
	_measure(true)


## Some from farther off come to a noise: they appear out of sight, as far away as `from` to `to` meters.
func come(count_: int, at: Vector3, from := 45.0, to := 80.0) -> int:
	if residents != null and residents.on and not residents.away:
		return residents.come(count_, at)
	var came := 0
	for _i in count_:
		var spot := spot_near(at, from, to)
		if spot.is_empty():
			break
		_put(spot)
		came += 1
	return came


## A free place in the open as far away from `at` as `from` to `to` meters, or {}.
func spot_near(at: Vector3, from := 45.0, to := 80.0) -> Dictionary:
	for _i in TRIES:
		var w := world.to_world(at) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(from, to)
		if not world.has_surface(w) or not world.water_at(w).is_empty() or in_building(w):
			continue
		var ground := world.surface_at(w, INF)
		if ground.is_empty() or ground[1].y < 0.8:
			continue
		var spot := world.to_scene(w, float(ground[0]))
		if spot.distance_to(player.global_position) > from * 0.7 and _free(spot):
			return {"at": spot, "key": ""}
	return {}


## Takes away every zombie there is, also those put down one by one.
func clear() -> void:
	asked = 0
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		z.queue_free()
	_all.clear()
	_taken.clear()
	_in.clear()
	_seen.clear()
	settled.clear()
	_measure(false)


func count() -> int:
	return _all.size()


func count_inside() -> int:
	return _in.values().reduce(func(sum, n): return sum + n, 0)


## For the screen: how many there are and what they cost.
func report() -> String:
	if _all.is_empty() and asked == 0:
		return ""
	var text := "Zombies: %d   %d in buildings, %d outside" % [count(), count_inside(), count() - count_inside()]
	if asked > 0:
		text += "   (+%d coming)" % asked
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	text += "\nFrame: %.1f ms" % (1000.0 / maxf(Engine.get_frames_per_second(), 0.1))
	if gpu > 0.0:
		text += "   graphics chip: %.1f ms" % gpu
	return text


func _measure(on: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), on)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 or _tidying > 0:
		_timer = 0.5 if _timer <= 0.0 else _timer
		var t0 := Time.get_ticks_usec()
		_tidy(_tidying)                  # (in three frames: all at once made one of them longer, twice a second)
		_tidying = (_tidying + 1) % 3
		PerformanceReadout.step("zombies looked after", t0)
	if asked == 0 or not world.has_surface(world.to_world(player.global_position)):
		return
	var until := Time.get_ticks_usec() + SPEND
	var houses := _houses()
	while asked > 0 and Time.get_ticks_usec() < until:
		var inside := float(count_inside()) < INSIDE * (count() + 1)
		var spot := _spot_inside(houses) if inside else {}
		if spot.is_empty():
			spot = _spot_outside()
		if spot.is_empty() and not inside:
			spot = _spot_inside(houses)  # in the middle of a mall there is no outside near
		if spot.is_empty():
			_stuck += 1
			if _stuck > 60:              # it's full here
				asked = 0
			return
		_stuck = 0
		_put(spot)
		asked -= 1


func _put(spot: Dictionary, kind := "") -> ZombieShow:
	var z := ZombieShow.new()
	get_parent().add_child(z)
	z.setup(world, kind if kind != "" else Character.ZOMBIES[_rng.rand_weighted([2, 2, 1])])
	_all[z] = {}
	_place(z, spot)
	z.join_in(_rng)
	z.tree_exiting.connect(_gone.bind(z))
	return z


func _place(z: ZombieShow, spot: Dictionary) -> void:
	z.stand(spot.at, _rng.randf() * TAU)
	_note(z, _cell(spot.at), spot.key)


func _note(z: ZombieShow, cell: Vector3i, key: String) -> void:
	_all[z] = {"spot": cell, "key": key}
	_taken[cell] = _taken.get(cell, 0) + 1
	if key != "":
		_in[key] = _in.get(key, 0) + 1


## It no longer stands where it stood.
func _lift(z: ZombieShow) -> void:
	var was: Dictionary = _all[z]
	_taken[was.spot] -= 1
	if _taken[was.spot] <= 0:
		_taken.erase(was.spot)
	if was.key != "":
		_in[was.key] -= 1
		if _in[was.key] <= 0:
			_in.erase(was.key)


func _gone(z: ZombieShow) -> void:
	if _all.has(z):
		_lift(z)
		_all.erase(z)
	settled.erase(z)


## Cells count from the corner of Michigan, not of the scene, which moves.
func _cell(at: Vector3) -> Vector3i:
	var w := world.to_world(at)
	return Vector3i(floori(w.x / APART), roundi(at.y / 2.0), floori(w.y / APART))


## Room for one more here?
func _free(at: Vector3) -> bool:
	if at.distance_to(player.global_position) < NOT_CLOSER:
		return false
	var c := _cell(at)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				if _taken.has(c + Vector3i(x, y, z)):
					return false
	return _fits(at)


func _fits(at: Vector3) -> bool:
	if world.trees.in_the_way(at, 0.4):
		return false                     # (trees farther away have no bodies)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _room
	q.transform.origin = at + Vector3.UP * 1.05
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.exclude = [player.get_rid()]       # _free() keeps away from them
	return player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Is there a building at this place on the map? One on the edge of a tile belongs to only one of the two.
func in_building(w: Vector2) -> bool:
	var c := world.tile_of(w)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var k := c + Vector2i(x, y)
			if world.is_loaded(k) and not world._loaded[k].occ.is_empty() and InteriorBuilder._inside_other(world._loaded[k].occ, world._local(k, w), -1):
				return true
	return false


## Somewhere in the open, {} if nothing was found.
func _spot_outside() -> Dictionary:
	var far := clampf(35.0 + (count() - count_inside()) * 0.08, 45.0, 120.0)
	for _i in TRIES:
		var off := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * far
		var w := world.to_world(player.global_position) + off
		if not world.has_surface(w) or not world.water_at(w).is_empty():
			continue
		if in_building(w):
			continue
		var ground := world.surface_at(w, INF)
		if ground.is_empty() or ground[1].y < 0.8:
			continue
		var at := world.to_scene(w, float(ground[0]))
		if _free(at):
			return {"at": at, "key": ""}
	return {}


## The buildings around whose inside is there: [{"key", "it", "plan", "ring", "size": m² on all floors}, ...]
func _houses() -> Array:
	var out := []
	for key: String in world._interiors:
		var it: Dictionary = world._interiors[key]
		if it.node == null or not is_instance_valid(it.node) or int(it.get("floors", 0)) < 1 or not world.is_loaded(it.k):
			continue
		if not it.has("ring"):
			it["ring"] = InteriorBuilder._ring(world.building_of(it.k, it.bi))
			it["m2"] = absf(InteriorBuilder._signed_area(it.ring))
		out.append({"key": key, "it": it, "plan": world.door_of(it.k, it.bi), "ring": it.ring, "size": float(it.m2) * int(it.floors)})
	return out


func _spot_inside(houses: Array) -> Dictionary:
	var open := houses.filter(func(h): return _in.get(h.key, 0) < h.size / FLOOR_EACH)
	if open.is_empty():
		return {}
	# A few in every house rather than all of them in the department store.
	var weights := PackedFloat32Array(open.map(func(h): return sqrt(h.size) / (1.0 + _in.get(h.key, 0))))
	for _i in 4:
		var spot := _spot_in(open[_rng.rand_weighted(weights)])
		if not spot.is_empty():
			return spot
	return {}


func _spot_in(h: Dictionary) -> Dictionary:
	var it: Dictionary = h.it
	var bb: Rect2 = h.plan.bb
	var storey: float = h.plan.facade.storey
	var space := player.get_world_3d().direct_space_state
	for _i in TRIES:
		var p := bb.position + bb.size * Vector2(_rng.randf(), _rng.randf())
		if not Geometry2D.is_point_in_polygon(p, h.ring):
			continue
		var level := _rng.randi() % int(it.floors) if _rng.randf() > 0.5 else 0
		var tile: Node3D = world._loaded[it.k].node
		var at := tile.position + Vector3(p.x, float(h.plan.floor) + level * storey, p.y)
		# From below the ceiling down to the floor, with no furniture or stairs in between.
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * minf(storey - 0.5, 2.2), at + Vector3.DOWN * 0.3, 1, [player.get_rid()])
		var hit := space.intersect_ray(down)
		if hit.is_empty() or absf(hit.position.y - at.y) > 0.05 or not _free(at):
			continue
		return {"at": at, "key": h.key}
	return {}


## Those left far behind go. Where furniture was brought in, whoever stands in it steps aside.
func _tidy(part := -1) -> void:
	if _all.is_empty():
		return
	if part <= 0:
		for z: ZombieShow in _all.keys():
			var d := z.global_position - player.global_position
			if Vector2(d.x, d.z).length() > LEFT_BEHIND and not settled.has(z):
				z.queue_free()
		if part == 0:
			return
	var houses := _houses()
	if part != 2:
		_follow(houses)
		if part == 1:
			return
	if asked == 0:
		_move_in(houses)
	for h: Dictionary in houses:
		if not _in.has(h.key):
			continue
		var now := _furniture_of(h.it)
		if _seen.get(h.key) == now:
			continue
		if not _seen.has(h.key + "?") or _seen[h.key + "?"] != now:
			_seen[h.key + "?"] = now     # next time: physics hears of new furniture a moment later
			continue
		_seen[h.key] = now
		for z: ZombieShow in _all.keys():
			if _all[z].key != h.key or z.low() or _roams(z) or _stands_free(z):
				continue
			var spot := _spot_in(h)
			if spot.is_empty():
				z.queue_free()           # another one comes elsewhere
				asked += 0 if settled.has(z) else 1
			else:
				_lift(z)
				_place(z, spot)


## Those that went somewhere on their own feet: where are they now?
func _follow(houses: Array) -> void:
	for z: ZombieShow in _all.keys():
		if z.mind == null or not z.mind.strayed or z.is_queued_for_deletion():
			continue
		z.mind.strayed = false
		var cell := _cell(z.global_position)
		if cell == _all[z].spot:
			continue
		var key := ""
		for h: Dictionary in houses:
			var at := z.global_position - (world._loaded[h.it.k].node as Node3D).position
			if Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), h.ring):
				key = h.key
				break
		_lift(z)
		_note(z, cell, key)


func _roams(z: ZombieShow) -> bool:
	return z.mind != null and z.mind.state != ZombieMind.IDLE


func _after_something(z: ZombieShow) -> bool:
	return z.mind != null and z.mind.state in [ZombieMind.SEEK, ZombieMind.HUNT, ZombieMind.THUMP]


## The buildings the player comes to get theirs from those who are out of sight, or in buildings left behind.
func _move_in(houses: Array) -> void:
	var here := {}
	for h: Dictionary in houses:
		here[h.key] = true
	var inside := 0
	for key: String in _in:
		inside += _in[key] if here.has(key) else 0
	var want := mini(MOVE_IN, int(INSIDE * count()) - inside) if settled.size() < count() else 0
	var cam := get_viewport().get_camera_3d()
	if want <= 0 or houses.is_empty() or cam == null:
		return
	for z: ZombieShow in _all.keys():
		if here.has(_all[z].key) or settled.has(z) or z.low() or _after_something(z) or z.is_queued_for_deletion():
			continue
		var at := z.global_position + Vector3.UP
		if at.distance_to(cam.global_position) < 60.0 and cam.is_position_in_frustum(at):
			continue
		var spot := _spot_inside(houses)
		if spot.is_empty():
			return
		_lift(z)
		_place(z, spot)
		want -= 1
		if want <= 0:
			return


func _stands_free(z: ZombieShow) -> bool:
	var at := z.global_position
	var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 0.3, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(down)
	return not hit.is_empty() and absf(hit.position.y - at.y) < 0.06 and _fits(at)


static func _furniture_of(it: Dictionary) -> String:
	var s := str(it.node.get_instance_id())
	if is_instance_valid(it.get("furniture")):
		s += " %d" % it.furniture.get_instance_id()
	for n: int in it.get("mart", {}):
		if it.mart[n] is Dictionary:
			s += " %d" % n
	return s
