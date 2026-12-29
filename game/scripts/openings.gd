class_name Openings
extends RefCounted
## The front doors and the windows of every building: which are open, locked or broken, and how a
## person gets through them. What was done to them is remembered for as long as the game runs, also
## when the building is dropped and built again. EntryMenu is what the player sees of it.
##
## A window is one bay of a wall on one storey (see Facade). Its number counts the bays round the
## building; together with the storey that is its id, and its pixel in the texture the shaders read
## (window_state() in facade.gdshaderinc).

## What was done to a window, as in facade.gdshaderinc.
enum { SHUT, OPEN, BROKEN, CLEARED }

const OPENS := [Facade.HOUSE, Facade.SHUTTERS, Facade.PUNCHED, Facade.APARTMENT]     ## the others have fixed panes
## Of a hundred doors, how many are locked. Never one of a building you couldn't get into another way.
const LOCKED := {"house": 75, "garage": 75, "shed": 75, "hospital": 20, "capitol": 20, "police": 35}
const LOCKED_ELSE := 60
const LOCKED_GARAGE := 50            ## the doors for cars of garages, halls and fire stations
const LATCHED := 55                  ## of a hundred windows that open, how many are latched on the inside
const WIDE := 1024                   ## pixels of the texture: bays counted per building
const SLOTS := 16                    ## buildings in it, as in the shaders
const LEVELS := InteriorBuilder.MAX_FLOORS
const FRAME := 0.055
const PASS := 0.45                   ## the smallest hole somebody fits through, meters
const CLIMB := 1.75                  ## the highest sill somebody gets over, from their feet
const DOOR_THICK := 0.06
const PRYING := 10                   ## steps until a steel shutter gives way, see EntryMenu
const FAR_VIEW := 150.0              ## broken windows show this far away

var world: WorldStreamer
var turns := 0                       ## goes up with every door and window that is opened, closed or broken
var pried := {}                      ## "key:door" -> how far the player got with a steel shutter, 0 to PRYING. ThingsKept saves it.
var _known := {}                     ## "i_j_b" -> {"doors": {n: {"open", "locked", "tried"}}, "windows": {id: state}, "latches": {id: false}}
var _swinging: Array = []            ## [key, n]
var _image: Image
var _texture: ImageTexture
var _shown := []                     ## keys of the buildings in the texture, by slot
var _dirty := true
var _capsule := CapsuleShape3D.new()


func _init(streamer: WorldStreamer) -> void:
	world = streamer
	_image = Image.create_empty(WIDE, SLOTS * LEVELS, false, Image.FORMAT_R8)
	_texture = ImageTexture.create_from_image(_image)
	_capsule.radius = 0.35
	_capsule.height = 1.78


func texture() -> ImageTexture:
	return _texture


func _of(key: String) -> Dictionary:
	if not _known.has(key):
		_known[key] = {"doors": {}, "windows": {}, "latches": {}}
	return _known[key]


static func key_of(k: Vector2i, bi: int) -> String:
	return "%d_%d_%d" % [k.x, k.y, bi]


static func _chance(what: Array) -> int:
	return absi(hash(what)) % 100


# ------------------------------------------------------------------ doors

func _door(key: String, n: int) -> Dictionary:
	var doors: Dictionary = _of(key).doors
	if not doors.has(n):
		var kind: String = _plan(key).get("kind", "")
		var leaf := _leaf(key, n)
		var up: bool = leaf.has("bay") and leaf.get("up", false)         # nobody closed it
		var share: int = LOCKED_GARAGE if leaf.has("rolls") else int(LOCKED.get(kind, LOCKED_ELSE))
		var locked: bool = not up and _chance([key, n, "lock"]) < share
		if kind == SelfStorage.KIND and leaf.has("bay"):
			locked = leaf.has("bolted")             # (padlocks are seals, see is_sealed())
		doors[n] = {"open": up, "tried": false, "locked": locked}
	return doors[n]


func _plan(key: String) -> Dictionary:
	var it: Dictionary = world._interiors.get(key, {})
	return world.door_of(it.k, it.bi) if not it.is_empty() and world.is_loaded(it.k) else {}


func _leaf(key: String, n: int) -> Dictionary:
	var doors := InteriorBuilder.leaves(_plan(key))
	return doors[n] if n < doors.size() else {}


