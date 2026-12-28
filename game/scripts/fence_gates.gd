class_name FenceGates
extends Node
## Gates in fences, and the doors of tents, campers and cabins on campgrounds: look at one from close by and X (E on a keyboard) opens or closes it. And getting over
## fences: way_over() finds the way, Player climbs it (A / Space in front of a fence).
## What is open stays open until the game closes. Gates only stop somebody while the player is near.

const FAR := 2.4                 ## from the eyes, meters
const NEAR := 26.0
const HIGHEST := 2.3             ## fence somebody gets over, from the feet
const LOWEST := 0.5              ## less is a jump

var player: Player
var world: WorldStreamer
var searcher: Searcher
var entry: EntryMenu
var target := {}                 ## the gate looked at, or {}
var opened := {}                 ## id -> which way (1 or -1)
var _live := {}                  ## id -> {"g", "body", "at" (0 closed to 1 open)}
var _timer := 0.0


func setup(player_: Player, world_: WorldStreamer, searcher_: Searcher, entry_: EntryMenu) -> void:
	player = player_
	world = world_
	searcher = searcher_
	entry = entry_
	player.fences = self


## What to write at the bottom of the screen, "" for nothing.
func prompt(pad: bool) -> String:
	if target.is_empty():
		return ""
	return "%s   %s the %s" % ["X" if pad else "E", "Close" if opened.has(target.id) else "Open", target.get("word", "gate")]


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	for id: int in _live:
		var it: Dictionary = _live[id]
		var to := 1.0 if opened.has(id) else 0.0
		if it.at != to and is_instance_valid(it.body):
			it.at = move_toward(it.at, to, delta * 2.2)
			_place(it)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.1
	_gather()
	target = {} if player.vehicle != null or player.flying or player.climbing() else look(player.eyes(), -player.camera.global_basis.z)


## Gates around the player become solid, the others are only drawn.
func _gather() -> void:
	var here := player.global_position
	var keep := {}
	for g: Dictionary in world.gates_near(here, NEAR):
		keep[g.id] = true
		if _live.has(g.id) and is_instance_valid(_live[g.id].body) and is_same(_live[g.id].g, g):
			continue
		_drop(g.id)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(g.a.distance_to(g.b), g.high, 0.06)
		shape.shape = box
		body.add_child(shape)
		body.collision_layer = FenceKit.OPEN_LAYER if g.kind in FenceKit.OPEN else FenceKit.SOLID_LAYER
		body.collision_mask = 0
		if not g.has("swing"):
			body.add_to_group("fences")
		if g.kind in FenceKit.BOARDS or g.get("roll", false):
			body.add_to_group("boards")
		(g.node as Node3D).add_child(body)
		_live[g.id] = {"g": g, "body": body, "at": 1.0 if opened.has(g.id) else 0.0}
		if opened.has(g.id):
			g.side = opened[g.id]
		_place(_live[g.id])
	for id: int in _live.keys():
		if not keep.has(id):
			_drop(id)


func _drop(id: int) -> void:
	if _live.has(id):
		if is_instance_valid(_live[id].body):
			_live[id].body.queue_free()
		_live.erase(id)


func _place(it: Dictionary) -> void:
	var g: Dictionary = it.g
	if g.has("swing"):
		# The door of a cabin, camper or tent (Campgrounds): in nobody's way while it is open.
		(g.mm as MultiMesh).set_instance_transform(g.index, Campgrounds.door_place(g, smoothstep(0.0, 1.0, it.at)))
		it.body.transform = Campgrounds.door_place(g, it.at if not g.roll else 0.0) * Transform3D(Basis.IDENTITY, Vector3(g.a.distance_to(g.b) * 0.5, float(g.high) * 0.5, 0.0))
		it.body.get_child(0).disabled = it.at > 0.0
		return
	var at := FenceKit.gate_place(g, smoothstep(0.0, 1.0, it.at))
	(g.mm as MultiMesh).set_instance_transform(g.index, at)
	it.body.transform = Transform3D(at.basis.orthonormalized(), at * Vector3(0.5, 0.5, 0.0))


