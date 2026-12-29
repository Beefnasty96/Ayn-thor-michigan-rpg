class_name Laid
extends Node
## What somebody put down. It stays where and how it was put, nothing pushes it and nothing falls: as in Project Zomboid. It is kept
## by map tile, so it is there again when one comes back.
## Each is {"it": the item, "at": where in its tile, "light": see light_at(), "lit": how bright it is there, "home": key of the building
## whose basement it is in} and, while somebody is near, "node".
## What lies in the back of a truck or in the bed of a pickup belongs to that car (CarState.load), "car" says which, and "at" is where it is
## in the car. It rides along on a node of its own that follows the car, whether that is real or only drawn (Cars). Boats do the same, see
## BoatLoad: "car" is then "boat/" and the name of the boat.
## Lamps that are on (items with "shines", see Gear) have a light of their own: the nearest LAMPS of them shine.
## Whole pieces of furniture (items with "made") lie here, too: those have "props" and "containers", so that they can be searched, and
## things taken from them or put on them, like any other furniture. They are something to bump into.

const SHOW := 34.0                   ## seen from this far, and three times that for big things
const NEAR := 110.0                  ## has a node up to here
const AROUND := [0.55, 0.8, 1.05, 1.3, 1.6, 0.3]      ## how far from the feet things are dropped

const LAMPS := 6                     ## so many of them are lit at a time ...
const GLOW := 45.0                   ## ... and only this close

signal changed

var world: WorldStreamer
var player: Player
var list := {}                       ## Vector2i -> Array of what lies there
var stash: Stash
var riding := {}                     ## id of a car -> the node its load is on
var _timer := 0.0
var _lamps := []                     ## [OmniLight3D, ...]


func setup(world_: WorldStreamer, player_: Player) -> void:
	world = world_
	player = player_


func count() -> int:
	return list.values().reduce(func(sum, l): return sum + l.size(), 0)


## Everything there is around here: what lies in tiles, and in cars.
func _all() -> Array:
	var out := []
	for k: Vector2i in list:
		out.append_array(list[k])
	for id: String in riding:
		out.append_array(load_of(id))
	return out


func load_of(car: String) -> Array:
	if BoatLoad.is_boat(car):
		var b := boat(car)
		return [] if b == null else b.cargo()
	var r: Dictionary = stash.cars.records.get(car, {})
	return [] if r.is_empty() or r.state == null else r.state.load


## The boat that goes by this, on the water or on a trailer, or null if nobody is near enough for it to be there.
func boat(car: String) -> Boat:
	var name_ := car.trim_prefix(BoatLoad.SIGN)
	var b: Variant = stash.boats.live.get(name_)
	if b == null:
		for t: Trailer in stash.trailers.live.values():
			if t.boat != null and t.boat.name_id == name_:
				b = t.boat
	return b if is_instance_valid(b) and not (b as Node).is_queued_for_deletion() else null


## The car or boat somebody bumps into here: what it goes by, or "".
static func ride_of(collider: Object) -> String:
	if collider != null and collider.has_meta("ride"):
		return collider.get_meta("ride")     # furniture that stands on it
	var b := BoatLoad.boat_of(collider)
	return Cars.id_of(collider) if b == null else BoatLoad.sign_of(b)


## It weighs more or less now.
func _reloaded(car: String) -> void:
	if not BoatLoad.is_boat(car):
		stash.cars.changed(car)
		return
	var b := boat(car)
	if b != null:
		b.reload()


## Where a car or a boat is in the scene, or null.
func frame_of(car: String) -> Variant:
	if BoatLoad.is_boat(car):
		var b := boat(car)
		return null if b == null or not b.is_inside_tree() else b.global_transform.orthonormalized()
	var cars := stash.cars
	if cars.live.has(car) and is_instance_valid(cars.live[car]):
		return (cars.live[car] as Car).global_transform
	var r: Dictionary = cars.records.get(car, {})
	return null if r.is_empty() or r.basis == null else Transform3D(r.basis, world.to_scene(r.w, r.y))


## The places in a car or a boat where things can stand, in its space.
func rooms_in(car: String) -> Array:
	if BoatLoad.is_boat(car):
		var ship := boat(car)
		return [] if ship == null else BoatLoad.rooms(ship.id)
	var kind: String = stash.cars.records[car].kind
	return [CarCatalog.hold(kind), CarCatalog.loft(kind)].filter(func(b): return (b as AABB).has_volume())


