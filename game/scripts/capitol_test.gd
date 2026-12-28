class_name CapitolTest
extends Node
## Tests of the State Capitol (see Capitol). Its map tile has to be on this machine.
## `--headless --fixed-fps 60 -- --radius=0 --far=0 --capitol=check` finds out where one can get to on foot from the lawn,
## with all doors open and all furniture in place, and says which rooms and which things to search can't be reached.
## `--shot=out.png` with it draws plans, `out_4.0.png` and so on: green = can be reached, red = could be stood on.
## --round=x,y,radius,from,to lists the heights one gets to round a stair.
## --line=x0,y0,x1,y1 prints the heights along a line, * = can be reached.
## `--capitol=walk [--part=0/4] [--to=house,lantern]` lets the player walk there.
## `--capitol=views --shot=out.png [--look=house,rotunda]` (with a display) takes pictures, `out_house.png` and so on.
## Points are [east, north, height], from the middle of the rotunda and its ground floor.

const CELL := 0.16
const BOX := Rect2(-46.0, -64.0, 92.0, 128.0)
const STEP := 0.42                 ## as much higher may the next place be
const LIP := 0.09                  ## and as high an edge one gets over
const START := [44.5, 0.0, 0.0]    ## before the front stairs

## Where to: name -> where
const GOALS := {
	"rotunda": [3.0, 0.0, 4.0], "house": [0.0, 29.0, 10.2], "house_gallery": [0.0, 21.0, 16.9], "senate": [0.0, -30.0, 10.2],
	"court": [22.5, 2.0, 16.9], "library": [-22.0, -6.0, 10.2], "library_up": [-24.6, 14.0, 16.9], "governor": [23.0, 12.0, 10.2],
	"shop": [14.0, 9.0, 0.0], "museum": [-14.0, 9.0, 0.0], "attic": [8.5, -2.5, 28.0], "peristyle": [0.0, -10.6, 34.0],
	"platform": [3.5, 0.0, 53.6], "lantern": [1.55, 0.0, 62.0], "outlook": [-2.95, 0.0, 62.0],
}

## name -> [eye, what to look at]
const VIEWS := {
	"front": [[95.0, 30.0, 6.0], [0.0, 0.0, 24.0]], "portico": [[52.0, -14.0, 1.8], [26.0, 4.0, 12.0]], "back": [[-95.0, -60.0, 18.0], [0.0, 0.0, 22.0]],
	"above": [[120.0, 95.0, 95.0], [0.0, 0.0, 15.0]], "lawn": [[70.0, 0.0, 1.8], [0.0, 0.0, 38.0]], "north": [[24.0, 105.0, 3.0], [0.0, 20.0, 22.0]],
	"rotunda": [[4.6, -4.6, 5.7], [-3.0, 3.0, 12.0]], "dome": [[2.5, -2.5, 5.7], [0.0, 0.0, 45.0]], "glass": [[7.6, 1.0, 11.9], [-2.0, -1.0, 4.0]],
	"house": [[-7.5, 19.5, 12.2], [3.0, 38.0, 13.0]], "house_gallery": [[0.0, 22.0, 19.0], [0.0, 38.0, 11.0]], "senate": [[7.0, -18.5, 12.2], [-3.0, -36.0, 13.0]],
	"court": [[24.0, -5.5, 18.7], [19.0, 7.0, 18.6]], "library": [[-18.0, -8.0, 12.0], [-25.0, 10.0, 11.5]], "library_up": [[-17.0, 5.0, 18.7], [-26.0, -8.0, 12.0]],
	"governor": [[21.0, 14.8, 11.9], [24.0, 6.0, 11.2]], "hall": [[0.5, 18.0, 5.7], [0.0, 40.0, 5.5]], "under_glass": [[5.0, -5.0, 1.7], [-2.0, 2.0, 3.6]],
	"shop": [[11.0, 3.0, 1.8], [18.0, 15.0, 1.0]], "museum": [[-11.0, 3.2, 1.8], [-18.0, 14.0, 1.0]], "committee": [[10.8, 3.0, 5.8], [18.0, 16.0, 4.8]],
	"stairs": [[0.0, 9.2, 5.8], [0.0, 16.0, 8.0]], "attic": [[8.6, -2.6, 29.8], [4.0, -9.5, 30.0]], "platform": [[3.0, 3.0, 55.4], [-2.0, -2.0, 54.0]],
	"lantern": [[1.6, -1.6, 63.6], [-60.0, 60.0, 10.0]], "outlook": [[2.95, 0.3, 63.7], [120.0, 12.0, 30.0]],
}

