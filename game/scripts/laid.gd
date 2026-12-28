class_name Laid
extends Node
## What somebody put down. It stays where and how it was put, nothing pushes it and nothing falls: as in Project Zomboid. It is kept
## by map tile, so it is there again when one comes back.
## Each is {"it": the item, "at": where in its tile, "light": see light_at(), "lit": how bright it is there, "home": key of the building
## whose basement it is in} and, while somebody is near, "node".

const SHOW := 34.0                   ## seen from this far, and three times that for big things
const NEAR := 110.0                  ## has a node up to here
const AROUND := [0.55, 0.8, 1.05, 1.3, 1.6, 0.3]      ## how far from the feet things are dropped

signal changed

var world: WorldStreamer
var player: Player
var list := {}                       ## Vector2i -> Array of what lies there
var _timer := 0.0


func setup(world_: WorldStreamer, player_: Player) -> void:
	world = world_
	player = player_


func count() -> int:
	return list.values().reduce(func(sum, l): return sum + l.size(), 0)


## Puts it somewhere in the scene: its foot is at the origin of `where`, its front looks along its z.
func put(it: Dictionary, where: Transform3D) -> Dictionary:
	var k := world.tile_of(world.to_world(where.origin))
	if not world.is_loaded(k):
		return {}
	var node: Node3D = world._loaded[k].node
	var r := {"it": it, "at": node.global_transform.affine_inverse() * where}
	r.merge(light_at(where.origin))
	if not list.has(k):
		list[k] = []
	list[k].append(r)
	_show(k, r)
	changed.emit()
	return r


## Takes it up again.
func take(r: Dictionary) -> Dictionary:
	for k: Vector2i in list:
		for q in list[k].size():
			if is_same(list[k][q], r):
				list[k].remove_at(q)
				if list[k].is_empty():
					list.erase(k)
				_hide(r)
				changed.emit()
				return r.it
	return {}


# ------------------------------------------------------------------ what it looks like there

## How light it is at a place in the scene: "room", "dark" (a basement or bunker with lamps of its own, "home" says whose), "roof" (no
## sky over it: "lit" is how much of the day gets in) or "out".
func light_at(p: Vector3) -> Dictionary:
	for id: String in world.under.rooms:
		var b: Dictionary = world.under.rooms[id]
		if b.get("dark") != null and world.is_loaded(b.k):
			var at := world.to_tile(b.k, p)
			if world.under.holds(p) and (b.bb as Rect2).grow(0.5).has_point(Vector2(at.x, at.z)):
				return {"light": "dark", "home": id, "lit": 1.0}
	if world.under.holds(p):
		return {"light": "roof", "lit": clampf(world.under.light_at(p), 0.05, 1.0)}
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.08, p + Vector3.DOWN * 1.5, 1)
	q.exclude = [player.get_rid()]
	q.hit_back_faces = true
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	var n: Node = r.collider if not r.is_empty() else null
	while n != null and n != world:
		var name_ := String(n.name)
		if name_ == "Cellar" or name_ == "Below":
			for key: String in world._interiors:
				var it: Dictionary = world._interiors[key]
				if it.node != null and is_instance_valid(it.node) and (it.node as Node).is_ancestor_of(n):
					return {"light": "dark", "home": key, "lit": 1.0}
		if name_.begins_with("Interior_"):
			return {"light": "room", "lit": 1.0}
		if name_.begins_with("Barn"):
			return {"light": "roof", "lit": 0.4}
		n = n.get_parent()
	var day := world.daylight_at(p + Vector3.UP * 0.1)
	return {"light": "out", "lit": 1.0} if day > 0.97 else {"light": "roof", "lit": clampf(day, 0.05, 1.0)}


func _dark(home: String) -> Material:
	var it: Dictionary = world.under.rooms.get(home, world._interiors.get(home, {}))
	return it.get("dark")


func _show(k: Vector2i, r: Dictionary) -> void:
	var look := ItemLooks.of(r.it)
	var mi := MeshInstance3D.new()
	var dark: Material = _dark(r.get("home", "")) if r.light == "dark" else null
	if r.light == "dark" and dark == null:
		mi.free()
		return                               # its basement isn't there yet
	if dark != null and look.mat == null:
		mi.mesh = ItemLooks.moved(look, r.at)          # these lamps shine by the place in the tile
		mi.material_override = dark
	else:
		mi.mesh = look.mesh
		mi.transform = (r.at as Transform3D) * (look.turn as Transform3D)
		mi.material_override = material(look, r.light)
		if look.mat == null and r.light != "room":
			mi.set_instance_shader_parameter("lit", r.lit)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r.light == "out" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SHOW * clampf((look.box as AABB).size.length() / 0.4, 0.6, 3.0)
	world._loaded[k].node.add_child(mi)
	r["node"] = mi
	r["lamps"] = dark


