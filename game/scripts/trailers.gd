class_name Trailers
extends Node3D
## All boat trailers around the player: puts those of the loaded tiles (CarSpots plans them) into the world, with the boats on them, and
## remembers the ones somebody used.

const NEAR := 200.0                  ## they are there from this distance on, meters
const GONE := 250.0

var world: WorldStreamer
var bullets: Bullets
var target: Node3D
var boats: Boats
var cars: Cars
var menu: CarMenu
var live := {}                       ## id -> Trailer
var used := {}                       ## id -> record() of those far away
var _timer := 0.0


func setup(world_: WorldStreamer, bullets_: Bullets, target_: Node3D, boats_: Boats, cars_: Cars) -> void:
	world = world_
	bullets = bullets_
	target = target_
	boats = boats_
	cars = cars_


func _process(delta: float) -> void:
	if world == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.5
		_gather()


func _gather() -> void:
	var here := world.to_world(target.global_position)
	for id: String in live.keys():
		var t: Trailer = live[id]
		var w := world.to_world(t.global_position)
		if t.tug != null and t.tug.rider != null or t.busy():
			continue
		if w.distance_to(here) > GONE or not world.has_surface(w):
			if t.touched or t.boat != null and t.boat.state.touched:
				used[id] = record(t)
			if t.tug != null:
				t._uncouple()
			live.erase(id)
			t.queue_free()
	var home := world.tile_of(here)
	var more := 2
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := home + Vector2i(di, dj)
			if not world._loaded.has(k):
				continue
			for item: Dictionary in world._loaded[k].get("trailers", []):
				if more <= 0 or live.has(item.id) or used.has(item.id):
					continue
				var w := Boats._w(k, item.at)
				if w.distance_to(here) < NEAR and _add(item, w):
					more -= 1
	for id: String in used.keys():
		var r: Dictionary = used[id]
		if more > 0 and (r.w as Vector2).distance_to(here) < NEAR and world.has_surface(r.w):
			var t := _add(r, r.w)
			if t != null:
				t.touched = true
				t.tug_id = r.get("tug", "")
				t.global_transform = Transform3D(r.basis, world.to_scene(r.w, r.y))
				used.erase(id)
				more -= 1


## Makes it, if the model of its boat is ready; or else that is being built.
func _add(item: Dictionary, w: Vector2) -> Trailer:
	var load: Dictionary = item.get("boat", {})
	if not load.is_empty() and not boats.has_model(load):
		return null
	var t := Trailer.new()
	t.make(item.id, item.kind)
	t.trailers = self
	t.name = "Trailer_" + String(item.id).replace(":", "_").replace(".", "_").replace("/", "_")
	t.setup(world)
	add_child(t)
	t.stand(w, item.yaw)
	t.said.connect(func(what: String): if menu != null: menu.say(what))
	live[item.id] = t
	if not load.is_empty():
		t.carry(boats.build(load.get("id", item.id + "/boat"), load))
	return t


## A trailer put into the world by hand (tests, the ATV's button).
func put(kind: String, w: Vector2, yaw: float, load := {}) -> Trailer:
	var id := "trailer_%d" % (live.size() + used.size())
	while live.has(id) or used.has(id):
		id += "x"
	return _add({"id": id, "kind": kind, "yaw": yaw, "boat": load}, w)


## All it takes to put it back later.
func record(t: Trailer) -> Dictionary:
	return {"id": t.id, "kind": t.kind, "w": world.to_world(t.global_position), "y": t.global_position.y, "yaw": t.heading(), "basis": t.global_basis.orthonormalized(), "tug": t.tug_id,
		"boat": boats.record(t.boat, t.boat.name_id) if t.boat != null else {}}


## Everything somebody used, for the disk.
func kept() -> Array:
	var out := []
	for id: String in live:
		if live[id].touched or live[id].boat != null and live[id].boat.state.touched:
			out.append(record(live[id]))
	out.append_array(used.values())
	return out.map(func(r):
		var one: Dictionary = r.duplicate()
		if not one.boat.is_empty():
			one.boat = Boats.packed(one.boat)
		return one)


func restore(list: Array) -> void:
	for r: Dictionary in list:
		if not Trailer.KINDS.has(r.kind):
			continue
		var one := r.duplicate()
		if not one.boat.is_empty():
			one.boat = Boats.unpacked(one.boat)
		used[r.id] = one