var world: WorldStreamer
var player: Player
var bi := -1
var key := ""
var _o := Vector3.ZERO             ## where the middle of the rotunda is in the scene,
var _e := Vector3.ZERO             ## and one meter east
var _n := Vector3.ZERO             ## and north of it

# The places to stand on: the lists hold one entry each.
var _at := PackedVector3Array()
var _cell := PackedInt32Array()
var _first := PackedInt32Array()   ## of each cell of the grid, and one more
var _from := PackedInt32Array()    ## the place one comes from, -1 = can't be reached, -2 = the start
var _wide := 0


func run(main: Node, args: Dictionary) -> void:
	world = main.streamer
	player = main.player
	if args.capitol == "views":
		RenderingServer.render_loop_enabled = false
	for _f in 10:
		await get_tree().process_frame
	if not await _go():
		print("CAPITOL not on the map")
	else:
		match args.capitol:
			"walk": await _walk(args)
			"views": await _views(main, args)
			_: await _check(args)
	get_tree().quit()


func _scene(p: Array) -> Vector3:
	return _o + _e * float(p[0]) + _n * float(p[1]) + Vector3.UP * float(p[2])


func _go() -> bool:
	var k := Capitol.TILE
	var spot := func(p: Vector2) -> Vector3:
		var uv := Capitol.to_tile(p)
		return world.to_scene(Vector2(k.x * 1000.0 + uv.x, (k.y + 1) * 1000.0 - uv.y), Capitol.Z)
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	player.global_position = spot.call(Vector2.ZERO) + Vector3.UP * 5.6
	for _f in 5:
		await get_tree().process_frame             # (the world's origin moves along)
	world.load_now(Vector2(k) * 1000.0 + Vector2.ONE * 500.0, 0)
	_o = spot.call(Vector2.ZERO)
	_e = spot.call(Vector2(1, 0)) - _o
	_n = spot.call(Vector2(0, 1)) - _o
	var buildings: Array = world._loaded[k].data.vec.buildings
	for n in buildings.size():
		if buildings[n].has("cap"):
			bi = n
	key = "%d_%d_%d" % [k.x, k.y, bi]
	return bi >= 0 and await _settle()


## Wait for the inside, and for what stands round the player.
func _settle(quiet := 150, longest := 60000) -> bool:
	var since := Time.get_ticks_msec()
	var busy := since                                           # (when it last was; the world looks for more only now and then)
	var calm := 0                                               # (frames since; some take a second)
	while Time.get_ticks_msec() - since < longest:
		await get_tree().process_frame
		var it: Dictionary = world._interiors.get(key, {})
		if it.get("node") == null or world.furniture.pending() > 0 or it.get("mart", {}).values().has("asked") or it.get("far", {}).values().has(null):
			busy = Time.get_ticks_msec()
			calm = 0
			continue
		calm += 1
		if calm > 8 and Time.get_ticks_msec() - busy > quiet:
			return true
		OS.delay_msec(2)
	return false


# ------------------------------------------------------------------ where one can get to