static func material(look: Dictionary, light: String) -> Material:
	if look.mat != null:
		return look.mat
	return WorldAssets.furniture_material() if light == "room" else WorldAssets.loose_material()


func _hide(r: Dictionary) -> void:
	if r.has("node"):
		if is_instance_valid(r.node):
			r.node.queue_free()
		r.erase("node")


## Nodes come and go with the tiles and the player.
func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or world == null or list.is_empty():
		return
	_timer = 0.3
	var made := 0
	for k: Vector2i in list:
		if not world.is_loaded(k):
			for r: Dictionary in list[k]:
				r.erase("node")
			continue
		var p := world.to_tile(k, player.global_position)
		for r: Dictionary in list[k]:
			var far := (r.at as Transform3D).origin.distance_to(p)
			var there: bool = r.has("node") and is_instance_valid(r.node) and not r.node.is_queued_for_deletion()
			if there and (far > NEAR * 1.2 or (r.light == "dark" and r.lamps != _dark(r.home))):
				_hide(r)
			elif not there and far < NEAR and made < 8:
				_show(k, r)
				made += 1 if r.has("node") else 0


# ------------------------------------------------------------------ finding it

## [[what lies there, where its foot is in the scene], ...] within reach of a point.
func near(at: Vector3, within: float) -> Array:
	var out := []
	var c := world.tile_of(world.to_world(at))
	for k: Vector2i in list:
		if absi(k.x - c.x) > 1 or absi(k.y - c.y) > 1 or not world.is_loaded(k):
			continue
		var p := world.to_tile(k, at)
		for r: Dictionary in list[k]:
			var there: Transform3D = r.at
			if there.origin.distance_squared_to(p) > (within + 2.0) * (within + 2.0):
				continue
			var box: AABB = ItemLooks.of(r.it).box
			var q := there.affine_inverse() * p
			if q.distance_to(q.clamp(box.position, box.end)) < within:
				out.append([r, world._loaded[k].node.global_transform * there])
	return out


## Puts it on the floor around somebody's feet where there is room. Returns whether there was any place.
func drop(it: Dictionary, feet: Vector3, yaw := 0.0) -> bool:
	var look := ItemLooks.of(it)
	var size: Vector3 = (look.box as AABB).size
	var half := maxf(size.x, size.z) * 0.5
	var there := near(feet, 2.6)
	var space := player.get_world_3d().direct_space_state
	var spare := {}
	for ring: float in AROUND:
		for q in 9:
			# In front first, then to both sides.
			var a := yaw + (q + 1) / 2 * (0.7 if q % 2 == 0 else -0.7)
			var way := Vector3(-sin(a), 0, -cos(a))
			var to := feet + way * (ring + half * 0.5)
			var wall := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.5, to + way * half + Vector3.UP * 0.5, 1, [player.get_rid()])
			wall.hit_back_faces = true
			if not space.intersect_ray(wall).is_empty():
				continue
			var down := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.5, to + Vector3.DOWN * 1.2, 1, [player.get_rid()])
			var g := space.intersect_ray(down)
			if g.is_empty() or (g.normal as Vector3).y < 0.7 or g.collider is Vehicle:
				continue
			var p: Vector3 = on_ground(g.position) if light_at(g.position).light == "out" else g.position
			var free := there.all(func(o): return Vector2(o[1].origin.x - p.x, o[1].origin.z - p.z).length() > half * 0.8 + maxf(ItemLooks.of(o[0].it).box.size.x, ItemLooks.of(o[0].it).box.size.z) * 0.4 or absf(o[1].origin.y - p.y) > 0.5)
			var where := Transform3D(tilt(g.normal, a + PI), p)
			if spare.is_empty():
				spare["at"] = where
			if free:
				return not put(it, where).is_empty()
	return not put(it, spare.get("at", Transform3D(Basis(Vector3.UP, yaw), feet))).is_empty()


## The ground is drawn a little differently from what one collides with.
func on_ground(p: Vector3) -> Vector3:
	var g := world.surface_at(world.to_world(p), p.y + 0.3)
	return Vector3(p.x, g[0], p.z) if not g.is_empty() and absf(float(g[0]) - p.y) < 0.12 else p


## Upright on a slope, its front turned to `yaw`.
static func tilt(up: Vector3, yaw: float) -> Basis:
	var b := Basis(Vector3.UP, yaw)
	if up.y > 0.9995:
		return b
	return Basis(Quaternion(Vector3.UP, up.normalized())) * b