## The gate somebody at `eye` looking along `dir` means, or {}.
func look(eye: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var best_at := FAR
	for id: int in _live:
		var it: Dictionary = _live[id]
		if not is_instance_valid(it.body):
			continue
		var back: Transform3D = it.body.global_transform.affine_inverse()
		var size: Vector3 = (it.body.get_child(0).shape as BoxShape3D).size + Vector3(0.1, 0.5, 0.2)
		var from := -size * 0.5
		size.y = maxf(size.y, 2.2)                # looking straight ahead over a low one counts too
		var hit: Variant = AABB(from, size).intersects_segment(back * eye, back * (eye + dir * FAR))
		if hit == null and it.g.has("swing") and opened.has(id):
			# The empty doorway counts as well as the leaf.
			back = ((it.g.node as Node3D).global_transform * (it.g.at as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(size.x * 0.5 - 0.05, size.y * 0.5 - 0.25, 0.0))).affine_inverse()
			hit = AABB(from, size).intersects_segment(back * eye, back * (eye + dir * FAR))
		if hit == null:
			continue
		var at := (back * eye).distance_to(hit)
		if at < best_at:
			var q := PhysicsRayQueryParameters3D.create(eye, eye + dir * at, 1, [player.get_rid(), it.body.get_rid()])
			var wall := player.get_world_3d().direct_space_state.intersect_ray(q)
			if wall.is_empty() or (wall.position as Vector3).distance_to(eye) > at - 0.25:
				best_at = at
				best = it.g
	return best


func toggle(g: Dictionary) -> void:
	# Both leaves of a wide gate move together.
	for id: int in _live.keys():
		var o: Dictionary = _live[id].g
		if id != g.id and (o.b as Vector2).distance_to(g.b) > 0.05:
			continue
		if opened.has(id):
			opened.erase(id)
			continue
		# Away from the player.
		var p: Vector3 = (o.node as Node3D).to_local(player.global_position)
		var d: Vector2 = o.b - o.a
		var side := -1 if Vector2(-d.y, d.x).dot(Vector2(p.x, p.z) - o.a) > 0.0 else 1
		o.side = side
		opened[id] = side


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or target.is_empty() or entry.is_open() or searcher.is_open():
		return
	if not searcher.target.is_empty() or entry.wins(INF):
		return
	toggle(target)
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ over the fence

## The way over the fence right in front of the player, for Player.climb(), or {}.
func way_over() -> Dictionary:
	var feet := player.global_position
	var ahead := -player.global_basis.z
	var top := 0.0
	var first := {}
	var y := 0.35
	while y < HIGHEST + 0.15:
		var hit := _ray(feet + Vector3.UP * y, feet + Vector3.UP * y + ahead * 1.05, 1 | FenceKit.OPEN_LAYER)
		if hit.is_empty():
			if not first.is_empty():
				break
		elif not (hit.collider as Node).is_in_group("fences"):
			return {}
		else:
			top = y + 0.1
			if first.is_empty():
				first = hit
		y += 0.1
	if first.is_empty() or top < LOWEST or top > HIGHEST:
		return {}
	var over: Vector3 = first.normal
	over.y = 0.0
	over = over.normalized()
	if over.dot(ahead) < 0.0:
		over = -over
	if over.dot(ahead) < 0.45:
		return {}
	var at := Vector3(first.position.x, feet.y + top, first.position.z)
	# Room for the head above it, and for the feet behind it.
	if not _ray(at + Vector3.UP * 0.45 - over * 0.5, at + Vector3.UP * 0.45 + over * 0.6, 1).is_empty():
		return {}
	for far: float in [0.75, 1.1, 1.5]:
		var from := at + over * far + Vector3.UP * 0.3
		var ground := _ray(from, from + Vector3.DOWN * 5.5, 1)
		if ground.is_empty():
			continue
		var spot: Vector3 = ground.position + Vector3.UP * 0.05
		if player.fits(spot):
			return {"way": over, "hole": at + Vector3.UP * 0.5, "feet": spot, "low": at.y}
	return {}


func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, [player.get_rid()])
	q.hit_back_faces = true
	return player.get_world_3d().direct_space_state.intersect_ray(q)