## Where the foot of something is in the scene.
func place_of(r: Dictionary) -> Transform3D:
	if r.has("burner"):
		return r.at
	if r.has("car"):
		return (frame_of(r.car) as Transform3D) * (r.at as Transform3D)
	for k: Vector2i in list:
		if world.is_loaded(k) and list[k].any(func(o): return is_same(o, r)):
			return (world._loaded[k].node as Node3D).global_transform * (r.at as Transform3D)
	return r.at


## Puts it somewhere in the scene: its foot is at the origin of `where`, its front looks along its z.
## car: it goes into the back of this one.
func put(it: Dictionary, where: Transform3D, car := "") -> Dictionary:
	if it.has("heat"):
		it["up"] = true                      # a camp stove is opened, ready to use
	if car != "":
		var frame: Variant = frame_of(car)
		if frame == null:
			return {}
		var here := {"it": it, "at": (frame as Transform3D).affine_inverse() * where, "car": car}
		if BoatLoad.is_boat(car):
			here.merge({"light": "out", "lit": 1.0})
			boat(car).cargo().append(here)
		else:
			var s := stash.cars.state_of(stash.cars.records[car])
			here.merge(_light_in(s.kind))
			s.load.append(here)
			s.touched = true
		_holder(car)
		_show(Vector2i.ZERO, here)
		_reloaded(car)
		changed.emit()
		return here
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


## A bed is open, the back of a van is not.
static func _light_in(kind: String) -> Dictionary:
	return {"light": "out", "lit": 1.0} if CarCatalog.shape(kind).form == "pickup" else {"light": "roof", "lit": 0.55}


## Takes it up again. (A pot may stand on a burner, see Hearths.)
func take(r: Dictionary) -> Dictionary:
	if r.has("burner"):
		return stash.hearths.lift_pot(r)
	var there := place_of(r) if r.it.has("heat") else Transform3D.IDENTITY
	var it := _take(r)
	if it.has("heat"):
		it.erase("up")
		stash.hearths.fold(it, there, r.get("car", ""))
	return it


## Something looks different now.
func again(r: Dictionary) -> void:
	_hide(r)
	if r.has("car"):
		_show(Vector2i.ZERO, r)
		return
	for k: Vector2i in list:
		if world.is_loaded(k) and list[k].any(func(o): return is_same(o, r)):
			_show(k, r)
			return


func _take(r: Dictionary) -> Dictionary:
	if r.has("car"):
		var here := load_of(r.car)
		for q in here.size():
			if is_same(here[q], r):
				here.remove_at(q)
				_hide(r)
				_reloaded(r.car)
				changed.emit()
				return r.it
		return {}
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
	if r.it.has("made"):
		_furnish(k, r)
		return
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
	(riding[r.car] if r.has("car") else world._loaded[k].node).add_child(mi)
	r["node"] = mi
	r["lamps"] = dark


## A piece of furniture is made here the way a room full of it is (HomeFurnish.build).
func _furnish(k: Vector2i, r: Dictionary) -> void:
	var it: Dictionary = r.it
	var m := StorageMaker.new()
	m.sack = Ransack.again(it.made)
	m.make(FurnitureCatalog.design(it.made.d), it.made.s, it.made.l, Transform3D.IDENTITY, it.made.r)
	for n in m.containers.size():
		m.containers[n].merge({"key": str(n), "room": "", "owner": it}, true)
	var props := Props.of(m, stash.gone.get(it.f, {}), stash.less.get(it.f, {}))
	for c: Dictionary in m.containers:
		c["key"] = "%s/%s" % [it.f, c.key]
	var shape: ConcavePolygonShape3D = null
	if not m.solid.is_empty():
		shape = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(m.solid)
	props.meshes = [m.main.mesh(), m.fine.mesh(), m.shadow.mesh() if r.light in ["room", "dark"] else null]
	props.shape = shape
	var node := FurnitureStreamer._node({"main": props.meshes[0], "fine": props.meshes[1], "shadow": props.meshes[2], "shape": shape})
	var far := SHOW * clampf((it.made.s as Vector3).length() / 0.4, 0.6, 3.0 if not Gear.tent(FurnitureCatalog.design(it.made.d)) else 5.0)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", false, false):
		if mi.name == "Main":
			mi.visibility_range_end = far
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r.light == "out" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name != "Shadow" and r.light != "room":
			mi.material_override = WorldAssets.loose_material()
			mi.set_instance_shader_parameter("lit", 0.6 if r.light == "dark" else r.lit)
	node.transform = (r.at as Transform3D) * ItemLooks.foot_of(it.made)
	(riding[r.car] if r.has("car") else world._loaded[k].node).add_child(node)
	r["node"] = node
	r["lamps"] = null
	r["props"] = props
	r["containers"] = m.containers
	if r.has("car"):
		for b: Node in node.find_children("*", "StaticBody3D", false, false):
			b.set_meta("ride", r.car)
		_loosen(r.car)


