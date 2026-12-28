class_name Stash
extends Node3D
## What lies in furniture, cars and on the ground, and the player can take or put there. Every container has the same
## things in it in every game (CarLoot), until somebody took them.

const PILE_LB := 400.0

var world: WorldStreamer
var cars: Cars
var carry: Carry
var contents := {}                   ## key of a container -> its things
var piles: Array[Dictionary] = []    ## things on the ground: a container each (see Searcher), with "w" and "node"
static var _heap: ArrayMesh


func setup(world_: WorldStreamer, cars_: Cars, carry_: Carry) -> void:
	world = world_
	cars = cars_
	carry = carry_
	world.origin_shifted.connect(func(by: Vector3):
		for p in piles:
			p.node.position -= by)


## The things in a container, a list to change.
func of(c: Dictionary) -> Array:
	if c.has("items"):
		return c.items
	var key: String = c.key
	if not contents.has(key):
		contents[key] = CarLoot.in_container(c)
	_keys(c, contents[key])
	return contents[key]


## Is this where the key of a car outside was put?
func _keys(c: Dictionary, list: Array) -> void:
	var house := String(c.key).get_slice("/", 0)
	if CarLoot.key_place(c) == 0:
		return
	for r: Dictionary in cars.keys_in(house):
		var all: Array = world._interiors.get(house, {}).get("containers", [])
		if CarLoot.place_of_key(r.id, all) == c.key:
			var s := cars.state_of(r)
			list.append(CarLoot.key(s))
			s.key_at = "found"
			s.touched = true


## For Searcher: what lies on the ground within `far` of somebody.
func near(eye: Vector3, far: float) -> Array:
	var out := []
	for p in piles:
		var n: Node3D = p.node
		if n.global_position.distance_to(eye) < far + 1.0:
			out.append([p, n.global_transform])
	return out


## Puts something on the ground beside `at`, with what lies there already.
func put_down(it: Dictionary, at: Vector3) -> void:
	for p in piles:
		if (p.node as Node3D).global_position.distance_to(at) < 1.6:
			Items.add(p.items, it)
			return
	if _heap == null:
		var kit := MeshKit.new()
		var card := Color(0.50, 0.39, 0.25)
		kit.box(MeshKit.CLOTH, card, Vector3(0, 0.16, 0), Vector3(0.52, 0.32, 0.38))
		for side: float in [-1.0, 1.0]:
			kit.box(MeshKit.CLOTH, card * 1.12, Vector3(side * 0.33, 0.33, 0), Vector3(0.18, 0.012, 0.36), Basis(Vector3.BACK, side * 0.5))
		kit.box(MeshKit.CLOTH, Color(0.16, 0.16, 0.17), Vector3(0.05, 0.31, 0.02), Vector3(0.34, 0.08, 0.26), Basis(Vector3.UP, 0.3))
		_heap = kit.commit()
	var n := MeshInstance3D.new()
	n.mesh = _heap
	n.visibility_range_end = 90.0
	add_child(n)
	var g := world.surface_at(world.to_world(at), at.y + 0.6)
	n.position = Vector3(at.x, float(g[0]) if not g.is_empty() else at.y, at.z)
	n.rotation.y = randf() * TAU
	piles.append({"name": "things on the ground", "lb": PILE_LB, "key": "pile:%d" % piles.size(), "room": "", "box": AABB(Vector3(-0.3, 0, -0.25), Vector3(0.6, 0.42, 0.5)),
		"at": Transform3D.IDENTITY, "items": [it], "node": n})


## Takes away the box of a pile that has nothing left in it.
func tidy() -> void:
	for p: Dictionary in piles.duplicate():
		if (p.items as Array).is_empty():
			p.node.queue_free()
			piles.erase(p)
