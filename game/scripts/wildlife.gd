class_name Wildlife
extends Node3D
## The animals around the player: puts them where they live (Habitat), lets them go about their day, run, climb and fly from
## whoever comes too close, draws them, and has them hit, bleed and die. X takes the meat of what lies there.

signal said(what: String)
signal took(what: Dictionary)            ## {"kind", "name", "lb"}

const MOST := 150
const PATCHES_AT_ONCE := 1               ## new ones per frame
const KEEP := 90.0                       ## meters more before a patch is given up
const REACH := 2.7
const BLOOD := 220
## From how many meters they are scared by a shot; other noises are smaller, see hear().
const HEARS := {"deer": 210.0, "game": 130.0, "flock": 190.0, "song": 80.0, "squirrel": 60.0, "rabbit": 40.0, "hen": 45.0}
const LIES := 1200.0                     ## seconds
const WHERE := {"brain": "head", "head": "face", "neck": "neck", "vitals": "heart and lungs", "body": "chest", "gut": "belly", "rump": "hindquarters", "leg": "leg"}
const PERCHES := ["dove", "starling", "redwing", "bluebird", "sparrow", "robin", "crow", "pigeon", "goldfinch"]

var player: Player
var world: WorldStreamer
var bullets: Bullets
var rivals: Array = []                   ## who else wants the X button: they have wins(), is_open() or a target
var animals: Array[Animal] = []
var bag := {}                            ## what was hunted: name -> [how many, pounds]
var target: Animal                       ## a dead one within reach
var busy := {}                           ## {"n", "left", "of"} while somebody is at work with the knife
var settle := true                       ## false: nobody new comes (tests)
var cost := [0.0, 0.0, 0.0]              ## milliseconds of the last frame: places, life, drawing

var _patches := {}                       ## Vector2i -> {"groups": [...], "near": are the small ones there}
var _flocks := {}                        ## the chickens of farms and who circles in the sky: [what, which] -> {"at"}
var _killed := {}                        ## [patch, group, number] -> true
var _crowds := {}                        ## number of the kind -> MultiMeshInstance3D
var _scares: Array = []                  ## [place, how loud: 1 is somebody who walks]
var _scan := 0.0
var _watch := 0.0
var _frame := 0
var _queue: Array = []
var _blood: MultiMesh
var _blood_at := 0
var _speakers: Array[AudioStreamPlayer3D] = []
var _was := Vector3.INF
var _pace := 0.0
var _flyover := 90.0
var _look := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player_: Player, world_: WorldStreamer, bullets_: Bullets, rivals_ := []) -> void:
	player = player_
	world = world_
	bullets = bullets_
	rivals = rivals_
	_rng.randomize()
	WildlifeModels.load_all()
	WildlifeSound.names()
	add_to_group("wildlife")
	add_to_group("ears")
	world.origin_shifted.connect(_shift)
	_blood = MultiMesh.new()
	_blood.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.material = _red()
	_blood.mesh = quad
	_blood.instance_count = BLOOD
	_blood.visible_instance_count = 0
	_blood.custom_aabb = WildlifeModels.FULL
	var g := MultiMeshInstance3D.new()
	g.name = "Blood"
	g.multimesh = _blood
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	for _q in 7:
		var s := AudioStreamPlayer3D.new()
		s.unit_size = 9.0
		s.max_distance = 260.0
		add_child(s)
		_speakers.append(s)


func _shift(shift: Vector3) -> void:
	for n in animals:
		n.p -= shift
		n.goal -= shift
		if n.tree.has("at"):
			n.tree = n.tree.duplicate()
			n.tree.at -= shift
	var seen := {}
	for n in animals:
		if not seen.has(n.herd.id):
			seen[n.herd.id] = true
			n.herd.home -= shift
	for q in _blood.visible_instance_count:
		var t := _blood.get_instance_transform(q)
		t.origin -= shift
		_blood.set_instance_transform(q, t)
	if _was != Vector3.INF:
		_was -= shift


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	delta = minf(delta, 0.1)
	var t0 := Time.get_ticks_usec()
	_frame += 1
	_scan -= delta
	if _scan <= 0.0 and settle:
		_scan = 0.6
		_plan()
	for _q in PATCHES_AT_ONCE:
		if not _queue.is_empty():
			_open(_queue.pop_front())
	_watch -= delta
	if _watch <= 0.0:
		_watch = 0.2
		_find_scares(0.2)
	_flyover -= delta
	if _flyover <= 0.0 and settle:
		_flyover = _rng.randf_range(170.0, 420.0)
		fly_over()
	if _crowds.size() < WildlifeModels.all.size():
		for k in WildlifeModels.all.size():              # one per frame, before anybody is there
			if not _crowds.has(k):
				_crowd(k)
				break
	var t1 := Time.get_ticks_usec()
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else player.global_position
	var planes: Array[Plane] = []
	if cam != null:
		planes = cam.get_frustum()
	var shown: Array = []
	for n in animals:
		var d := n.p.distance_to(eye)
		var seen := _in_view(planes, n, d)
		n.owed += delta
		var every := (1 if d < 60.0 else 2 if d < 150.0 else 3) if seen else 5
		if (_frame + n.number) % every == 0:
			_live(n, n.owed, d)
			n.animate(n.owed)
			n.owed = 0.0
		if seen and not n.gone:
			shown.append(n)
	for q in range(animals.size() - 1, -1, -1):
		if animals[q].gone:
			animals[q].herd.all.erase(animals[q])
			animals.remove_at(q)
	var t2 := Time.get_ticks_usec()
	_draw(shown)
	_aim(delta)
	var t3 := Time.get_ticks_usec()
	cost = [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0]


# ------------------------------------------------------------------ who is there

## Everybody there is, at once (tests and pictures).
func settle_now() -> void:
	_plan()
	while not _queue.is_empty():
		_open(_queue.pop_front())
	_find_scares(0.2)


func clear() -> void:
	animals.clear()
	_patches.clear()
	_flocks.clear()
	_queue.clear()


func _plan() -> void:
	var here := world.to_world(player.global_position)
	var far := Habitat.FAR
	for c: Vector2i in _patches.keys():
		var d := ((Vector2(c) + Vector2(0.5, 0.5)) * Habitat.PATCH).distance_to(here)
		if d > far + KEEP or not world.has_surface((Vector2(c) + Vector2(0.5, 0.5)) * Habitat.PATCH):
			_close(c, false)
			_patches.erase(c)
		elif d > Habitat.NEAR + KEEP * 0.6 and _patches[c].near:
			_close(c, true)
			_patches[c].near = false
	_queue.clear()
	var lo := Vector2i(((here - Vector2(far, far)) / Habitat.PATCH).floor())
	var hi := Vector2i(((here + Vector2(far, far)) / Habitat.PATCH).floor())
	var list := []
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			var d := ((Vector2(c) + Vector2(0.5, 0.5)) * Habitat.PATCH).distance_to(here)
			if d < far and (not _patches.has(c) or not _patches[c].near and d < Habitat.NEAR):
				list.append([d, c])
	list.sort_custom(func(a, b): return a[0] < b[0])
	_queue = list.map(func(e): return e[1])
	_farm_people(here)
	_sky_people(here)
	for n in animals:                                    # somebody travelled across the state
		if n.p.distance_squared_to(player.global_position) > 2.6e6:
			n.gone = true


func _open(c: Vector2i) -> void:
	var d := ((Vector2(c) + Vector2(0.5, 0.5)) * Habitat.PATCH).distance_to(world.to_world(player.global_position))
	if not _patches.has(c):
		var l := Habitat.look(world, c)
		if l.is_empty():
			return
		_patches[c] = {"groups": Habitat.people(l, c), "near": false}
		for q in _patches[c].groups.size():
			if not _patches[c].groups[q].near:
				bring(_patches[c].groups[q], [c, q])
	if d < Habitat.NEAR and not _patches[c].near:
		_patches[c].near = true
		for q in _patches[c].groups.size():
			if _patches[c].groups[q].near:
				bring(_patches[c].groups[q], [c, q])


## The animals of a patch go, but not those that lie there dead.
func _close(c: Vector2i, only_near: bool) -> void:
	for n in animals:
		if n.herd.patch is Array and n.herd.patch[0] is Vector2i and n.herd.patch[0] == c and n.alive() and (not only_near or n.herd.near):
			n.gone = true