## Is it a door for cars, that rolls up?
func is_bay(key: String, n: int) -> bool:
	var doors := InteriorBuilder.leaves(_plan(key))
	return n < doors.size() and doors[n].has("bay")


func is_open(key: String, n: int) -> bool:
	return _door(key, n).open


func is_locked(key: String, n: int) -> bool:
	return _door(key, n).locked


## Has the player found out that it is locked?
func is_tried(key: String, n: int) -> bool:
	return _door(key, n).tried


## For keys, once there are any.
func set_locked(key: String, n: int, on: bool) -> void:
	_door(key, n).locked = on


## Open a door from one side of it. False when it is locked and stays shut.
func try_door(key: String, n: int, inside: bool) -> bool:
	var d := _door(key, n)
	d.tried = true
	if is_sealed(key, n):
		if not inside:
			return false
		unseal(key, n)
	if d.locked and not inside and (way_in(key, n) or _leaf(key, n).has("bolted")):
		return false
	d.locked = false
	set_door(key, n, true)
	return true


## Was this gun store locked up before anybody got in? Steel over its windows then, and before each door that wasn't pried open.
func is_store_sealed(key: String) -> bool:
	var it: Dictionary = world._interiors.get(key, {})
	var a := key.split("_")
	var k: Vector2i = it.k if not it.is_empty() else Vector2i(int(a[0]), int(a[1]))
	return world.is_loaded(k) and (world.building_of(k, int(a[2])).get("mcf", {}) as Dictionary).get("sealed", false)


func is_sealed(key: String, n: int) -> bool:
	var done := int(pried.get("%s:%d" % [key, n], 0))
	return done < PRYING and is_store_sealed(key) or done < SelfStorage.STEPS and has_padlock(key, n)


## The padlock on a storage unit. It is there until somebody pries it off.
func has_padlock(key: String, n: int) -> bool:
	return _leaf(key, n).has("padlock")


## How many steps with the pry bar it takes to get in there.
func steps(key: String, n: int) -> int:
	return SelfStorage.STEPS if has_padlock(key, n) else PRYING


## One step of prying. True when that was the last one.
func pry(key: String, n: int) -> bool:
	var id := "%s:%d" % [key, n]
	pried[id] = int(pried.get(id, 0)) + 1
	if int(pried[id]) < steps(key, n):
		return false
	unseal(key, n)
	return true


## The shutter goes up, and the door behind it was never locked.
func unseal(key: String, n: int) -> void:
	pried["%s:%d" % [key, n]] = PRYING
	_door(key, n).locked = false
	turns += 1
	StorageExterior.drop_padlock(world._interiors.get(key, {}), n)
	if not [key, n] in _swinging:
		_swinging.append([key, n])


## Broken down: it stays open for good.
func burst(key: String, n: int) -> void:
	if is_sealed(key, n):
		return
	var d := _door(key, n)
	d["burst"] = true
	d.locked = false
	set_door(key, n, true)


func is_burst(key: String, n: int) -> bool:
	return _door(key, n).get("burst", false)


func set_door(key: String, n: int, open: bool) -> void:
	if not open and is_burst(key, n):
		return
	_door(key, n).open = open
	turns += 1
	var it: Dictionary = world._interiors.get(key, {})
	if it.is_empty():
		return
	_solid(it, n, not open)
	if not [key, n] in _swinging:
		_swinging.append([key, n])


func _solid(it: Dictionary, n: int, on: bool) -> void:
	if it.get("door_shapes", []).size() > n and is_instance_valid(it.door_shapes[n]):
		it.door_shapes[n].disabled = not on


## Is somebody or something standing in the doorway?
func doorway_taken(key: String, n: int) -> bool:
	var it: Dictionary = world._interiors[key]
	var d: Dictionary = InteriorBuilder.leaves(_plan(key))[n]
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(InteriorBuilder.door_w(d) - 0.06, 1.8, 0.12)
	q.shape = box
	q.transform = (it.node as Node3D).global_transform * InteriorBuilder.door_box(d, 0.0)[0]
	q.collision_mask = 1
	for r in world.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if not r.collider is StaticBody3D:
			return true
	return false