static func material(look: Dictionary, light: String) -> Material:
	if look.mat != null:
		return look.mat
	return WorldAssets.furniture_material() if light == "room" else WorldAssets.loose_material()


func _hide(r: Dictionary) -> void:
	if r.has("node"):
		if is_instance_valid(r.node):
			r.node.queue_free()
		r.erase("node")
	r.erase("props")
	r.erase("containers")


## Nodes come and go with the tiles and the player.
func _process(delta: float) -> void:
	_timer -= delta
	if world == null or stash == null:
		return
	for id: String in riding:
		_follow(id)
	_flames()
	if _timer > 0.0:
		return
	_timer = 0.3
	_shine()
	var made := 0
	_loads(made)
	for k: Vector2i in list:
		if not world.is_loaded(k):
			for r: Dictionary in list[k]:
				r.erase("node")
				r.erase("props")
				r.erase("containers")
			continue
		var p := world.to_tile(k, player.global_position)
		for r: Dictionary in list[k]:
			var far := (r.at as Transform3D).origin.distance_to(p)
			var there: bool = r.has("node") and is_instance_valid(r.node) and not r.node.is_queued_for_deletion()
			if there and (far > NEAR * 1.2 or (r.light == "dark" and not r.it.has("made") and r.lamps != _dark(r.home))):
				_hide(r)
			elif not there and far < NEAR and made < 8:
				_show(k, r)
				made += 1 if r.has("node") else 0


# ------------------------------------------------------------------ lamps

## It was switched on or off: it looks different now.
func relight(it: Dictionary) -> void:
	for r: Dictionary in _all():
		if is_same(r.it, it):
			_hide(r)                     # (shown again in a moment, with its glass bright or dark)
			_timer = 0.0
	_shine()
	changed.emit()


## The nearest lamps that are on shine, also those the player has in their hands or on them.
func _shine() -> void:
	if player == null or not player.is_inside_tree():
		return
	var all := []
	for r: Dictionary in _all():
		if not r.it.has("shines"):
			continue
		var l := Gear.light(r.it)
		if l.is_empty() or (r.has("car") and frame_of(r.car) == null):
			continue
		var p := place_of(r) * Vector3(0, l[3] + 0.06, 0)
		var far := p.distance_to(player.global_position)
		if far < GLOW:
			all.append([far, p, l])
	for it: Dictionary in stash.carry.list:
		var l := Gear.light(it)
		if not l.is_empty():
			all.append([0.0, player.global_position + Vector3.UP * 0.95 - player.global_basis.z * 0.45 + player.global_basis.x * 0.25, l])
			break
	all.sort_custom(func(a, b): return a[0] < b[0])
	while _lamps.size() < mini(all.size(), LAMPS):
		var o := OmniLight3D.new()
		o.shadow_enabled = false
		o.light_specular = 0.2
		o.omni_attenuation = 1.1
		add_child(o)
		_lamps.append(o)
	for q in _lamps.size():
		var o: OmniLight3D = _lamps[q]
		o.visible = q < all.size()
		if o.visible:
			o.global_position = all[q][1]
			o.omni_range = all[q][2][0]
			o.light_color = all[q][2][2]
			o.light_energy = all[q][2][1]
			o.set_meta("carried", all[q][0] == 0.0)


## What is carried moves along.
func _flames() -> void:
	for o: OmniLight3D in _lamps:
		if o.visible and o.get_meta("carried", false):
			o.global_position = player.global_position + Vector3.UP * 0.95 - player.global_basis.z * 0.45 + player.global_basis.x * 0.25


# ------------------------------------------------------------------ riding along