## Puts a group where it belongs. group: as from Habitat.people(); `id`: which it is.
func bring(group: Dictionary, id: Array) -> Dictionary:
	var at := world.to_scene(group.at, 0.0)
	var herd := {"id": id, "patch": id, "near": group.near, "all": [], "home": at, "roam": 10.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(group.seed)
	for q in group.kinds.size():
		var seed_ := rng.randi()
		var angle := rng.randf() * TAU
		var far := sqrt(rng.randf())
		if _killed.has([id, q]) or animals.size() >= MOST:
			continue
		var n := Animal.new(group.kinds[q], seed_)
		n.number = q
		n.herd = herd
		var spread: float = {"deer": 5.0, "squirrel": 8.0, "rabbit": 4.0, "hen": 3.4, "game": 4.0, "song": 5.0, "flock": 6.0, "flutter": 4.0}.get(n.manner, 4.0)
		if n.key in ["heron", "crane"]:
			spread = 3.0
		if group.kinds.size() > 8:
			spread *= 1.7
		herd.roam = {"deer": 22.0, "squirrel": 11.0, "rabbit": 9.0, "hen": 7.5, "game": 18.0, "song": 9.0, "flock": 12.0, "flutter": 8.0}.get(n.manner, 10.0)
		var found := group.has("floor")
		if found:
			herd.roam = group.roam
			n.floor_y = group.floor
			n.p = Vector3(at.x + sin(angle) * far * herd.roam, n.floor_y, at.z + cos(angle) * far * herd.roam)
		for w in 7 if not found else 0:
			n.p = at + Vector3(sin(angle + w * 1.9), 0, cos(angle + w * 1.9)) * spread * far * (1.0 - w * 0.12)
			if n.p.distance_to(Vector3(player.global_position.x, n.p.y, player.global_position.z)) < 9.0:
				continue
			if _stand(n):
				found = true
				break
		if not found:
			continue
		n.left = n.rng.randf_range(0.0, 6.0)
		n.goal = n.p
		match n.manner:
			"squirrel":
				if n.rng.randf() < 0.35:
					var tree := _tree_near(n.p, 30.0)
					if not tree.is_empty():
						_onto(n, tree)
						n.up = n.rng.randf_range(1.5, 6.0)
						n.up = minf(n.up, float(tree.top) * 0.9)
						_sit_on_bark(n)
			"song", "flock":
				if not n.swims and (n.key == "woodpecker" or n.rng.randf() < (0.45 if n.manner == "song" else 0.0)):
					var spot := _perch(n, Vector3.INF, 45.0)
					if not spot.is_empty():
						n.p = spot.p
						_settle_on(n, spot)
			"flutter":
				n.p.y += 0.7
				n.state = Animal.FLY
				n.play("fly", 0.0)
		animals.append(n)
		herd.all.append(n)
	return herd


## Can it stand at n.p? Then its height is right.
func _stand(n: Animal) -> bool:
	var w := world.to_world(n.p)
	var k := world.tile_of(w)
	if not world._loaded.has(k) or world._loaded[k].ride.is_empty():
		return false
	var u := Vector2(w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y)
	var here: Dictionary = world._loaded[k]
	if Habitat.in_building(here.occ, u):
		return false
	var ground := MapTileBuilder.height_at(here.data, u.x, u.y)
	var sea := world.water_at(w)
	n.swims = false
	if not sea.is_empty() and float(sea[0]) > ground + 0.03:
		if n.key in Animal.SWIMS and float(sea[0]) > ground + 0.12:
			n.swims = true
			ground = _afloat(n, sea[0])
		elif n.key == "heron" and float(sea[0]) < ground + 0.45:
			pass
		else:
			return false
	elif n.key in ["loon"]:
		return false
	n.p.y = ground
	return true


func _afloat(n: Animal, level: float) -> float:
	# The legs hang in the water, the belly a little.
	return level - float(n.a.clips.idle.get("belly", _belly(n))) * n.size


## How high the belly of a bird is over its feet, as modeled.
static func _belly(n: Animal) -> float:
	var h: Array = n.a.hits[-1]                     # the body, see tools/wildlife/birds.py
	return maxf(float(h[2]) - float(h[7]) * 0.62, 0.0)


## The chickens of the farms, and those in the coops.
func _farm_people(here: Vector2) -> void:
	var c := world.tile_of(here)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world._loaded.has(k) or world._loaded[k].ride.is_empty():
				continue
			for f: Dictionary in world._loaded[k].data.get("farms", []):
				for q in f.get("coops", []).size():
					var coop: Dictionary = f.coops[q]
					var at := Vector2(k.x * 1000.0 + coop.p.x, (k.y + 1) * 1000.0 - coop.p.y)
					var id := ["farm", k, f.seed, q]
					var there := _flocks.has(id)
					var d := at.distance_to(here)
					if d < Habitat.NEAR + 20.0 and not there:
						var rng := RandomNumberGenerator.new()
						rng.seed = hash([k.x, k.y, f.seed, q])
						_flocks[id] = {"at": at}
						# In front of the door and around it, in groups of their own.
						var left: int = coop.n
						var part := 0
						if coop.has("barn"):
							# Some of them are inside: in the pens of a long house, else on the floor of the coop.
							var r: Dictionary = coop.barn.parts[0]
							var pens: bool = coop.barn.type == "long"
							var deep: float = (r.hw - 0.95) * 0.5 if pens else minf(r.hl, r.hw)
							var inside: int = mini(left, coop["in"])
							left -= inside
							while inside > 0:
								var some := mini(inside, 4)
								inside -= some
								var many := maxi(2, roundi(r.hl * 2.0 / 4.6))
								var q2 := Vector2((rng.randi() % many + 0.5) * r.hl * 2.0 / many - r.hl, (0.95 + deep) * (1.0 if rng.randf() < 0.5 else -1.0)) if pens else Vector2.ZERO
								var u: Vector2 = coop.p + r.u * q2.x + (r.u as Vector2).orthogonal() * q2.y
								bring({"kinds": range(some).map(func(_q): return Habitat.HENS[rng.randi() % Habitat.HENS.size()]), "at": Vector2(k.x * 1000.0 + u.x, (k.y + 1) * 1000.0 - u.y),
									"near": true, "seed": rng.randi(), "floor": coop.barn.floor, "roam": clampf(deep - 0.45, 0.5, 1.8)}, [id, part])
								part += 1
						while left > 0:
							var some := mini(left, rng.randi_range(3, 6))
							left -= some
							var out := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.0, 15.0)
							bring({"kinds": Habitat.hens(rng, some) if part == 0 else range(some).map(func(_q): return Habitat.HENS[rng.randi() % Habitat.HENS.size()]), "at": at + out, "near": true, "seed": rng.randi()}, [id, part])
							part += 1
					elif d > Habitat.NEAR + KEEP and there:
						_flocks.erase(id)
						for n in animals:
							if n.herd.id is Array and n.herd.id[0] is Array and n.herd.id[0] == id and n.alive():
								n.gone = true
	for id: Variant in _flocks.keys():
		if id is Array and id[0] == "farm" and (_flocks[id].at as Vector2).distance_to(here) > 400.0:
			_flocks.erase(id)


func _sky_people(here: Vector2) -> void:
	var c := world.tile_of(here)
	for id: Variant in _flocks.keys():
		if id is Array and id[0] == "sky" and (_flocks[id].at as Vector2).distance_to(here) > Habitat.ALOFT + 500.0:
			_flocks.erase(id)
			for n in animals:
				if n.herd.id == id and n.alive():
					n.gone = true
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			var id := ["sky", k]
			if _flocks.has(id) or not world._loaded.has(k):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([k.x, k.y, "sky"])
			var at := Vector2(k.x + rng.randf_range(0.15, 0.85), k.y + rng.randf_range(0.15, 0.85)) * 1000.0
			if at.distance_to(here) > Habitat.ALOFT:
				continue
			_flocks[id] = {"at": at}
			var ground := world.height_at(at)
			if is_nan(ground):
				continue
			var shore := world._loaded[k].data.get("open_water", false) as bool or Habitat.cover(world._loaded[k].data, Vector2(at.x - k.x * 1000.0, (k.y + 1) * 1000.0 - at.y)) == GroundPaint.WATER
			var herd := {"id": id, "patch": id, "near": false, "all": [], "home": world.to_scene(at, 0.0), "roam": 60.0}
			var kinds := Habitat.aloft(k, shore)
			for q in kinds.size():
				if _killed.has([id, q]) or animals.size() >= MOST:
					continue
				var n := Animal.new(kinds[q], rng.randi())
				n.number = q
				n.herd = herd
				n.state = Animal.SOAR
				n.goal = world.to_scene(at + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)), ground + rng.randf_range(38.0, 95.0))
				n.circle = rng.randf_range(24.0, 60.0)
				n.around = rng.randf() * TAU
				n.p = n.goal + Vector3(n.circle, 0, 0)
				n.play("glide", 0.0)
				animals.append(n)
				herd.all.append(n)


## Now and then geese pass over in a V, calling.
func fly_over() -> void:
	if player.underground():
		return
	var way := Vector2.from_angle(_rng.randf() * TAU)
	var side := way.orthogonal()
	var here := player.global_position
	var herd := {"id": ["over", _frame], "patch": ["over", _frame], "near": false, "all": [], "home": here, "roam": 10.0}
	var off := side * _rng.randf_range(-45.0, 45.0)
	var high := here.y + _rng.randf_range(38.0, 60.0)
	for q in _rng.randi_range(7, 13):
		if animals.size() >= MOST:
			break
		var arm := (q + 1) / 2 * (1.0 if q % 2 == 0 else -1.0)
		var place := off - way * absf(arm) * 1.9 + side * arm * 1.7
		var n := Animal.new("goose", _rng.randi())
		n.number = q
		n.herd = herd
		n.p = Vector3(here.x, high, here.z) + Vector3(place.x - way.x * 330.0, _rng.randf_range(-0.6, 0.6), place.y - way.y * 330.0)
		n.goal = n.p + Vector3(way.x, 0, way.y) * 1100.0
		n.v = Vector3(way.x, 0, way.y) * 15.0
		n.yaw = atan2(way.x, way.y)
		n.state = Animal.FLY
		n.leaves = true
		n.left = 90.0
		n.silent = _rng.randf_range(0.5, 9.0)
		n.play("fly", 0.0)
		n.frame = _rng.randf() * float(n.clip.n)
		animals.append(n)
		herd.all.append(n)


# ------------------------------------------------------------------ what frightens them