## A building's inside was just built: give it solid doors, the way they were left.
func dress(key: String, it: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "Doors"
	body.add_to_group("doors")
	body.set_meta("key", key)            # its shapes are the doors, by number
	it["door_shapes"] = []
	it["shutters"] = {}
	var closed := is_store_sealed(key)
	BreakIns.leave(self, key, it, world.door_of(it.k, it.bi), _of(key))
	var doors := InteriorBuilder.leaves(world.door_of(it.k, it.bi))
	for n in doors.size():
		var d: Dictionary = doors[n]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var leaf := InteriorBuilder.door_box(d, 0.0)
		box.size = Vector3(leaf[1].x, leaf[1].y, DOOR_THICK)
		cs.shape = box
		cs.transform = leaf[0]
		var open: bool = _door(key, n).open if d.get("up", false) else _known.get(key, {}).get("doors", {}).get(n, {}).get("open", false)
		cs.disabled = open
		body.add_child(cs)
		it.door_shapes.append(cs)
		d.open = 1.0 if open else 0.0
		InteriorBuilder.swing(d, d.open)
		if closed and not d.get("up", false):
			it.shutters[n] = BreakIns.shutter(d, not is_sealed(key, n))
			it.node.add_child(it.shutters[n])
	it.node.add_child(body)
	if world.door_of(it.k, it.bi).get("kind", "") == SelfStorage.KIND:
		StorageExterior.hang_padlocks(it, doors, func(n: int) -> bool: return is_sealed(key, n))
	_dirty = true


## Its inside goes: from far away every door is shut, or you would look into nothing.
func undress(k: Vector2i, bi: int) -> void:
	if not world.is_loaded(k):
		return
	for d: Dictionary in InteriorBuilder.leaves(world.door_of(k, bi)):
		if d.has("mm") and d.open != 0.0:
			d.open = 0.0
			InteriorBuilder.swing(d, 0.0)


func animate(delta: float) -> void:
	for i in range(_swinging.size() - 1, -1, -1):
		var key: String = _swinging[i][0]
		var n: int = _swinging[i][1]
		var plan := _plan(key)
		if plan.is_empty() or world._interiors[key].node == null:
			_swinging.remove_at(i)
			continue
		var d: Dictionary = InteriorBuilder.leaves(plan)[n]
		var want := 1.0 if is_open(key, n) else 0.0
		d.open = move_toward(d.open, want, delta * (2.8 if not d.has("bay") else 0.7))
		InteriorBuilder.swing(d, smoothstep(0.0, 1.0, d.open))
		var roll: Node3D = (world._interiors[key].get("shutters", {}) as Dictionary).get(n)
		var rolling := false
		if roll != null and is_instance_valid(roll) and not is_sealed(key, n) and float(roll.get_meta("roll")) < 1.0:
			BreakIns.roll(roll, move_toward(roll.get_meta("roll"), 1.0, delta * 1.1))
			rolling = true
		if is_equal_approx(d.open, want) and not rolling:
			_swinging.remove_at(i)


# ------------------------------------------------------------------ windows

func state(w: Dictionary) -> int:
	return _known[w.key].windows.get(w.id, SHUT) if _known.has(w.key) else SHUT


func set_state(w: Dictionary, to: int) -> void:
	_of(w.key).windows[w.id] = to
	turns += 1
	_dirty = true


func opens(w: Dictionary) -> bool:
	return int(w.style) in OPENS


func is_latched(w: Dictionary) -> bool:
	return _chance([w.key, w.id, "latch"]) < LATCHED and _of(w.key).latches.get(w.id, true)


## Open a window from one side of it. False when it is latched and stays shut.
func try_window(w: Dictionary, inside: bool) -> bool:
	if is_latched(w) and not inside:
		return false
	_of(w.key).latches[w.id] = false
	set_state(w, OPEN)
	return true


## A wall of a building as Facade laid it out: {"key", "k", "q", "w", "look", "plan", "p0", "e", "in"}. Places in
## it are meters along the wall and above the ground floor.
func _wall(key: String, k: Vector2i, plan: Dictionary, ring: PackedVector2Array, area: float, q: int) -> Dictionary:
	var p0 := ring[q]
	var e := (ring[(q + 1) % ring.size()] - p0).normalized()
	return {"key": key, "k": k, "q": q, "w": plan.facade.walls[q], "look": plan.facade, "plan": plan, "p0": p0, "e": e,
		"in": Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)}