## All the furniture at once, not only what is near the player. Gives back what can be searched: [name, box, Transform3D].
func _furnish() -> Array:
	var it: Dictionary = world._interiors[key]
	var out := []
	var counts := {}
	var most := [0, ""]
	for e: Dictionary in it.homes:
		var r := HomeFurnish.build([e])
		if not r.has("main"):
			continue
		var node := FurnitureStreamer._node(r)
		it.node.add_child(node)
		var name_ := "%s at %s, %.1f" % [e.place, (e.cell as Rect2).get_center().round() * Vector2(1, -1), float(e.z) - Capitol.Z]
		if int(r.vertices) > int(most[0]):
			most = [r.vertices, name_]
		counts[e.place] = int(counts.get(e.place, 0)) + int(r.pieces)
		for c: Dictionary in r.get("containers", []):
			out.append(["%s: %s" % [name_, c.get("name", c.get("n", "?"))], c.box, it.node.global_transform * (c.at as Transform3D)])
	print("CAPITOL furniture %s, most vertices at once: %s" % [counts, most])
	return out


func _open_doors() -> int:
	var n: int = InteriorBuilder.all_doors(world.door_of(Capitol.TILE, bi)).size()
	for door in n:
		world.openings.set_locked(key, door, false)
		world.openings.set_door(key, door, true)
	return n


## Every place where the player could stand, and how to get there.
func _explore() -> void:
	var space := player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1 | FenceKit.OPEN_LAYER
	ray.exclude = [player.get_rid()]
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = 1.58
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = body
	room.collision_mask = 1 | FenceKit.OPEN_LAYER
	room.exclude = [player.get_rid()]
	_wide = int(BOX.size.x / CELL)
	var deep := int(BOX.size.y / CELL)
	for j in deep:
		for i in _wide:
			_first.append(_at.size())
			var p := Vector3(BOX.position.x + (i + 0.5) * CELL, 66.0, BOX.position.y + (j + 0.5) * CELL)
			var foot := _o + _e * p.x + _n * p.z
			var top := 66.0
			var over := 99.0
			while top > -2.0:
				ray.from = foot + Vector3.UP * top
				ray.to = foot - Vector3.UP * 3.0
				var hit := space.intersect_ray(ray)
				if hit.is_empty():
					break
				var h: float = hit.position.y - _o.y
				var low := over - h < 1.75         # (no room under the last thing: a ceiling under its floor, or below a table)
				top = h - 0.05
				over = h
				if low or absf(hit.normal.y) < 0.64:
					continue
				room.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * (0.20 + 0.79))
				if space.intersect_shape(room, 1).is_empty():
					_at.append(Vector3(p.x, h, p.z))
					_cell.append(j * _wide + i)
	_first.append(_at.size())
	_from.resize(_at.size())
	_from.fill(-1)
	var here := _nearest(START, false)
	if here < 0:
		return
	_from[here] = -2
	var todo := PackedInt32Array([here])
	var next := 0
	while next < todo.size():
		var a := todo[next]
		next += 1
		var c := _cell[a]
		var i := c % _wide
		for d: int in [1, -1, _wide, -_wide, _wide + 1, _wide - 1, -_wide + 1, -_wide - 1]:
			if c + d < 0 or c + d >= _first.size() - 1 or absi((c + d) % _wide - i) > 1:
				continue
			for b in range(_first[c + d], _first[c + d + 1]):
				if _from[b] == -1 and absf(_at[b].y - _at[a].y) < STEP and _smooth(space, ray, room, a, b):
					_from[b] = a
					todo.append(b)


## Nothing to stumble over from one place to the next, and at a corner room to get round it?
func _smooth(space: PhysicsDirectSpaceState3D, ray: PhysicsRayQueryParameters3D, room: PhysicsShapeQueryParameters3D, a: int, b: int) -> bool:
	var p := _o + _e * _at[a].x + _n * _at[a].z + Vector3.UP * _at[a].y
	var q := _o + _e * _at[b].x + _n * _at[b].z + Vector3.UP * _at[b].y
	if absf(p.y - q.y) > 0.04:
		var was := p.y
		for k in 8:
			var m := p.lerp(q, (k + 1) / 8.0)
			ray.from = m + Vector3.UP * 0.5
			ray.to = m - Vector3.UP * 0.5
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y - was) > LIP:
				return false
			was = hit.position.y
	if absi(_cell[a] - _cell[b]) in [1, _wide]:
		return true
	room.transform = Transform3D(Basis.IDENTITY, (p + q) * 0.5 + Vector3.UP * (0.20 + 0.79))
	return space.intersect_shape(room, 1).is_empty()