func _find_scares(over: float) -> void:
	_scares.clear()
	var here := player.global_position
	_pace = 0.0 if _was == Vector3.INF else minf(Vector2(here.x - _was.x, here.z - _was.z).length() / over, 40.0)
	_was = here
	if player.vehicle != null:
		_scares.append([here, 2.1 if absf(player.vehicle.speed) > 1.0 and (not player.vehicle is Boat or player.vehicle is MotorBoat and player.vehicle.running) else 0.8, true])
	elif not player.flying:
		_scares.append([here, remap(clampf(_pace, 0.0, 8.0), 0.0, 8.0, 0.50, 1.5) * (0.7 if player.sneaking else 1.0) * lerpf(1.0, _ground_noise(), minf(_pace / 1.5, 1.0)), true])
	var list := []
	for z: Node3D in get_tree().get_nodes_in_group("zombies"):
		if z.get("dead") != true:
			var d := z.global_position.distance_squared_to(here)
			if d < 2500.0:
				list.append([d, z.global_position])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for e: Array in list.slice(0, 8):
		_scares.append([e[1], 0.45, false])


## They see somebody more than they hear them, but over dry leaves or gravel nobody gets as close as over grass.
func _ground_noise() -> float:
	return lerpf(1.0, Footing.LOUD[player.footing.on] / Footing.LOUD.grass, 0.35)


## [how near the worst of it is (1: as near as it likes to have it), where that is]
func _danger(n: Animal) -> Array:
	if n.fright != Vector3.INF:
		var from := n.fright
		n.fright = Vector3.INF
		return [0.05, from]
	var worst := 99.0
	var from := Vector3.ZERO
	var shy: float = n.nature.get("shy", 1.0)
	for s: Array in _scares:
		var at: Vector3 = s[0]
		var d := at.distance_to(n.p) / (shy * float(s[1]))
		if d < worst:
			# Behind a barn one can get close to a deer.
			if n.manner == "deer" and s[2] and d < 1.6 and d * shy > 6.0:
				var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, n.middle(), 1, [player.get_rid()])
				if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					d *= 2.0
			worst = minf(worst, d)
			from = at
	return [worst, from]


## A noise at a place in the scene. loud: 1 is a shot.
func hear(at: Vector3, loud: float) -> void:
	for n in animals:
		if n.alive() and HEARS.has(n.manner):
			var d := n.p.distance_to(at)
			if d < float(HEARS[n.manner]) * loud * n.rng.randf_range(0.65, 1.0):
				n.fright = at
				n.think = d / Ballistics.SOUND + n.rng.randf_range(0.05, 0.5)


# ------------------------------------------------------------------ life

func _live(n: Animal, dt: float, d: float) -> void:
	n.left -= dt
	n.think -= dt
	match n.state:
		Animal.DEAD:
			if n.left < 0.0:
				n.gone = true
			return
		Animal.DYING:
			n.speed = move_toward(n.speed, 0.0, dt * 9.0)
			n.p += n.forward() * n.speed * dt
			n.p.y = _ground(n, d)
			if n.left <= 0.0:
				_lie(n)
			return
		Animal.FALL:
			_drop(n, dt, d)
			return
	if n.bleeds > 0.0:
		_bleed(n, dt)
		if not n.alive():
			return
	if n.think <= 0.0 and not (n.state in [Animal.SOAR]):
		n.think = n.rng.randf_range(0.18, 0.34)
		match n.manner:
			"deer": _mind_deer(n)
			"rabbit": _mind_rabbit(n)
			"squirrel": _mind_squirrel(n)
			"hen": _mind_hen(n)
			"game": _mind_game(n)
			"song", "flock": _mind_bird(n)
	match n.state:
		Animal.GO:
			var pace := n.pace("walk") * (1.0 if n.manner != "hen" else 0.9)
			n.stride("walk", maxf(n.speed, 0.1))
			if n.swims:
				n.play("idle")
				pace = 0.35
			if _walk(n, n.goal, pace, 3.2, dt, d) or n.left < 0.0:
				_rest(n)
		Animal.FLEE:
			_run(n, dt, d)
		Animal.FLY:
			if n.manner == "flutter":
				_flutter(n, dt)
			else:
				_fly(n, dt, d)
		Animal.SOAR:
			_soar(n, dt)
		Animal.CLIMB:
			_climb(n, dt)
		Animal.SIT:
			if n.manner == "squirrel":
				_hide_on_bark(n, dt)
			elif n.tree.has("r") and d < 45.0:
				_on_bark(n)
		Animal.FEED, Animal.LOOK, Animal.ALERT:
			n.speed = move_toward(n.speed, 0.0, dt * 8.0)
			if n.manner == "flutter":
				if n.left < 0.0:
					n.state = Animal.FLY
					n.goal = n.p
	_talk(n, dt, d)


## Something calm to do next.
func _rest(n: Animal) -> void:
	var r := n.rng.randf()
	n.speed = minf(n.speed, 1.0)
	if n.swims:
		n.play("idle", 0.4)
		n.state = Animal.LOOK if r < 0.5 else Animal.GO
		n.left = n.rng.randf_range(4.0, 14.0)
		if n.state == Animal.GO:
			n.goal = _spot(n)
		return
	if n.state != Animal.GO and r < 0.42:
		n.goal = _spot(n)
		n.state = Animal.GO
		n.left = 14.0
	elif r < 0.80:
		n.state = Animal.FEED
		n.play("graze", 0.45)
		n.left = n.rng.randf_range(4.0, 13.0) if n.manner in ["deer", "game", "flock"] else n.rng.randf_range(2.0, 7.0)
	else:
		n.state = Animal.LOOK
		n.play("idle", 0.4)
		n.left = n.rng.randf_range(2.0, 6.0)


## A place to go to, around home. Chicks stay with their hen, fawns with the doe.
func _spot(n: Animal) -> Vector3:
	var home: Vector3 = n.herd.home
	var far: float = n.herd.roam
	if n.key in ["chick", "fawn"] and not n.herd.all.is_empty():
		for m: Animal in n.herd.all:
			if m.alive() and m.key != n.key and m.key != "rooster":
				home = m.p
				far = 0.8 if n.key == "chick" else 3.0
				break
	var angle := n.rng.randf() * TAU
	return Vector3(home.x + sin(angle) * far * n.rng.randf_range(0.2, 1.0), n.p.y, home.z + cos(angle) * far * n.rng.randf_range(0.2, 1.0))


func _mind_deer(n: Animal) -> void:
	var g := _danger(n)
	var near: float = g[0]
	match n.state:
		Animal.FLEE:
			if n.left < 0.0 or Vector2(n.goal.x - n.p.x, n.goal.z - n.p.z).length() < 4.0:
				if near < 1.6:
					_bolt(n, g[1])
				else:
					n.herd.home = n.p
					_watch_out(n, g[1], 5.0)
		Animal.ALERT:
			if n.bolts:
				if n.left <= 0.0:
					n.bolts = false
					n.state = Animal.FLEE
					n.left = 14.0
			elif near < 0.80:
				_alarm(n, g[1])
			elif n.left <= 0.0:
				if near < 1.15:
					_alarm(n, g[1])
				elif n.lame:
					n.state = Animal.LOOK
					n.left = 4.0
				else:
					_rest(n)
			elif near < 2.0:
				_face(n, g[1])
		_:
			if near < 0.62:
				_alarm(n, g[1])
			elif near < 1.0 or near < 1.5 and n.rng.randf() < 0.25:
				_watch_out(n, g[1], n.rng.randf_range(2.0, 4.0))
			elif n.left <= 0.0:
				_rest(n)


func _watch_out(n: Animal, from: Vector3, seconds: float) -> void:
	n.state = Animal.ALERT
	n.bolts = false
	n.left = seconds
	n.play("alert", 0.3)
	_face(n, from)


func _face(n: Animal, at: Vector3) -> void:
	var want := atan2(at.x - n.p.x, at.z - n.p.z)
	n.yaw = rotate_toward(n.yaw, want, 0.5)


## One runs, all run.
func _alarm(n: Animal, from: Vector3) -> void:
	if n.manner == "deer" and n.rng.randf() < 0.5:
		_say(n, "snort", 0.0)
	_bolt(n, from)
	for m: Animal in n.herd.all:
		if m != n and m.alive() and m.state != Animal.FLEE and m.p.distance_to(n.p) < 40.0:
			m.goal = n.goal + (m.p - n.p)
			m.state = Animal.ALERT
			m.play("alert", 0.15)
			m.bolts = true
			m.left = n.rng.randf_range(0.05, 0.55)


## Away from there, best to where trees are.
func _bolt(n: Animal, from: Vector3) -> void:
	var away := Vector2(n.p.x - from.x, n.p.z - from.z)
	away = away.normalized() if away.length() > 0.1 else Vector2.from_angle(n.rng.randf() * TAU)
	var far := {"deer": [70.0, 130.0], "rabbit": [16.0, 34.0], "game": [22.0, 45.0], "squirrel": [10.0, 18.0]}.get(n.manner, [4.0, 8.0]) as Array
	var best := -INF
	for _q in 8:
		var way := away.rotated(n.rng.randf_range(-1.15, 1.15))
		var at := n.p + Vector3(way.x, 0, way.y) * n.rng.randf_range(far[0], far[1])
		var c := _cover_at(at)
		var good := way.dot(away) + n.rng.randf() * 0.3
		if c < 0 or c == GroundPaint.WATER:
			good -= 3.0
		elif c == GroundPaint.TREE or c == GroundPaint.SHRUB or n.manner == "rabbit" and c in Habitat.OPEN:
			good += 0.8
		elif c in Habitat.PAVED:
			good -= 0.7
		if _in_house(at):
			good -= 2.0
		if good > best:
			best = good
			n.goal = at
	n.state = Animal.FLEE
	n.bolts = false
	n.left = 13.0
	n.swerve_left = 0.0