## The window at a place in a wall, or {}. `pad`: as much beside it still counts.
static func window_at(wall: Dictionary, x: float, y: float, pad := 0.0) -> Dictionary:
	var w: Dictionary = wall.w
	var look: Dictionary = wall.look
	var level := floori(y / float(look.storey))
	if int(w.n) == 0 or level < int(w.from) or level < 0 or level >= mini(look.floors, LEVELS):
		return {}
	var style: int = w.g if level == 0 else w.u
	if not Facade.is_glass(style):
		return {}
	var bw: float = w.bw
	var bay := floori((x - Facade.MARGIN) / bw)
	var number := int(w.first) + bay
	if bay < 0 or bay >= int(w.n) or number >= WIDE:
		return {}
	var size := Facade.window_size(style, bw, look.storey)
	var axis := Facade.MARGIN + (bay + 0.5) * bw
	var up := y - level * float(look.storey)
	if absf(x - axis) > size.x * 0.5 + pad or up < size.y - pad or up > size.z + pad:
		return {}
	for l: Dictionary in (wall.plan as Dictionary).get("links", []):
		if l.has("gate") and int(l.q) == int(wall.q) and int(l.k) == level:
			var bays := Hospital.gate_bays(w, l)
			if axis > bays[0] and axis < bays[1]:
				return {}            # a way to a jet bridge took its place
	if level == 0:
		for d: Dictionary in InteriorBuilder.all_doors(wall.plan):
			if int(d.q) != int(wall.q):
				continue
			var s: float = d.s
			if Facade.runs(wall.w):
				if x > s and x < s + InteriorBuilder.door_w(d) and up < InteriorBuilder.door_h(d):
					return {}
			elif axis + bw * 0.5 > s + 0.002 and axis - bw * 0.5 < s + InteriorBuilder.door_w(d) - 0.002:
				return {}            # the door took its place, see Facade.pieces
	var out := wall.duplicate()
	out.merge({"type": "window", "id": level * WIDE + number, "bay": bay, "level": level, "style": style, "size": size, "axis": axis,
		"z": float(look.floor) + level * float(look.storey)})
	return out


## Is there glass, a hole or a frame at a place in a window? As part_at() in facade.gdshaderinc, but shards
## count as a hole. x: from its axis, y: above the storey's floor.
static func part_at(w: Dictionary, now: int, x: float, y: float) -> String:
	var size: Vector3 = w.size
	if absf(x) > size.x * 0.5 - FRAME or y < size.y + FRAME or y > size.z - FRAME:
		return "frame"
	if now == SHUT:
		return "glass"
	if now == OPEN:
		if int(w.style) == Facade.APARTMENT:
			return "hole" if x > 0.07 else ("frame" if x > -0.03 else "glass")
		var mid := (size.y + size.z) * 0.5
		return "hole" if y < mid - 0.09 else ("frame" if y < mid + 0.025 else "glass")
	return "hole"


## The holes somebody could get through in a window in this state: Rect2s, x from its axis, y above the storey's
## floor. The one nearest to x = `at` first.
static func holes(w: Dictionary, now: int, at := 0.0) -> Array:
	var size: Vector3 = w.size
	var half := size.x * 0.5 - FRAME
	var y0 := size.y + FRAME
	var y1 := size.z - FRAME
	var style: int = w.style
	if style in [Facade.ARCHED, Facade.BARRED]:
		y1 = size.z - size.x * 0.5
	var spans := [[-half, half]]
	if now == SHUT or style == Facade.BARRED:
		return []
	if now == OPEN:
		if style == Facade.APARTMENT:
			spans = [[0.07, half]]
		else:
			y1 = (size.y + size.z) * 0.5 - 0.09
	else:
		# The posts that stay, as in facade.gdshaderinc.
		var posts := []
		match style:
			Facade.APARTMENT:
				posts = [0.0]
			Facade.OFFICE, Facade.SCHOOL:
				var n := maxi(roundi(size.x / 1.15), 1)
				posts = range(1, n).map(func(i): return -size.x * 0.5 + size.x * i / n)
			Facade.HIGH, Facade.GLASSHOUSE:
				posts = range(0, ceili(size.x / 0.73)).map(func(i): return -size.x * 0.5 + (i + 0.5) * 0.73)
		for p: float in posts:
			spans = InteriorBuilder._cut(spans, p - 0.03, p + 0.03)
	if int(w.level) == 0:
		for d: Dictionary in InteriorBuilder.all_doors(w.plan):
			if int(d.q) == int(w.q):
				var s: float = float(d.s) - float(w.axis)
				spans = InteriorBuilder._cut(spans, s - 0.04, s + InteriorBuilder.door_w(d) + 0.04)
	var out := []
	for s: Array in spans:
		if float(s[1]) - float(s[0]) >= PASS and y1 - y0 >= PASS:
			out.append(Rect2(s[0], y0, float(s[1]) - float(s[0]), y1 - y0))
	out.sort_custom(func(a, b): return absf(a.get_center().x - at) < absf(b.get_center().x - at))
	return out