func _holder(car: String) -> Node3D:
	if not riding.has(car):
		var n := Node3D.new()
		n.name = "Load_" + car.replace(":", "_").replace(".", "_")
		n.top_level = true
		add_child(n)
		riding[car] = n
		_follow(car)
	return riding[car]


## The load goes where its car goes.
func _follow(car: String) -> void:
	var frame: Variant = frame_of(car)
	if frame != null:
		(riding[car] as Node3D).global_transform = frame


## A car must not bump into its own load, and the load is only in the way of others while the car stands.
func _loosen(car: String) -> void:
	if BoatLoad.is_boat(car):
		_loosen_on(boat(car))
		return
	var c: Car = stash.cars.live.get(car)
	var stands: bool = c == null or not is_instance_valid(c) or (c.rider == null and c.linear_velocity.length() < 0.3)
	if c != null and is_instance_valid(c):
		c.load_bodies.clear()
	for r: Dictionary in load_of(car):
		if not r.has("node") or not is_instance_valid(r.node) or not r.it.has("made"):
			continue
		for b: StaticBody3D in (r.node as Node).find_children("*", "StaticBody3D", false, false):
			b.collision_layer = 1 if stands else 0
			if c != null and is_instance_valid(c):
				c.add_collision_exception_with(b)
				c.load_bodies.append(b.get_rid())


## The same for a boat, which may be on a trailer behind a car.
func _loosen_on(b: Boat) -> void:
	if b == null:
		return
	var under: Array[Vehicle] = [b]
	var t: Trailer = (b as MotorBoat).trailer as Trailer if b is MotorBoat else null
	if t != null:
		under.append(t)
		if t.tug != null:
			under.append(t.tug)
	var stands := b.rider == null and b.hauler == null and (b.linear_velocity.length() < 0.3 if t == null else t.freeze and not t.busy())
	if t != null:
		t.load_bodies.clear()
	for r: Dictionary in b.cargo():
		if not r.has("node") or not is_instance_valid(r.node) or not r.it.has("made"):
			continue
		for body: StaticBody3D in (r.node as Node).find_children("*", "StaticBody3D", false, false):
			body.collision_layer = 1 if stands else 0
			for v: Vehicle in under:
				v.add_collision_exception_with(body)
			if t != null:
				t.load_bodies.append(body.get_rid())


## Boats around with something on them: [what they go by, ...]
func _ships() -> Array:
	var all: Array = stash.boats.live.values()
	for t: Trailer in stash.trailers.live.values():
		if t.boat != null:
			all.append(t.boat)
	return all.filter(func(b): return not b.cargo().is_empty() and b.global_position.distance_to(player.global_position) < NEAR).map(func(b): return BoatLoad.sign_of(b))


## The loads of the cars and boats around come and go with the player.
func _loads(made: int) -> void:
	var cars := stash.cars
	for id: String in riding.keys():
		if load_of(id).is_empty():
			(riding[id] as Node).queue_free()
			riding.erase(id)
	# (Not all there are: that can be thousands.)
	var ids := riding.keys()
	for r: Dictionary in cars.around(world.to_world(player.global_position), NEAR):
		if r.state != null and not (r.state as CarState).load.is_empty() and not riding.has(r.id):
			ids.append(r.id)
	for id: String in _ships():
		if not riding.has(id):
			ids.append(id)
	for id: String in ids:
		var load := load_of(id)
		if load.is_empty():
			continue
		var frame: Variant = frame_of(id)
		var far: float = INF if frame == null else (frame as Transform3D).origin.distance_to(player.global_position)
		if far > NEAR * 1.2:
			if riding.has(id):
				for r: Dictionary in load:
					_hide(r)
				(riding[id] as Node).queue_free()
				riding.erase(id)
			continue
		if far > NEAR and not riding.has(id):
			continue
		_holder(id)
		for r: Dictionary in load:
			if made < 4 and not (r.has("node") and is_instance_valid(r.node)):
				r["car"] = id
				_show(Vector2i.ZERO, r)
				made += 1
		_loosen(id)


## What is in a moved piece of furniture got heavier or lighter.
func heavier(it: Dictionary) -> void:
	for id: String in riding:
		if load_of(id).any(func(r): return is_same(r.it, it)):
			_reloaded(id)
			return


## Pounds a car carries in the back, and how many it can.
static func room_in(s: CarState) -> Array:
	return [Items.weight_of(s.trunk) + s.load_weight(), float(s.info().trunk)]