func _mind_rabbit(n: Animal) -> void:
	var g := _danger(n)
	match n.state:
		Animal.FLEE:
			if n.left < 0.0 or Vector2(n.goal.x - n.p.x, n.goal.z - n.p.z).length() < 1.2:
				if g[0] < 0.7:
					_bolt(n, g[1])
				else:
					n.herd.home = n.p
					_watch_out(n, g[1], 4.0)
					n.play("idle", 0.2)
		_:
			if g[0] < 0.42:
				_bolt(n, g[1])
			elif g[0] < 1.0:
				# Frozen: whoever doesn't move isn't there.
				if n.state != Animal.ALERT:
					n.state = Animal.ALERT
					n.play("idle", 0.2, 0.5)
				n.left = 2.5
			elif n.left <= 0.0:
				if n.rng.randf() < 0.18:
					n.state = Animal.LOOK
					n.play("alert", 0.25)
					n.left = 5.0
				else:
					_rest(n)


func _mind_squirrel(n: Animal) -> void:
	var g := _danger(n)
	match n.state:
		Animal.FLEE:
			if not n.tree.is_empty():
				var at: Vector3 = n.tree.at
				if Vector2(at.x - n.p.x, at.z - n.p.z).length() < float(n.tree.r) + 0.35 or n.left < 0.0:
					_onto(n, n.tree)
					n.state = Animal.CLIMB
					n.pitch = 1.0
					n.goal.y = minf(n.rng.randf_range(3.2, 7.5), float(n.tree.top))
					n.play("climb", 0.1, 1.6)
			elif n.left < 0.0 or n.p.distance_to(n.goal) < 1.0:
				_rest(n)
		Animal.SIT, Animal.CLIMB:
			if g[0] < 1.2:
				n.left = n.rng.randf_range(7.0, 16.0)
				if n.state == Animal.CLIMB and n.pitch < 0.0:
					n.pitch = 1.0
			elif n.state == Animal.SIT and n.left < 0.0:
				n.state = Animal.CLIMB
				n.pitch = -1.0
				n.play("climb", 0.15, 1.0)
		_:
			if g[0] < 1.0:
				n.tree = _tree_near(n.p, 26.0)
				if n.tree.is_empty():
					_bolt(n, g[1])
				else:
					n.state = Animal.FLEE
					n.goal = n.tree.at
					n.left = 6.0
					if n.rng.randf() < 0.3:
						_say(n, "chatter", 0.0)
			elif n.left <= 0.0:
				if n.rng.randf() < 0.10:
					n.tree = _tree_near(n.p, 14.0)
					if not n.tree.is_empty():
						n.state = Animal.FLEE
						n.goal = n.tree.at
						n.left = 6.0
						return
				_rest(n)
				if n.state == Animal.FEED and n.rng.randf() < 0.5:
					n.play("idle", 0.25)          # sits up and eats


func _mind_hen(n: Animal) -> void:
	var g := _danger(n)
	if g[0] < 1.0 and n.state != Animal.FLEE:
		var away := Vector2(n.p.x - g[1].x, n.p.z - g[1].z).normalized().rotated(n.rng.randf_range(-0.8, 0.8))
		n.goal = n.p + Vector3(away.x, 0, away.y) * n.rng.randf_range(2.5, 5.5)
		n.state = Animal.FLEE
		n.left = 2.2
		if n.key != "chick":
			_say(n, "squawk", -4.0)
	elif n.state == Animal.FLEE:
		if n.left < 0.0 or Vector2(n.goal.x - n.p.x, n.goal.z - n.p.z).length() < 0.4:
			_rest(n)
	elif n.left <= 0.0:
		# Back home, wherever they were chased to.
		if n.p.distance_to(n.herd.home) > n.herd.roam * 1.6:
			n.goal = n.herd.home
			n.state = Animal.GO
			n.left = 20.0
		else:
			_rest(n)


## Turkeys run, and fly if that isn't enough. Pheasants and grouse lie low until one nearly steps on them.
func _mind_game(n: Animal) -> void:
	var g := _danger(n)
	var near: float = g[0]
	var turkey := n.key.begins_with("turkey")
	if n.state == Animal.FLY:
		return
	if near < (0.30 if turkey else 0.40):
		_flush(n, g[1])
		return
	match n.state:
		Animal.FLEE:
			if n.left < 0.0 or Vector2(n.goal.x - n.p.x, n.goal.z - n.p.z).length() < 1.5:
				if near < 1.2:
					_bolt(n, g[1])
				else:
					n.herd.home = n.p
					_rest(n)
		_:
			if near < 1.0:
				if turkey:
					_bolt(n, g[1])
					for m: Animal in n.herd.all:
						if m.alive() and m.state != Animal.FLEE and m.state != Animal.FLY:
							m.goal = n.goal + (m.p - n.p)
							m.state = Animal.FLEE
							m.left = 13.0
				elif n.state != Animal.ALERT:
					n.state = Animal.ALERT
					n.play("idle", 0.2, 0.3)
					n.left = 3.0
			elif n.left <= 0.0:
				_rest(n)


## Up out of the grass with a roar of wings.
func _flush(n: Animal, from: Vector3) -> void:
	var away := Vector2(n.p.x - from.x, n.p.z - from.z).normalized().rotated(n.rng.randf_range(-0.6, 0.6))
	var at := n.p + Vector3(away.x, 0, away.y) * n.rng.randf_range(65.0, 115.0)
	for _q in 5:
		if not _in_house(at) and _cover_at(at) not in [GroundPaint.WATER, -1]:
			break
		away = away.rotated(n.rng.randf_range(-0.9, 0.9))
		at = n.p + Vector3(away.x, 0, away.y) * n.rng.randf_range(50.0, 110.0)
	var y := world.height_at(world.to_world(at))
	at.y = n.p.y if is_nan(y) else y
	_say(n, "whirr", 2.0)
	_take_off(n, {"p": at, "on": "ground"}, 0.0)


func _mind_bird(n: Animal) -> void:
	if n.state == Animal.FLY:
		return
	var g := _danger(n)
	if n.bolts:
		if n.left <= 0.0:
			n.bolts = false
			_take_off(n, n.tree if n.tree.has("on") else _refuge(n, g[1]), 0.0)
		return
	# High up it feels safe.
	var near: float = g[0] * (1.0 if n.state != Animal.SIT else 1.7)
	if near < 1.0:
		if n.manner == "flock":
			_flock_up(n, g[1])
		else:
			_take_off(n, _refuge(n, g[1]), 0.0)
		return
	if n.left <= 0.0:
		if n.state == Animal.SIT:
			# Down to eat, or on to the next tree.
			if n.key == "woodpecker" or n.rng.randf() < 0.4:
				_flit(n)
			else:
				var home: Vector3 = n.herd.home
				var at := home + Vector3(n.rng.randf_range(-6, 6), 0, n.rng.randf_range(-6, 6))
				var y := world.height_at(world.to_world(at))
				if is_nan(y) or _in_house(at) or _cover_at(at) == GroundPaint.WATER:
					n.left = 6.0
				else:
					at.y = y
					_take_off(n, {"p": at, "on": "ground"}, 0.0)
		elif n.manner == "song" and n.rng.randf() < 0.15:
			_flit(n)
		else:
			_rest(n)


## On to another tree or wire, if there is one.
func _flit(n: Animal) -> void:
	var spot := _perch(n, Vector3.INF, 45.0)
	if spot.is_empty():
		n.left = n.rng.randf_range(4.0, 12.0)
	else:
		_take_off(n, spot, 0.0)


## Where a small bird goes when somebody comes: up somewhere, else to the ground farther off.
func _refuge(n: Animal, from: Vector3) -> Dictionary:
	var spot := _perch(n, from, 55.0)
	var away := Vector2(n.p.x - from.x, n.p.z - from.z).normalized()
	for _q in 6 if spot.is_empty() else 0:
		var way := away.rotated(n.rng.randf_range(-1.1, 1.1)) * n.rng.randf_range(22.0, 55.0)
		var at := n.p + Vector3(way.x, 0.0, way.y)
		var y := world.height_at(world.to_world(at))
		if not is_nan(y) and not _in_house(at) and _cover_at(at) not in [GroundPaint.WATER, -1]:
			at.y = y
			return {"p": at, "on": "ground"}
	return spot