## The outside walls of a building that has an inside.
func _walls(key: String) -> Array:
	var it: Dictionary = world._interiors[key]
	if not it.has("walls"):
		var plan := _plan(key)
		var ring := InteriorBuilder._ring(world._loaded[it.k].data.vec.buildings[it.bi])
		var area := InteriorBuilder._signed_area(ring)
		# (What is under the seats of a stadium has no windows of its own.)
		it["walls"] = [] if plan.facade.walls.is_empty() else range(ring.size()).map(func(q): return _wall(key, it.k, plan, ring, area, q))
	return it.walls


## A place in a window, in the scene. x from its axis, y above the storey's floor, `into` meters into the building.
func place(w: Dictionary, x: float, y: float, into := 0.0) -> Vector3:
	var p: Vector2 = w.p0 + (w.e as Vector2) * (float(w.axis) + x) + (w.in as Vector2) * into
	return (world._loaded[w.k].node as Node3D).position + Vector3(p.x, float(w.z) + y, p.y)


static func _flat(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y)


# ------------------------------------------------------------------ what is looked at

func _built(it: Dictionary) -> bool:
	return it.node != null and is_instance_valid(it.node) and int(it.get("floors", 0)) > 0 and world.is_loaded(it.k)


## The door or window somebody at `eye` looking along `dir` means, or {}. With "hit" (where, in the scene), "far"
## and "inside" (which side of it they are on).
func find(eye: Vector3, dir: Vector3, reach: float, skip: Array[RID]) -> Dictionary:
	var best := {}
	var best_at := reach
	for key: String in world._interiors:
		var it: Dictionary = world._interiors[key]
		if not _built(it):
			continue
		var from := world.to_tile(it.k, eye)
		var plan := world.door_of(it.k, it.bi)
		if WorldStreamer._rect_dist(plan.bb, Vector2(from.x, from.z)) > reach:
			continue
		var doors := InteriorBuilder.leaves(plan)
		for n in doors.size():
			var d: Dictionary = doors[n]
			if Vector2(from.x, from.z).distance_to(d.c) > reach + InteriorBuilder.door_w(d) + 0.3:
				continue
			var side: float = (Vector2(from.x, from.z) - Vector2(d.c)).dot(d.in)
			for open: float in ([0.0, 1.0] if is_open(key, n) else [0.0]):
				var leaf := InteriorBuilder.door_box(d, open)
				var back: Transform3D = (leaf[0] as Transform3D).affine_inverse()
				var size := Vector3(leaf[1].x, leaf[1].y, 0.10)
				var box := AABB(size * -0.5, size).grow(0.04)
				var hit: Variant = box.intersects_segment(back * from, back * (from + dir * reach))
				if hit == null:
					continue
				var at := (back * from).distance_to(hit)
				if at < best_at:
					best_at = at
					# An open doorway only counts when there is nothing better to do there.
					best = {"type": "door", "key": key, "k": it.k, "n": n, "door": d, "inside": side > 0.0, "weak": is_open(key, n) and open == 0.0}
		for wall: Dictionary in ([] if is_store_sealed(key) else _walls(key)):
			if int(wall.w.n) == 0:
				continue
			var inward := _flat(wall.in)
			var off := (from - _flat(wall.p0)).dot(inward)
			var speed := dir.dot(inward)
			if off * speed >= 0.0 or -off / speed >= best_at:
				continue
			var p := from + dir * (-off / speed)
			var x := (p - _flat(wall.p0)).dot(_flat(wall.e))
			if x < 0.0 or x > float(wall.w.seg):
				continue
			var w := window_at(wall, x, p.y - float(wall.look.floor), 0.12)
			if w.is_empty() or int(w.level) >= int(it.floors):
				continue
			best_at = -off / speed
			best = w
			best.inside = off > 0.0
			best.x = clampf(x - float(w.axis), -float(w.size.x) * 0.5, float(w.size.x) * 0.5)
	if best.is_empty():
		return {}
	best.hit = eye + dir * best_at
	best.far = best_at
	if _hidden(eye, best.hit, skip):
		return {}
	return best