## The place nearest to a point; `known`: only among those one can get to.
func _nearest(p: Array, known := true, within := 1.0) -> int:
	var best := -1
	var least := within
	var q := Vector3(p[0], p[2], p[1])
	var n := int(ceilf(within / CELL)) + 1
	var ci := int((q.x - BOX.position.x) / CELL)
	var cj := int((q.z - BOX.position.y) / CELL)
	for j in range(maxi(0, cj - n), mini(int(BOX.size.y / CELL), cj + n + 1)):
		for i in range(maxi(0, ci - n), mini(_wide, ci + n + 1)):
			for a in range(_first[j * _wide + i], _first[j * _wide + i + 1]):
				if absf(_at[a].y - q.y) < 1.2 and (not known or _from[a] != -1):
					var d := Vector2(_at[a].x - q.x, _at[a].z - q.z).length() + absf(_at[a].y - q.y) * 0.3
					if d < least:
						least = d
						best = a
	return best


func _check(args: Dictionary) -> void:
	var things := _furnish()
	var doors := _open_doors()
	for _f in 90:
		await get_tree().physics_frame
	var before := Time.get_ticks_msec()
	_explore()
	var known := 0
	for a in _from:
		known += int(a != -1)
	print("CAPITOL %d places to stand, %d reached from the lawn, %d outside doors, in %d ms" % [_at.size(), known, doors, Time.get_ticks_msec() - before])
	if args.has("path"):
		for z: float in Capitol.FLOORS + [Capitol.ATTIC, Capitol.PERISTYLE, 53.6, Capitol.LANTERN]:
			_plan(z).save_png("%s_%.1f.png" % [String(args.path).get_basename(), z])
	if args.has("line"):
		var q := Array(String(args.line).split(",")).map(func(x): return float(x))
		for n in int(Vector2(q[0] - q[2], q[1] - q[3]).length() / CELL) + 1:
			var p := Vector2(q[0], q[1]).move_toward(Vector2(q[2], q[3]), n * CELL)
			var c := int((p.y - BOX.position.y) / CELL) * _wide + int((p.x - BOX.position.x) / CELL)
			print("  %s: %s" % [p.snappedf(0.01), range(_first[c], _first[c + 1]).map(func(a): return "%.2f%s" % [_at[a].y, "" if _from[a] == -1 else "*"])])
	if args.has("round"):
		var q := Array(String(args.round).split(",")).map(func(x): return float(x))
		var high := {}
		for a in _at.size():
			var d := Vector2(_at[a].x - q[0], _at[a].z - q[1])
			if d.length() < q[2] and _from[a] != -1 and _at[a].y > q[3] and _at[a].y < q[4]:
				high[snappedf(_at[a].y, 0.1)] = Vector2(d.length(), d.angle() / TAU).snappedf(0.01)
		var keys := high.keys()
		keys.sort()
		print("  reached there: %s" % [keys.map(func(k): return "%.1f %s" % [k, high[k]])])
	var bad := 0
	for goal: String in GOALS:
		if _nearest(GOALS[goal], true, 1.5) < 0:
			bad += 1
			print("  can't get to: %s" % goal)
	var seen := {}
	for e: Dictionary in world._interiors[key].homes:
		if seen.has(e.room_n):
			continue
		seen[e.room_n] = true
		var poly: PackedVector2Array = e.poly
		var n := 0
		var all := 0
		for a in _at.size():
			if absf(_at[a].y - float(e.z) + Capitol.Z) < 0.2 and Geometry2D.is_point_in_polygon(Vector2(_at[a].x, -_at[a].z), poly):
				all += 1
				n += int(_from[a] != -1)
		if n < all * 0.7 or n < 12:
			bad += 1
			print("  room %s at %s, %.1f: %d of %d places can be reached" % [e.place, Vector2(_mid(poly).x, -_mid(poly).y).snappedf(0.1), float(e.z) - Capitol.Z, n, all])
	var out := 0
	for c: Array in things:
		var at: Transform3D = c[2]
		var box: AABB = c[1]
		var d: Vector3 = at * box.get_center() - _o
		var p := [d.dot(_e), d.dot(_n), d.y]
		var ok := _in_reach(c[2], c[1], p)
		if not ok:
			out += 1
			if out <= 40 or args.has("all"):
				print("  out of reach: %s at %.1f %.1f %.1f" % ([c[0]] + p))
	print("CAPITOL check: %d things to search, %d out of reach; %d rooms or goals bad" % [things.size(), out, bad])