## All of them rise, one after the other, and come down together somewhere else, or are gone.
func _flock_up(n: Animal, from: Vector3) -> void:
	var away := Vector2(n.p.x - from.x, n.p.z - from.z).normalized()
	var spot := {}
	if n.key in ["pigeon", "crow", "starling"] and n.rng.randf() < 0.75:
		spot = _perch(n, from, 110.0)
	elif not n.swims and n.key not in ["heron", "loon"] and n.rng.randf() < 0.5:
		var at := n.p + Vector3(away.x, 0, away.y).rotated(Vector3.UP, n.rng.randf_range(-0.8, 0.8)) * n.rng.randf_range(80.0, 160.0)
		var y := world.height_at(world.to_world(at))
		if not is_nan(y) and not _in_house(at) and _cover_at(at) in Habitat.OPEN + Habitat.YARDS:
			at.y = y
			spot = {"p": at, "on": "ground"}
	if spot.is_empty():
		var way := Vector3(away.x, 0, away.y).rotated(Vector3.UP, n.rng.randf_range(-0.7, 0.7))
		spot = {"p": n.p + way * 700.0 + Vector3.UP * n.rng.randf_range(35.0, 60.0), "on": "sky"}
	n.herd.home = spot.p
	var loud := {"goose": "honk", "crow": "caw", "mallard": "quack", "mallard_hen": "quack", "gull": "mew", "crane": "bugle", "heron": "croak"}
	if loud.has(n.key):
		_say(n, loud[n.key], 2.0)
	_say(n, "wings", 0.0 if n.herd.all.size() > 2 else -8.0)
	for m: Animal in n.herd.all:
		if not m.alive() or m.state == Animal.FLY:
			continue
		var own := spot.duplicate()
		if spot.on == "ground" or spot.on == "sky":
			own.p += m.p - n.p if m.p.distance_to(n.p) < 30.0 else Vector3(m.rng.randf_range(-8, 8), 0, m.rng.randf_range(-8, 8))
			if spot.on == "ground":
				var y := world.height_at(world.to_world(own.p))
				own.p.y = own.p.y if is_nan(y) else y
		else:
			var other := _perch(m, from, 110.0, spot.p)
			if not other.is_empty():
				own = other
		m.tree = own
		m.bolts = true
		m.left = 0.0 if m == n else m.rng.randf_range(0.03, 0.75)
		m.think = 0.0 if m == n else minf(m.think, m.left)


# ------------------------------------------------------------------ places

func _tile(at: Vector3) -> Array:
	var w := world.to_world(at)
	var k := world.tile_of(w)
	if not world._loaded.has(k):
		return []
	return [world._loaded[k], Vector2(w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y), k]


func _cover_at(at: Vector3) -> int:
	var t := _tile(at)
	return -1 if t.is_empty() else Habitat.cover(t[0].data, t[1])


func _in_house(at: Vector3) -> bool:
	var t := _tile(at)
	return not t.is_empty() and Habitat.in_building(t[0].occ, t[1])


func _ground(n: Animal, d: float) -> float:
	if not is_nan(n.floor_y):
		return n.floor_y
	var t := _tile(n.p)
	if t.is_empty():
		return n.p.y
	if n.swims:
		var sea := world.water_at(world.to_world(n.p))
		return n.p.y if sea.is_empty() else _afloat(n, sea[0])
	if d < 45.0 and Habitat.cover(t[0].data, t[1]) in Habitat.PAVED:
		var s := world.surface_at(world.to_world(n.p), n.p.y + 0.8)
		if not s.is_empty():
			return s[0]
	return MapTileBuilder.height_at(t[0].data, t[1].x, t[1].y)


## The nearest tree with a trunk to climb: {"at", "r", "high"} or {}.
func _tree_near(at: Vector3, reach: float) -> Dictionary:
	var t := _tile(at)
	if t.is_empty() or t[0].woods.is_empty():
		return {}
	var w: Dictionary = t[0].woods
	var p: Vector2 = t[1]
	var best := reach
	var found := -1
	for y in range(floori((p.y - reach) / Woods.CELL), floori((p.y + reach) / Woods.CELL) + 1):
		for x in range(floori((p.x - reach) / Woods.CELL), floori((p.x + reach) / Woods.CELL) + 1):
			for n: int in w.cells.get(Vector2i(x, y), PackedInt32Array()):
				var d := Vector2(w.at[n].x, w.at[n].z).distance_to(p)
				if d < best and TreeModels.height[w.model[n]] * w.size[n] > 6.0 and not TreeModels.species[TreeModels.of[w.model[n]]].shrub:
					best = d
					found = n
	if found < 0:
		return {}
	return _tree(t, found)


func _tree(t: Array, n: int) -> Dictionary:
	var w: Dictionary = t[0].woods
	var k: int = w.model[n]
	var foot := TreeModels.trunk_at(TreeModels.limb(k, 0), 2.0 / w.size[n])
	var stem := TreeModels.limb(k, 0)
	return {"at": t[0].node.to_global(w.at[n]), "r": float(foot[1]) * w.size[n] * 1.02 + 0.01, "high": TreeModels.height[k] * w.size[n], "wide": TreeModels.half[k] * w.size[n],
		"stem": stem, "size": w.size[n], "top": (stem[-1][0] as Vector3).y * w.size[n] * 0.85, "key": [t[0].node, n]}


## Somewhere up: {"p", "on": "tree", "wire" or "bark", ...} or {}. away: where not to go; near: rather close to there.
func _perch(n: Animal, away: Vector3, reach: float, near := Vector3.INF) -> Dictionary:
	var middle := n.p if near == Vector3.INF else near
	var t := _tile(middle)
	if t.is_empty():
		return {}
	var p: Vector2 = t[1]
	if n.key in PERCHES and n.rng.randf() < 0.7:
		# On a wire.
		var list := []
		var wires: Dictionary = t[0].data.get("wire_cells", {})
		var c := Vector2i((p / PowerLines.PERCH).floor())
		var far := ceili(minf(reach, 80.0) / PowerLines.PERCH)
		for y in range(c.y - far, c.y + far + 1):
			for x in range(c.x - far, c.x + far + 1):
				list.append_array(wires.get(Vector2i(x, y), []))
		for _q in mini(list.size(), 5):
			var w: Array = list[n.rng.randi() % list.size()]
			var f := n.rng.randf_range(0.08, 0.92)
			var at: Vector3 = t[0].node.to_global((w[0] as Vector3).lerp(w[1], f) - Vector3.UP * float(w[2]) * 4.0 * f * (1.0 - f))
			if near != Vector3.INF and at.distance_to(near) > 25.0 or away != Vector3.INF and at.distance_to(away) < n.p.distance_to(away) * 0.7:
				continue
			var along: Vector3 = w[1] - w[0]
			return {"p": at, "on": "wire", "yaw": atan2(along.x, along.z) + PI * 0.5 * (1.0 if n.rng.randf() < 0.5 else -1.0)}
	if t[0].woods.is_empty():
		return {}
	var w: Dictionary = t[0].woods
	for _q in 14:
		var off := Vector2.from_angle(n.rng.randf() * TAU) * reach * n.rng.randf_range(0.15, 1.0) if near == Vector3.INF else Vector2.from_angle(n.rng.randf() * TAU) * n.rng.randf_range(0.0, 14.0)
		var cell: PackedInt32Array = w.cells.get(Vector2i(((p + off) / Woods.CELL).floor()), PackedInt32Array())
		if cell.is_empty():
			continue
		var tree := _tree(t, cell[n.rng.randi() % cell.size()])
		if float(tree.high) < 5.0 or away != Vector3.INF and (tree.at as Vector3).distance_to(away) < n.p.distance_to(away) + 4.0:
			continue
		if n.key == "woodpecker":
			tree["on"] = "bark"
			tree["up"] = minf(n.rng.randf_range(2.0, 7.0), float(tree.top))
			tree["p"] = tree.at + Vector3.UP * float(tree.up)
			return tree
		# On the outside of the crown.
		var angle := n.rng.randf() * TAU
		var f := n.rng.randf_range(0.55, 0.86)
		var wide: float = float(tree.wide) * sqrt(1.0 - f) * 1.05
		return {"p": tree.at + Vector3(sin(angle) * wide, float(tree.high) * f, cos(angle) * wide), "on": "tree"}
	return {}


# ------------------------------------------------------------------ on foot

## One step towards a place. True when it is there.
func _walk(n: Animal, to: Vector3, pace: float, turn: float, dt: float, d: float) -> bool:
	var way := Vector2(to.x - n.p.x, to.z - n.p.z)
	if way.length() < maxf(0.15, pace * 0.10):
		return true
	var want := atan2(way.x, way.y)
	n.swerve_left -= dt
	if n.swerve_left > 0.0:
		want += n.swerve
	n.yaw = rotate_toward(n.yaw, want, turn * dt)
	var off := absf(angle_difference(n.yaw, want))
	n.speed = move_toward(n.speed, pace * (1.0 if off < 0.7 else 0.45), dt * maxf(pace * 3.0, 2.0))
	n.ahead -= dt
	if n.ahead <= 0.0:
		n.ahead = 0.12 if pace > 3.0 else 0.3
		if not _free(n, n.forward(), d):
			var found := false
			for angle: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.7]:
				var side := n.forward().rotated(Vector3.UP, angle)
				if _free(n, side, d, false):
					n.swerve = clampf(angle * 1.25 + angle_difference(want, n.yaw), -2.9, 2.9)
					n.swerve_left = 0.8
					n.yaw = rotate_toward(n.yaw, n.yaw + angle, 0.7)
					found = true
					break
			n.speed *= 0.4
			if not found:
				n.speed = 0.0
				return true
	n.p += n.forward() * n.speed * dt
	var y := _ground(n, d)
	if n.hop > 0.0:
		n.hop -= dt
		var f := clampf(1.0 - n.hop / 0.62, 0.0, 1.0)
		n.p.y = y + 1.45 * 4.0 * f * (1.0 - f)
		n.pitch = lerpf(0.42, -0.42, f)
		return false
	var rise := (y - n.p.y) / maxf(n.speed * dt, 0.002) if n.speed > 0.05 else 0.0
	n.swell = lerpf(n.swell, clampf(rise, -0.8, 0.8), 1.0 - exp(-dt * 6.0))
	n.pitch = atan(n.swell) * (0.9 if n.manner in ["deer", "rabbit", "squirrel"] else 0.0)
	n.p.y = y
	return false