# ------------------------------------------------------------------ furniture among it, for WorldStreamer

## The moved pieces of furniture that are there, near a point: [[it here, Transform3D of its left back corner in the scene], ...]
func pieces_near(at: Vector3, within: float) -> Array:
	var out := []
	for r: Dictionary in _all():
		if r.has("props") and r.has("node") and is_instance_valid(r.node):
			var there: Transform3D = (r.node as Node3D).global_transform
			var q := there.affine_inverse() * at
			if q.distance_to(q.clamp(Vector3.ZERO, r.it.made.s)) < within + 0.15:
				out.append([r, there])
	return out


func containers_near(at: Vector3, within: float) -> Array:
	var out := []
	for e: Array in pieces_near(at, within):
		for c: Dictionary in e[0].containers:
			var q := (e[1] as Transform3D).affine_inverse() * at
			if q.distance_to(q.clamp((c.box as AABB).position, (c.box as AABB).end)) < within:
				out.append([c, e[1] * (c.at as Transform3D)])
	return out


func things_near(at: Vector3, within: float) -> Array:
	var out := []
	for e: Array in pieces_near(at, within):
		for t: Array in (e[0].props as Props).near((e[1] as Transform3D).affine_inverse() * at, within):
			out.append([t[0], e[1] * (t[0].at as Transform3D), e[0].it.f])
	return out


## Where a line meets it: as FurnitureStreamer.surface(), with "laid" instead of "home", and "car".
func surface(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	for e: Array in pieces_near(from, from.distance_to(to)):
		var back := (e[1] as Transform3D).affine_inverse()
		var hit := (e[0].props as Props).surface(back * from, back * to)
		if hit.is_empty():
			continue
		var p: Vector3 = e[1] * (hit.position as Vector3)
		if best.is_empty() or from.distance_squared_to(p) < from.distance_squared_to(best.position):
			best = {"position": p, "normal": (e[1] as Transform3D).basis * (hit.normal as Vector3), "laid": e[0], "car": e[0].get("car", "")}
	return best


# ------------------------------------------------------------------ finding it

## [[what lies there, where its foot is in the scene], ...] within reach of a point. Without the pieces of furniture.
func near(at: Vector3, within: float) -> Array:
	var out: Array = stash.hearths.pots_near(at, within) if stash != null and stash.hearths != null else []
	var c := world.tile_of(world.to_world(at))
	var groups := []
	for k: Vector2i in list:
		if absi(k.x - c.x) <= 1 and absi(k.y - c.y) <= 1 and world.is_loaded(k):
			groups.append([list[k], (world._loaded[k].node as Node3D).global_transform])
	for id: String in riding:
		groups.append([load_of(id), (riding[id] as Node3D).global_transform])
	for g: Array in groups:
		var p := (g[1] as Transform3D).affine_inverse() * at
		for r: Dictionary in g[0]:
			var there: Transform3D = r.at
			if r.it.has("made") or there.origin.distance_squared_to(p) > (within + 2.0) * (within + 2.0):
				continue
			var box: AABB = ItemLooks.of(r.it).box
			var q := there.affine_inverse() * p
			if q.distance_to(q.clamp(box.position, box.end)) < within:
				out.append([r, (g[1] as Transform3D) * there])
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
			# On a boat it stays on board.
			var ship := "" if g.is_empty() else ride_of(g.collider)
			if g.is_empty() or (g.normal as Vector3).y < 0.7 or not BoatLoad.is_boat(ship) and (g.collider is Vehicle or ship != ""):
				continue
			var p: Vector3 = on_ground(g.position) if ship == "" and light_at(g.position).light == "out" else g.position
			var free := there.all(func(o): return Vector2(o[1].origin.x - p.x, o[1].origin.z - p.z).length() > half * 0.8 + maxf(ItemLooks.of(o[0].it).box.size.x, ItemLooks.of(o[0].it).box.size.z) * 0.4 or absf(o[1].origin.y - p.y) > 0.5)
			var where := Transform3D(tilt(g.normal, a + PI), p)
			if spare.is_empty():
				spare = {"at": where, "car": ship}
			if free:
				return not put(it, where, ship).is_empty()
	return not put(it, spare.get("at", Transform3D(Basis(Vector3.UP, yaw), feet)), spare.get("car", "")).is_empty()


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