## Walls hide things. Furniture right in front of a window doesn't: you reach over it.
func _hidden(eye: Vector3, at: Vector3, skip: Array[RID]) -> bool:
	var far := eye.distance_to(at)
	if far < 0.12:
		return false
	var r := _ray(eye, eye.lerp(at, 1.0 - 0.10 / far), skip)
	return not r.is_empty() and not ((r.collider as Node).is_in_group("furniture") and (r.position as Vector3).distance_to(at) < 1.2)


func _ray(a: Vector3, b: Vector3, skip: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1, skip)
	q.hit_back_faces = true
	return world.get_world_3d().direct_space_state.intersect_ray(q)


# ------------------------------------------------------------------ getting through

## How to get through a window that is in state `now`: {"hole": its middle, "low": its lower edge, "way": the direction,
## "feet": where to stand on the other side, "drop": how far down that is}, all in the scene, or {} if there is no way.
func way_through(w: Dictionary, now: int, inward: bool, at := 0.0, skip: Array[RID] = []) -> Dictionary:
	var way := _flat(w.in) * (1.0 if inward else -1.0)
	for hole: Rect2 in holes(w, now, at):
		# With a big pane there is a choice of places: the one looked at, or else to its sides.
		var x0 := hole.position.x + 0.3
		var x1 := hole.end.x - 0.3
		var mid := clampf(at, x0, x1) if x1 > x0 else hole.get_center().x
		var tries := [mid]
		for off: float in [0.45, -0.45, 0.9, -0.9]:
			if mid + off > x0 and mid + off < x1:
				tries.append(mid + off)
		var height := minf(hole.size.y * 0.5, 0.75)
		for x: float in tries:
			var middle := place(w, x, hole.position.y + height)
			var feet: Variant = _landing(w, middle, way, inward, skip)
			if feet != null:
				var low := place(w, x, hole.position.y)
				return {"hole": middle, "low": low.y, "way": way, "feet": feet, "drop": low.y - (feet as Vector3).y}
	return {}


## Somewhere to stand on the other side: the floor rather than on furniture, near rather than far.
func _landing(w: Dictionary, middle: Vector3, way: Vector3, inward: bool, skip: Array[RID]) -> Variant:
	var space := world.get_world_3d().direct_space_state
	var along := _flat(w.e)
	var floor_y := place(w, 0.0, 0.0).y
	var deep := 1.5 if inward else 60.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule
	q.collision_mask = 1
	q.exclude = skip
	var second: Variant = null
	for far: float in [0.6, 0.8, 1.05, 1.35, 1.7, 2.1]:
		for off: float in [0.0, 0.35, -0.35, 0.75, -0.75]:
			var over := middle + way * far + along * off
			if not _ray(middle + way * 0.03, over, skip).is_empty():
				continue
			var under := _ray(over, over + Vector3.DOWN * (over.y - floor_y + deep), skip)
			if under.is_empty() or (under.normal as Vector3).y < 0.5:
				continue
			var feet: Vector3 = under.position
			q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (0.95 + 0.35 * (1.0 / maxf((under.normal as Vector3).y, 0.5) - 1.0)))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			if not inward or absf(feet.y - floor_y) < 0.12:
				return feet
			if second == null:
				second = feet
	return second


## Could somebody standing outside get in another way, to the rooms behind door n? A door is only locked if so: through some
## window, or for a door for cars through the door for people, which has to let them in if no window does.
func way_in(key: String, n: int) -> bool:
	var plan := _plan(key)
	if is_bay(key, n) and (plan.get("units", []) as Array).is_empty() and InteriorBuilder.all_doors(plan).any(func(d): return not d.has("bay")):
		return true
	return not entry_window(key, n).is_empty()