## Is the way clear? Deer jump over what isn't higher than a fence.
func _free(n: Animal, way: Vector3, d: float, jumps := true) -> bool:
	var long := maxf(n.a.box.size.z * 0.6, 0.12) + maxf(n.speed * 0.28, 0.15)
	var at := n.p + way * long
	var t := _tile(at)
	if t.is_empty():
		return false
	if not is_nan(n.floor_y) and at.distance_to(n.herd.home) > n.herd.roam:
		return false
	var c := Habitat.cover(t[0].data, t[1])
	if n.swims != (c == GroundPaint.WATER) and (n.swims or not world.water_at(world.to_world(at)).is_empty()):
		return false
	if is_nan(n.floor_y) and Habitat.in_building(t[0].occ, t[1]):
		return false
	if d > 110.0 or n.hop > 0.0:
		return true
	var high: float = maxf(n.a.box.size.y * 0.45, 0.08)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(n.p + Vector3.UP * high, at + Vector3.UP * high, 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
	var hit := space.intersect_ray(q)
	if hit.is_empty() or absf(hit.normal.y) > 0.75:
		return true
	if n.manner == "deer" and jumps and n.speed > 3.0:
		q = PhysicsRayQueryParameters3D.create(n.p + Vector3.UP * 2.0, at + way * 1.0 + Vector3.UP * 2.0, 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
		if space.intersect_ray(q).is_empty() and not _in_house(at + way * 2.5):
			n.hop = 0.62
			return true
	return false


func _run(n: Animal, dt: float, d: float) -> void:
	var pace: float = n.nature.run
	if n.lame:
		pace *= 0.38
	var move := "scurry" if n.a.clips.has("scurry") else "run"
	if n.speed < pace * 0.32 and move == "run":
		n.stride("walk", maxf(n.speed, 0.3))
	else:
		n.stride(move, maxf(n.speed, 0.3))
	if n.manner == "rabbit" and n.swerve_left <= 0.0:
		n.swerve = n.rng.randf_range(0.35, 0.95) * (-1.0 if n.swerve > 0.0 else 1.0)
		n.swerve_left = n.rng.randf_range(0.25, 0.5)
	if _walk(n, n.goal, pace, 4.5 if n.manner == "deer" else 9.0, dt, d):
		n.left = minf(n.left, 0.0)
		n.think = 0.0


# ------------------------------------------------------------------ on trees

func _onto(n: Animal, tree: Dictionary) -> void:
	n.tree = tree
	n.around = atan2(n.p.x - tree.at.x, n.p.z - tree.at.z)
	n.up = 0.05
	n.speed = 0.0
	n.roll = 0.0
	n.state = Animal.CLIMB


## Puts it on the bark: trunks lean and bend, and a tree is turned to where the camera was when it came near (NearTrees).
func _on_bark(n: Animal) -> void:
	var size: float = n.tree.size
	var here := TreeModels.trunk_at(n.tree.stem, n.up / size)
	var next := TreeModels.trunk_at(n.tree.stem, n.up / size + 0.3)
	var model: Variant = world.trees._shown.get(n.tree.key)
	var eye := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() != null else player.global_position
	var turn := (model as Node3D).basis.orthonormalized() if is_instance_valid(model) else Basis(Vector3.UP, atan2(eye.x - n.tree.at.x, eye.z - n.tree.at.z))
	n.lean = turn * (((next[0] - here[0]) as Vector3) + Vector3.UP * 0.001).normalized()
	var out := Vector3(sin(n.around), 0, cos(n.around))
	out = (out - n.lean * out.dot(n.lean)).normalized()
	n.p = n.tree.at + turn * (here[0] as Vector3) * size + out * float(here[1]) * size


func _sit_on_bark(n: Animal) -> void:
	n.state = Animal.SIT
	n.pitch = 1.0
	n.play("alert", 0.15)
	n.left = n.rng.randf_range(11.0, 30.0)
	_on_bark(n)


func _climb(n: Animal, dt: float) -> void:
	var fast := 2.6 if n.pitch > 0.0 else 1.5
	n.up += dt * fast * signf(n.pitch)
	n.rate = fast / (n.pace("climb") * n.size / float(n.a.scale)) * 0.5
	if n.pitch > 0.0:
		n.around = rotate_toward(n.around, _far_side(n), dt * 2.2)
		if n.up >= n.goal.y:
			_sit_on_bark(n)
	elif n.up <= 0.04:
		n.p = n.tree.at + Vector3(sin(n.around), 0, cos(n.around)) * (float(n.tree.r) + 0.2)
		n.yaw = n.around
		n.tree = {}
		n.pitch = 0.0
		n.p.y = _ground(n, 50.0)
		n.herd.home = n.p
		_rest(n)
		return
	_on_bark(n)


## The side of the trunk where the player can't see it.
func _far_side(n: Animal) -> float:
	var here := player.global_position
	return atan2(n.tree.at.x - here.x, n.tree.at.z - here.z)


func _hide_on_bark(n: Animal, dt: float) -> void:
	if not n.tree.has("r"):
		return
	var near := player.global_position.distance_to(n.p) < 22.0
	var off := angle_difference(n.around, _far_side(n))
	if near and absf(off) > (0.5 if is_same(n.clip, n.a.clips.climb) else 1.1):
		n.play("climb", 0.1, 0.8)
		n.around += signf(off) * dt * 1.7
		_on_bark(n)
	else:
		n.play("alert", 0.15)
		if near:
			_on_bark(n)                      # the tree may have turned


# ------------------------------------------------------------------ in the air

func _cruise(n: Animal) -> float:
	return 8.5 if n.a.scale < 0.18 else 12.0 if n.a.scale < 0.4 else 13.5


func _take_off(n: Animal, spot: Dictionary, _late: float) -> void:
	if spot.is_empty():
		# Nowhere to sit: gone.
		var angle := n.rng.randf() * TAU
		spot = {"p": n.p + Vector3(sin(angle) * 500.0, 45.0, cos(angle) * 500.0), "on": "sky"}
	n.tree = spot
	n.goal = spot.p
	n.leaves = spot.on == "sky"
	n.state = Animal.FLY
	n.swims = false
	n.bolts = false
	n.floor_y = NAN
	n.left = 30.0
	n.pitch = 0.0
	n.play("fly", 0.12)
	var way := Vector3(n.goal.x - n.p.x, 0, n.goal.z - n.p.z).normalized()
	n.v = way * 2.0 + Vector3.UP * 2.6
	if n.manner == "song" and player.global_position.distance_to(n.p) < 14.0:
		_say(n, "wings", -14.0)


func _fly(n: Animal, dt: float, d: float) -> void:
	var to := n.goal - n.p
	var flat := Vector2(to.x, to.z).length()
	var fast := _cruise(n)
	if n.leaves:
		if d > 335.0 or d > 230.0 and n.v.dot(n.p - player.global_position) > 0.0 or n.left < 0.0:
			n.gone = true
			return
	# In a bow: up first, then down onto the place.
	var aim := n.goal + Vector3.UP * (clampf(flat * 0.24, 0.0, 9.0 if n.manner != "game" else 5.0) if not n.leaves else 0.0)
	if n.think <= 0.0:
		# Over the houses and the hills in between.
		n.think = 0.2
		n.over = -INF
		for f: float in [0.0, 0.7, 1.4]:
			var t := _tile(n.p + n.v * f)
			if not t.is_empty():
				n.over = maxf(n.over, MapTileBuilder.height_at(t[0].data, t[1].x, t[1].y) + (1.2 if flat > 14.0 else 0.2))
				if flat > 9.0 and Habitat.in_building(t[0].occ, t[1]):
					n.over = maxf(n.over, InteriorBuilder.neighbour_top(t[0].occ, t[1], -1) + 1.5)
	if n.p.y < n.over:
		aim.y = maxf(aim.y, n.over + 6.0)
		n.v.y = maxf(n.v.y, 2.5)
	else:
		aim.y = maxf(aim.y, n.over)
	var want := (aim - n.p).normalized() * fast * clampf(to.length() / 7.0, 0.30, 1.0)
	n.v = n.v.move_toward(want, dt * fast * (1.7 if flat > 8.0 else 3.0))
	n.p += n.v * dt
	var low := world.height_at(world.to_world(n.p))
	if not is_nan(low):
		n.p.y = maxf(n.p.y, low + 0.05)
	var heading := atan2(n.v.x, n.v.z)
	var turn := angle_difference(n.yaw, heading)
	n.yaw = rotate_toward(n.yaw, heading, dt * 5.0)
	n.roll = lerpf(n.roll, clampf(-turn * 1.6, -0.8, 0.8), 1.0 - exp(-dt * 5.0))
	n.pitch = lerpf(n.pitch, clampf(n.v.y / fast, -0.5, 0.7), 1.0 - exp(-dt * 6.0))
	if n.v.y < -1.6 and flat > 3.0:
		n.play("glide", 0.3)
	else:
		n.play("fly", 0.2, 1.25 if n.v.y > 1.5 else 1.0)
	if to.length() < 0.45 or n.left < 0.0 or flat < 1.2 and to.dot(n.v) < 0.0:
		n.p = n.goal
		_settle_on(n, n.tree)


func _settle_on(n: Animal, spot: Dictionary) -> void:
	n.v = Vector3.ZERO
	n.speed = 0.0
	n.roll = 0.0
	n.pitch = 0.0
	n.tree = {}
	n.leaves = false
	match spot.on:
		"ground":
			if not _stand(n):
				# Into the water, or onto a house that wasn't to be there: on.
				n.leaves = true
				_take_off(n, {}, 0.0)
				return
			_rest(n)
			return
		"bark":
			n.tree = spot
			n.around = n.rng.randf() * TAU
			n.up = spot.up
			_on_bark(n)
			n.pitch = 1.0
		"wire":
			n.yaw = spot.yaw
	n.state = Animal.SIT
	n.play("idle" if spot.on != "bark" else "graze", 0.2)
	n.left = n.rng.randf_range(9.0, 40.0)


## Round and round without a beat of the wings.
func _soar(n: Animal, dt: float) -> void:
	var fast := 8.5
	n.around += fast / n.circle * dt
	var was := n.p
	var drift := sin(n.around * 0.31 + n.shade * 9.0)
	n.p = n.goal + Vector3(cos(n.around) * n.circle, drift * 5.0, sin(n.around) * n.circle)
	var v := n.p - was
	n.yaw = atan2(v.x, v.z)
	n.roll = 0.30
	n.v = v / maxf(dt, 0.001)
	if n.left < 0.0:
		var beats := n.is_flapping()
		n.play("glide" if beats else "fly", 0.4)
		n.left = n.rng.randf_range(8.0, 25.0) if beats else n.rng.randf_range(1.0, 2.2)


func _flutter(n: Animal, dt: float) -> void:
	if n.left < 0.0 or n.p.distance_to(n.goal) < 0.25:
		if n.rng.randf() < 0.25 and n.p.y - _ground(n, 50.0) < 0.9:
			n.state = Animal.LOOK
			n.left = n.rng.randf_range(2.5, 7.0)
			n.play("idle", 0.2)
			return
		var angle := n.rng.randf() * TAU
		var home: Vector3 = n.herd.home
		n.goal = home + Vector3(sin(angle), 0, cos(angle)) * n.rng.randf_range(0.5, 1.0) * float(n.herd.roam)
		n.goal = n.p.lerp(n.goal, n.rng.randf_range(0.2, 0.6))
		n.goal.y = n.p.y
		var ground := world.height_at(world.to_world(n.goal))
		if not is_nan(ground):
			n.goal.y = ground + n.rng.randf_range(0.35, 1.7)
		n.left = 5.0
	var want := (n.goal - n.p).normalized() * 1.5
	var t := Time.get_ticks_msec() * 0.001 + n.shade * 50.0
	want += Vector3(sin(t * 3.1), sin(t * 7.3) * 1.3, cos(t * 2.7)) * 0.9
	n.v = n.v.move_toward(want, dt * 7.0)
	n.p += n.v * dt
	n.yaw = rotate_toward(n.yaw, atan2(n.v.x, n.v.z), dt * 6.0)
	n.play("fly", 0.1)


# ------------------------------------------------------------------ hit

## The stretches of any animal between two points: as ZombieShow.passes(), with "animal".
func passes(from: Vector3, to: Vector3) -> Array:
	var out := []
	for n in animals:
		if n.state == Animal.DEAD or n.manner == "flutter":
			continue
		var mid := n.middle()
		if Geometry3D.get_closest_point_to_segment(mid, from, to).distance_to(mid) < n.reach():
			var parts := n.passes(from, to)
			if not parts.is_empty():
				# One wound per shot: where it matters most.
				var best: Dictionary = parts[0]
				for q: Dictionary in parts:
					if _weight(q.zone) > _weight(best.zone):
						best = q
				best["exit"] = parts[-1].exit
				best["enter"] = parts[0].enter
				best["normal"] = parts[0].normal
				out.append(best)
	return out


static func _weight(zone: String) -> int:
	return ["leg", "rump", "gut", "head", "body", "neck", "vitals", "brain"].find(zone)


## A bullet went through, see ZombieShow.shot().
func shot(part: Dictionary, speed: float, left: float) -> Dictionary:
	var load_: String = part.get("load", Ballistics.COMMON)
	var joules := (Ballistics.energy(speed, load_) - Ballistics.energy(left, load_)) * float(part.get("count", 1))
	return _hurt(part, joules, speed, left, false)


## Something swung by hand, see ZombieShow.blow().
func strike(part: Dictionary, joules: float, sharp: bool) -> Dictionary:
	return _hurt(part, joules * (4.0 if sharp else 2.2), 0.0, 0.0, true)


func _hurt(part: Dictionary, joules: float, speed: float, left: float, by_hand: bool) -> Dictionary:
	var n: Animal = part.animal
	var tough: float = n.nature.get("tough", 1.0)
	var zone: String = part.zone
	var damage := joules / tough * {"brain": 9.0, "head": 1.1, "neck": 3.0, "vitals": 2.6, "body": 1.6, "gut": 0.9, "rump": 0.7, "leg": 0.5}.get(zone, 1.0) as float
	n.health -= damage
	var was := n.alive()
	n.fright = player.global_position
	n.think = 0.0
	if not by_hand and n.manner != "deer":
		n.health = minf(n.health, 0.0 if zone != "leg" else n.health)      # small game doesn't survive a .45
	if n.manner != "deer" and n.manner != "rabbit" and n.manner != "squirrel":
		_feathers(n, part.enter)
	if was and not by_hand and n.manner == "deer":
		# Even hit in the heart a deer runs until it falls; hit elsewhere it takes longer, and leaves a trail.
		var takes: Array = {"vitals": [1.5, 6.0], "body": [8.0, 25.0], "gut": [25.0, 60.0], "head": [15.0, 60.0]}.get(zone, [])
		if zone in ["rump", "leg"] and n.lame:
			takes = [15.0, 40.0]                     # the second one
		if not takes.is_empty():
			n.doomed = minf(n.doomed, n.rng.randf_range(takes[0], takes[1]))
			n.health = maxf(n.health, 0.05)
	if n.health <= 0.0 and was:
		kill(n)
	elif was:
		n.bleeds = clampf(n.bleeds + damage, 0.25, 1.0)
		if zone in ["leg", "rump"]:
			n.lame = true
	return {"animal": n.nature.name, "kind": n.key, "zone": zone, "flesh": "torso", "part": "", "damage": damage * 100.0, "destroyed": false, "left": maxf(n.health, 0.0) * 100.0,
		"killed": was and not n.alive(), "deadly": n.doomed < INF, "speed": speed, "speed_out": left, "joules": joules, "severed": ""}


func kill(n: Animal) -> void:
	if not n.alive():
		return
	_killed[[n.herd.id, n.number]] = true
	n.bleeds = 0.0
	n.hop = 0.0
	if n.state in [Animal.FLY, Animal.SOAR, Animal.SIT, Animal.CLIMB]:
		if n.state == Animal.SIT or n.state == Animal.CLIMB:
			n.v = Vector3(n.rng.randf_range(-0.6, 0.6), 0.4, n.rng.randf_range(-0.6, 0.6))
			if n.tree.has("r"):
				n.v += Vector3(sin(n.around), 0, cos(n.around)) * 0.9
				n.yaw = n.around
		n.tree = {}
		n.pitch = 0.0
		n.state = Animal.FALL
		n.play("die", 0.15)
		return
	n.state = Animal.DYING
	n.play("die", 0.12)
	n.left = float(n.clip.secs) + 0.1
	_say(n, "thud", -4.0 if n.manner == "deer" else -16.0, 0.0 if n.manner != "deer" else 0.75)


## Out of the air or off a tree.
func _drop(n: Animal, dt: float, d: float) -> void:
	n.v.y -= 9.8 * dt
	n.v *= 1.0 - dt * 0.35
	n.p += n.v * dt
	n.yaw += dt * 5.0
	n.roll = lerpf(n.roll, 0.0, dt)
	var y := _ground(n, d)
	var sea := world.water_at(world.to_world(n.p))
	if not sea.is_empty() and float(sea[0]) > y:
		y = float(sea[0]) - 0.03
	if n.p.y <= y or n.p.y < y - 1.0:
		n.p.y = y
		_say(n, "thud", -12.0)
		_lie(n)


func _lie(n: Animal) -> void:
	n.state = Animal.DEAD
	n.left = LIES
	n.speed = 0.0
	n.v = Vector3.ZERO
	n.roll = 0.0
	n.play("die", 0.1)
	n.frame = float(n.clip.n)
	# Along the slope it lies on.
	var f := n.forward() * 0.4
	var s := n.forward().cross(Vector3.UP) * 0.4
	var at := n.p
	var h := []
	for q: Vector3 in [f, -f, s, -s]:
		n.p = at + q
		h.append(_ground(n, 0.0))
	n.p = at
	n.pitch = clampf(atan2(h[0] - h[1], 0.8), -0.7, 0.7)
	n.roll = clampf(atan2(h[3] - h[2], 0.8), -0.7, 0.7)
	if n.manner in ["deer", "rabbit"]:
		_stain(n.p + Vector3(0, 0.02, 0), 0.42 if n.manner == "deer" else 0.12)


func _bleed(n: Animal, dt: float) -> void:
	n.doomed -= dt
	if n.doomed <= 0.0:
		kill(n)
		return
	n.health -= dt * 0.009 * n.bleeds
	if n.health <= 0.0 and n.doomed == INF:
		n.doomed = 0.5
	# A trail to follow.
	n.circle -= maxf(n.speed, 0.3) * dt * (0.35 + n.bleeds)
	if n.circle < 0.0 or n.circle > 6.0:
		n.circle = n.rng.randf_range(0.9, 2.6)
		_stain(n.p + Vector3(n.rng.randf_range(-0.12, 0.12), 0.0, n.rng.randf_range(-0.12, 0.12)), n.rng.randf_range(0.05, 0.13) * (1.0 + n.bleeds))


func _stain(at: Vector3, wide: float, level := NAN) -> void:
	var w := world.to_world(at)
	var y := world.height_at(w) if is_nan(level) else level
	if is_nan(y):
		return
	var s := world.surface_at(w, at.y + 0.5)
	var up := Vector3.UP
	if not s.is_empty() and is_nan(level):
		y = s[0]
		up = s[1]
	var side := up.cross(Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)).normalized()
	_blood.set_instance_transform(_blood_at, Transform3D(Basis(side * wide * 2.0, up, side.cross(up) * wide * 2.0), Vector3(at.x, y + 0.022, at.z)))
	_blood_at = (_blood_at + 1) % BLOOD
	_blood.visible_instance_count = maxi(_blood.visible_instance_count, _blood_at if _blood_at > 0 else BLOOD)


static func _red() -> StandardMaterial3D:
	var m := (Bullets._dot("hole") as StandardMaterial3D).duplicate() as StandardMaterial3D
	var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var p := Vector2(x - 15.5, y - 15.5) / 16.0
			var r := p.length() * (1.0 + 0.22 * sin(p.angle() * 5.0) + 0.12 * sin(p.angle() * 9.0 + 1.0))
			im.set_pixel(x, y, Color(0.20, 0.012, 0.010, (1.0 - smoothstep(0.55, 0.78, r)) * 0.9))
	im.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(im)
	return m


func _feathers(n: Animal, at: Vector3) -> void:
	var tint: Color = {"goose": Color(0.62, 0.55, 0.46), "crow": Color(0.06, 0.06, 0.07), "hen_white": Color(0.95, 0.95, 0.92), "gull": Color(0.92, 0.92, 0.92), "cardinal": Color(0.75, 0.1, 0.07), "jay": Color(0.3, 0.45, 0.8),
		"goldfinch": Color(0.95, 0.8, 0.15), "hen_barred": Color(0.75, 0.75, 0.75), "hen_black": Color(0.08, 0.08, 0.09)}.get(n.key, Color(0.45, 0.32, 0.20))
	bullets.puff(at, Vector3.UP, tint, 18, 1.8)


# ------------------------------------------------------------------ taking the meat

func prompt(pad: bool) -> String:
	if not busy.is_empty():
		return "Field dressing the %s   %d %%" % [busy.n.nature.name, roundi(100.0 * (1.0 - busy.left / busy.of))]
	if target == null or not _my_turn():
		return ""
	return "%s   %s the %s" % ["X" if pad else "E", "Field dress" if target.manner == "deer" else "Pick up", target.nature.name]


func _my_turn() -> bool:
	for r: Object in rivals:
		if r.has_method("is_open") and r.is_open() or r.get("target") is Dictionary and not (r.get("target") as Dictionary).is_empty():
			return false
	return true


func _aim(delta: float) -> void:
	if not busy.is_empty():
		busy.left -= delta
		if busy.left <= 0.0 or busy.n.gone:
			_take(busy.n)
			busy = {}
			player.process_mode = Node.PROCESS_MODE_INHERIT
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.1
	target = null
	if player.vehicle != null and not (player.vehicle is Boat) or player.flying or player.climbing():
		return
	var eye := player.eyes() if player.vehicle == null else player.camera.global_position
	var dir := -player.camera.global_basis.z
	var best := 0.80
	for n in animals:
		if n.state == Animal.DEAD and float(n.nature.get("lb", 0.0)) > 0.0:
			var to: Vector3 = n.p + n.place().basis.orthonormalized() * (n.a.lies as AABB).get_center() - eye
			if to.length() < REACH + (0.5 if n.manner == "deer" else 0.0) and dir.dot(to.normalized()) > best:
				best = dir.dot(to.normalized())
				target = n


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and target != null and busy.is_empty() and _my_turn():
		dress(target)
		get_viewport().set_input_as_handled()


## Starts to take the meat of a dead animal.
func dress(n: Animal) -> void:
	if n.manner == "deer":
		busy = {"n": n, "left": 3.5, "of": 3.5}
		player.process_mode = Node.PROCESS_MODE_DISABLED
		_say(n, "cut", -6.0)
	else:
		_take(n)


func _take(n: Animal) -> void:
	var what: String = {"deer": "venison"}.get(n.manner, n.nature.name)
	var lb: float = n.nature.lb
	if n.manner == "deer":
		lb *= n.size / float(n.a.scale)
	lb = snappedf(lb, 0.1)
	var have: Array = bag.get(what, [0, 0.0])
	bag[what] = [int(have[0]) + 1, float(have[1]) + lb]
	n.gone = true
	target = null
	said.emit(("%d lb of venison" % roundi(lb) if n.manner == "deer" else "%s, %.1f lb" % [String(what).capitalize(), lb]) + "\nGame bag: " + bag_text())
	took.emit({"kind": n.key, "name": what, "lb": lb})


func bag_text() -> String:
	var parts := []
	var sum := 0.0
	for what: String in bag:
		sum += float(bag[what][1])
		parts.append("venison" if what == "venison" else "%d %s" % [bag[what][0], what])
	return ("%.0f lb (%s)" if sum >= 10.0 else "%.1f lb (%s)") % [sum, ", ".join(parts)]


# ------------------------------------------------------------------ voices

func _talk(n: Animal, dt: float, d: float) -> void:
	n.silent -= dt
	if n.silent > 0.0 or d > 190.0:
		return
	n.silent = n.rng.randf_range(9.0, 34.0)
	match n.key:
		"rooster":
			n.silent = n.rng.randf_range(28.0, 80.0)
			if n.state in [Animal.FEED, Animal.LOOK, Animal.GO]:
				_say(n, "crow", 3.0)
				n.state = Animal.LOOK
				n.play("call", 0.2)
				n.left = float(n.clip.secs)
		"hen_red", "hen_white", "hen_barred", "hen_buff", "hen_black":
			if d < 45.0:
				_say(n, "cluck", -8.0)
		"chick":
			n.silent = n.rng.randf_range(3.0, 9.0)
			if d < 20.0:
				_say(n, "peep", -16.0)
		"crow": _say(n, "caw", 2.0)
		"goose": _say(n, "honk", 2.0 if n.state == Animal.FLY else -4.0)
		"mallard", "mallard_hen": _say(n, "quack", -4.0)
		"gull": _say(n, "mew", -2.0)
		"loon":
			n.silent = n.rng.randf_range(25.0, 70.0)
			_say(n, "wail", 3.0)
		"crane": _say(n, "bugle", 3.0)
		"hawk":
			n.silent = n.rng.randf_range(30.0, 90.0)
			_say(n, "scream", 4.0)
		"turkey": _say(n, "gobble", 1.0)
		"pheasant": _say(n, "cackle", 0.0)
		"robin", "cardinal", "bluebird", "chickadee", "dove", "redwing", "jay", "goldfinch":
			if d < 90.0:
				_say(n, n.key, -4.0)
		"sparrow", "starling":
			if d < 35.0:
				_say(n, "chirp", -12.0)
		"woodpecker":
			if n.state == Animal.SIT:
				_say(n, "drum", -2.0)
		"gray_squirrel", "fox_squirrel", "black_squirrel", "red_squirrel":
			if n.state == Animal.SIT and d < 40.0:
				_say(n, "chatter", -6.0)


func _say(n: Animal, what: String, db: float, late := 0.0) -> void:
	var stream := WildlifeSound.get_sound(what)
	if stream == null:
		return
	var use: AudioStreamPlayer3D
	for s in _speakers:
		if not s.playing and not s.has_meta("waits"):
			use = s
			break
	if use == null:
		return
	use.stream = stream
	use.volume_db = db
	use.pitch_scale = n.rng.randf_range(0.93, 1.07)
	use.global_position = n.p + Vector3.UP * 0.2
	late += player.global_position.distance_to(n.p) / Ballistics.SOUND
	if late > 0.03:
		use.set_meta("waits", true)
		await get_tree().create_timer(late).timeout
		if not is_instance_valid(use):
			return
		use.remove_meta("waits")
	use.play()


# ------------------------------------------------------------------ drawing

static func view(n: Animal) -> float:
	return clampf(n.a.box.size.length() * 330.0, 48.0, 800.0)


func _in_view(planes: Array[Plane], n: Animal, d: float) -> bool:
	if d > view(n):
		return false
	if d < 14.0:
		return true                                      # its shadow may be in view
	var r := n.reach() + 1.2
	for q in planes.size():
		if planes[q].distance_to(n.p) > r:
			return false
	return true


func _crowd(k: int) -> MultiMeshInstance3D:
	if not _crowds.has(k):
		_crowds[k] = WildlifeModels.crowd(k, 16)
		add_child(_crowds[k])
	return _crowds[k]


func _draw(shown: Array) -> void:
	var count := {}
	for n: Animal in shown:
		var k: int = n.a.n
		var c: int = count.get(k, 0)
		var g := _crowd(k)
		if c >= g.multimesh.instance_count:
			g.multimesh.instance_count = c * 2           # empties it: the next frame has them all
			count[k] = 0
			continue
		g.multimesh.set_instance_transform(c, n.place())
		g.multimesh.set_instance_custom_data(c, Color(n.row, n.old_row, n.fade, n.shade))
		count[k] = c + 1
	for k: int in _crowds:
		var c: int = count.get(k, 0)
		_crowds[k].multimesh.visible_instance_count = c
		_crowds[k].visible = c > 0
