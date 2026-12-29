class_name Passages
extends RefCounted
## Fire doors between the wings of a hospital (see Hospital) and the pieces of a tall building (see Skywalks). Wings are open to each other, but only the ones around the
## player have an inside: where the next one isn't built yet, or has no such floor, a double door is shut in the opening.
## It opens by itself, meaning it goes, once there is something behind it.

const DOOR := Color(0.72, 0.70, 0.65, Skins.STEEL / 255.0)
const PLATE := Color(0.62, 0.64, 0.65, Skins.GALVANIZED / 255.0)
const PANE := Color(0.12, 0.15, 0.17, Skins.STEEL / 255.0)
const RED := Color(0.74, 0.12, 0.10, Skins.PAINT / 255.0)

var world: WorldStreamer
var _made := {}                    ## width in centimeters -> [what HomeFurnish.build() returns, BoxShape3D]


## Look at every hospital wing that has an inside, after one was built or dropped.
func update(interiors: Dictionary) -> void:
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if it.get("floors", 0) == 0 or not is_instance_valid(it.node) or not world.is_loaded(it.k):
			continue
		var plan := world.door_of(it.k, it.bi)
		if not plan.has("links"):
			continue
		if not it.has("shut"):
			it["shut"] = {}
		var b := world.building_of(it.k, it.bi)
		var id: String = b.hosp.id if b.has("hosp") else b.ways.id
		for n in plan.links.size():
			var l: Dictionary = plan.links[n]
			if l.has("gate"):
				continue                   # out to a jet bridge
			for k in range(l.k, mini(l.k + l.n, it.floors)):
				var name := "%d_%d" % [n, k]
				var shut := k - int(l.k) >= _open_floors(interiors, l, id)
				if shut and not it.shut.has(name):
					it.shut[name] = _door(l, float(plan.floor) + k * Hospital.step(plan))
					it.node.add_child(it.shut[name])
				elif not shut and it.shut.has(name):
					it.shut[name].queue_free()
					it.shut.erase(name)


## How many of the floors that an opening is on can be walked onto behind it, from the lowest.
func _open_floors(interiors: Dictionary, l: Dictionary, from: String) -> int:
	if not world.is_loaded(l.tile):
		return 0
	var bi := world.wing_of(l.tile, l.to)
	var other: Dictionary = interiors.get("%d_%d_%d" % [l.tile.x, l.tile.y, bi], {})
	if other.is_empty() or other.get("floors", 0) == 0 or not is_instance_valid(other.node):
		return 0
	for o: Dictionary in world.door_of(l.tile, bi).get("links", []):
		if o.to == from and o.first != l.first and o.n == l.n:
			return clampi(int(other.floors) - int(o.k), 0, l.n)
	return 0


func _door(l: Dictionary, y: float) -> Node3D:
	var w: float = l.w
	var size := roundi(w * 100.0)
	if not _made.has(size):
		_made[size] = _make(w)
	var into: Vector2 = l.in
	var out := StaticBody3D.new()
	out.name = "FireDoor"
	# (Its left side at the left as you come from inside, that is with its front to the room.)
	out.transform = Transform3D(Basis(Vector3(into.y, 0, -into.x), Vector3.UP, Vector3(into.x, 0, into.y)), Vector3(l.c.x + into.x * 0.02, y, l.c.y + into.y * 0.02))
	out.add_child(FurnitureStreamer._node(_made[size][0]))
	var shape := CollisionShape3D.new()
	shape.shape = _made[size][1]
	shape.position = Vector3(0, Hospital.LINK_H * 0.5, 0)
	out.add_child(shape)
	return out


static func _make(w: float) -> Array:
	var m := FurnitureKit.new()
	var h := Hospital.LINK_H
	for turn in 2:
		m.inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
			for e: float in [-1.0, 1.0]:
				var x0 := minf(0.006 * e, w * 0.5 * e)
				var x1 := maxf(0.006 * e, w * 0.5 * e)
				m.box(x0, x1, 0.01, h, 0.0, 0.03, DOOR, FurnitureKit.ALL & ~FurnitureKit.BACK)
				m.box(x0 + 0.02, x1 - 0.02, 0.03, 0.42, 0.03, 0.034, PLATE, FurnitureKit.FRONT)
				m.box(x0 + 0.06, x1 - 0.06, 0.98, 1.08, 0.03, 0.09, PLATE, FurnitureKit.ALL & ~FurnitureKit.BACK)
				var c := lerpf(x0, x1, 0.5) - e * minf(0.18, w * 0.12)
				m.box(c - 0.09, c + 0.09, 1.22, 1.95, 0.03, 0.036, PANE, FurnitureKit.FRONT)
			m.box(-w * 0.5, w * 0.5, 2.06, 2.16, 0.03, 0.036, RED, FurnitureKit.FRONT))
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, 0.10)
	return [{"main": m.main.mesh(), "fine": m.fine.mesh(), "shadow": m.shadow.mesh(), "shape": null, "containers": []}, shape]