func _plan(z: float) -> Image:
	var deep := int(BOX.size.y / CELL)
	var m := Image.create(_wide, deep, false, Image.FORMAT_RGB8)
	for c in _wide * deep:
		for a in range(_first[c], _first[c + 1]):
			var h := _at[a].y - z
			if h > -2.0 and h < 2.5:
				m.set_pixel(c % _wide, deep - 1 - c / _wide, Color(0.1, 0.55 + h * 0.15, 0.2) if _from[a] != -1 else Color(0.65 + h * 0.13, 0.1, 0.1))
	m.resize(_wide * 2, deep * 2, Image.INTERPOLATE_NEAREST)
	return m


## Is there a place from which the searcher would find this box? (As in Searcher.find().)
func _in_reach(there: Transform3D, box: AABB, p: Array) -> bool:
	var back := there.affine_inverse()
	var wide := box.grow(Searcher.PAD)
	var space := player.get_world_3d().direct_space_state
	var n := int((Searcher.FAR + maxf(box.size.x, box.size.z) * 0.5) / CELL)
	var ci := int((float(p[0]) - BOX.position.x) / CELL)
	var cj := int((float(p[1]) - BOX.position.y) / CELL)
	for j in range(maxi(0, cj - n), mini(int(BOX.size.y / CELL), cj + n + 1)):
		for i in range(maxi(0, ci - n), mini(_wide, ci + n + 1)):
			for a in range(_first[j * _wide + i], _first[j * _wide + i + 1]):
				if _from[a] == -1 or absf(_at[a].y + 1.0 - float(p[2])) > 1.8:
					continue
				var eye := _scene([_at[a].x, _at[a].z, _at[a].y + 1.62])
				var from := back * eye
				var near := from.clamp(box.position, box.end)
				for aim: Vector3 in [box.get_center(), near.lerp(box.get_center(), 0.2)]:
					var hit: Variant = wide.intersects_segment(from, aim)
					if hit == null or from.distance_to(hit) > Searcher.FAR:
						continue
					var q := PhysicsRayQueryParameters3D.create(eye, there * (hit as Vector3), 1, [player.get_rid()])
					var r := space.intersect_ray(q)
					if r.is_empty() or ((r.collider as Node).is_in_group("furniture") and (r.position as Vector3).distance_to(there * (hit as Vector3)) < 0.30):
						return true
	return false