## Such a window, with "from" (where to stand outside) and "way" (see way_through()), or {}.
func entry_window(key: String, n: int) -> Dictionary:
	var it: Dictionary = world._interiors.get(key, {})
	if it.is_empty() or not _built(it) or is_store_sealed(key):
		return {}
	var plan := _plan(key)
	var unit := -1
	for u in (plan.units as Array).size():
		if int(plan.units[u].door) == n:
			unit = u
	var walls := _walls(key)
	var door: Vector2 = InteriorBuilder.leaves(plan)[n].c
	var list: Array = it.get("windows", []).filter(func(e): return unit < 0 or int(e.unit) == unit)
	list.sort_custom(func(a, b): return door.distance_squared_to(a.c) < door.distance_squared_to(b.c))
	for e: Dictionary in list:
		var w := window_at(walls[e.q], e.x, e.y)
		if w.is_empty():
			continue
		var now := state(w) if state(w) >= BROKEN else BROKEN
		var out := way_through(w, now, false)
		if out.is_empty() or float(out.drop) > CLIMB:
			continue
		var into := way_through(w, now, true)
		if into.is_empty():
			continue
		w.from = out.feet
		w.way = into
		return w
	return {}


# ------------------------------------------------------------------ bullets and blades

## The window with this place of the scene in it, or {}; with "x" and "y" as for part_at().
func window_near(at: Vector3) -> Dictionary:
	var k := world.tile_of(world.to_world(at))
	if not world.is_loaded(k):
		return {}
	var p3 := world.to_tile(k, at)
	var p := Vector2(p3.x, p3.z)
	var plans: Array = world._loaded[k].doors
	for bi in plans.size():
		var plan: Dictionary = plans[bi]
		if plan.is_empty() or not (plan.bb as Rect2).grow(0.1).has_point(p) or not plan.has("facade"):
			continue
		var ring := InteriorBuilder._ring(world._loaded[k].data.vec.buildings[bi])
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > 0.04:
				continue
			var wall := _wall(key_of(k, bi), k, plan, ring, InteriorBuilder._signed_area(ring), q)
			var x := (p - a).dot(wall.e)
			var w := window_at(wall, x, p3.y - float(plan.facade.floor))
			if w.is_empty():
				continue
			if is_store_sealed(wall.key):
				return {}                # behind steel
			w.x = x - float(w.axis)
			w.y = at.y - place(w, 0.0, 0.0).y
			return w
	return {}


## What something that hits a building here meets: {"part": "glass" or "hole", "window"} or {} (a wall, a frame, a door).
func pane_at(at: Vector3) -> Dictionary:
	var w := window_near(at)
	if w.is_empty():
		return {}
	var part := part_at(w, state(w), w.x, w.y)
	return {} if part == "frame" else {"part": part, "window": w}


## Break a window's glass. True if there was any left to break.
func smash(w: Dictionary) -> bool:
	if state(w) >= BROKEN:
		return false
	set_state(w, BROKEN)
	return true


# ------------------------------------------------------------------ for the shaders

## The buildings to show in the texture, by slot: those with an inside, and others near with something broken.
func shown(open: Array) -> Array:
	var out := open.slice(0, SLOTS)
	if out.size() == SLOTS or world.target == null:
		return out
	var here := world.to_world(world.target.global_position)
	var more := []
	for key: String in _known:
		if key in out or (_known[key].windows as Dictionary).is_empty():
			continue
		var a := key.split("_")
		var k := Vector2i(int(a[0]), int(a[1]))
		if not world.is_loaded(k) or int(a[2]) >= world._loaded[k].doors.size():
			continue
		var dist := WorldStreamer._rect_dist(world.door_of(k, int(a[2])).get("bb", Rect2(1e6, 1e6, 0, 0)), world._local(k, here))
		if dist < FAR_VIEW:
			more.append([dist, key])
	more.sort_custom(func(a, b): return a[0] < b[0])
	for e: Array in more.slice(0, SLOTS - out.size()):
		out.append(e[1])
	return out


## Draw the state of these buildings' windows into the texture, if anything changed.
func paint(keys: Array) -> void:
	if not _dirty and keys == _shown:
		return
	_dirty = false
	_shown = keys.duplicate()
	_image.fill(Color.BLACK)
	for slot in keys.size():
		var windows: Dictionary = _known[keys[slot]].windows if _known.has(keys[slot]) else {}
		for id: int in windows:
			_image.set_pixel(id % WIDE, slot * LEVELS + id / WIDE, Color(float(windows[id]) / 255.0, 0, 0))
	_texture.update(_image)


func is_dirty() -> bool:
	return _dirty