static func _mid(poly: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for p in poly:
		m += p / poly.size()
	return m


# ------------------------------------------------------------------ on foot

func _walk(args: Dictionary) -> void:
	_furnish()
	_open_doors()
	for _f in 90:
		await get_tree().physics_frame
	_explore()
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var ok := 0
	var tried := 0
	var names := GOALS.keys()
	if args.has("to"):
		names = String(args.to).split(",")
	for g in names.size():
		if g % int(part[1]) != int(part[0]):
			continue
		tried += 1
		var a := _nearest(GOALS[names[g]], true, 1.5)
		if a < 0:
			print("  no way to %s" % names[g])
			continue
		var way := PackedVector3Array()
		while a >= 0:
			way.append(_at[a])
			a = _from[a]
		way.reverse()
		ok += int(await _follow(names[g], way))
	print("CAPITOL walk: %d of %d" % [ok, tried])


## The player walks along these places, always toward the last one that is straight ahead.
func _follow(goal: String, way: PackedVector3Array) -> bool:
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	player.global_position = _scene([way[0].x, way[0].z, way[0].y + 0.1])
	for _f in 3:
		await get_tree().physics_frame
	player.set_flying(false)
	var at := 0
	var stuck := 0
	var frames := 0
	while at < way.size() - 1:
		var p := player.global_position - _o
		var here := Vector3(p.dot(_e), p.y, p.dot(_n))
		var before := at
		for q in range(at, mini(at + 10, way.size())):
			if Vector2(here.x - way[q].x, here.z - way[q].z).length() < 0.22 and absf(here.y - way[q].y) < 0.9:
				at = q
		var to := way[mini(at + (1 if stuck > 15 or absf(way[at].y - way[mini(at + 3, way.size() - 1)].y) > 0.1 else 3), way.size() - 1)]
		var d := _e * (to.x - here.x) + _n * (to.z - here.z)
		if stuck > 20 and stuck % 40 > 20:
			# Step aside, as anybody would, from what is in the way.
			for k in player.get_slide_collision_count():
				var c := player.get_slide_collision(k)
				for m in c.get_collision_count():
					var w := c.get_normal(m)
					if w.y < 0.6:
						d = d.normalized() + Vector3(w.x, 0, w.z) * 1.2
		player.set_look(atan2(-d.x, -d.z), 0.0)
		player.auto_move = Vector2(0, -1)
		await get_tree().physics_frame
		frames += 1
		stuck = 0 if at > before else stuck + 1
		if stuck > 150:
			player.auto_move = Vector2.ZERO
			for k in player.get_slide_collision_count():
				var c := player.get_slide_collision(k)
				for m in c.get_collision_count():
					var g := c.get_position(m) - _o
					print("    touches %s, normal %s" % [Vector3(g.dot(_e), g.y, g.dot(_n)).snappedf(0.01), c.get_normal(m).snappedf(0.01)])
			print("    way: %s" % [Array(way.slice(maxi(0, at - 3), at + 6)).map(func(w): return w.snappedf(0.01))])
			var hit := player.get_last_slide_collision()
			print("  %s: stuck after %d of %d at %s, on the way to %s%s" % [goal, at, way.size(), here.snappedf(0.01), to.snappedf(0.01),
				"" if hit == null else ", against %s, normal %s" % [String(hit.get_collider().get_path()).right(50), hit.get_normal().snappedf(0.01)]])
			return false
	player.auto_move = Vector2.ZERO
	print("  %s: %.0f m on foot in %.0f s" % [goal, way.size() * CELL, frames / 60.0])
	return true


# ------------------------------------------------------------------ pictures

func _views(main: Node, args: Dictionary) -> void:
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "74"))
	cam.near = 0.05
	cam.far = 4000.0
	add_child(cam)
	main.hud.visible = false
	player.visible = false
	var names := VIEWS.keys()
	if args.has("look"):
		names = String(args.look).split(",")
	await get_tree().create_timer(1.6).timeout                  # (the windows turn clear)
	for name_: String in names:
		var eye := _scene(VIEWS[name_][0])
		player.set_flying(true)
		player.velocity = Vector3.ZERO
		player.global_position = eye - Vector3.UP * 1.6
		var outside := Vector2(VIEWS[name_][0][0], VIEWS[name_][0][1]).length() > 60.0
		if not await _settle(1200, 4000 if outside else 40000) and not outside:
			print("  %s: the inside did not come" % name_)
		cam.current = true
		cam.global_position = eye
		cam.look_at(_scene(VIEWS[name_][1]))
		# Only what gets saved is drawn.
		RenderingServer.render_loop_enabled = true
		for _f in 3:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var file := "%s_%s.png" % [String(args.path).get_basename(), name_]
		main.get_viewport().get_texture().get_image().save_png(file)
		print("Saved %s  draw calls %d, triangles %d, after %.0f s" % [file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec() / 1000.0])
