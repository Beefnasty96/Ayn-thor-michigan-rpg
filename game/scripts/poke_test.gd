class_name PokeTest
extends Node
## Does anything of the inside of a building stick out through its outside walls?
##   godot --headless -- --radius=0 --far=0 --poke=scan --at=LON,LAT [--tiles=1] [--count=150] [--skip=0] [--what=1]
## Goes through the buildings of the tiles around there and compares every corner of what is drawn
## inside (stairs, railings, walls between rooms, furniture) with the outline.
##   ... --poke=rooms: which walls between rooms end in a window, and which ceilings don't reach the outside walls.
##       --seams=1 also looks from inside at where walls and ceilings meet: does anything but the house show?
##   ... --poke=glass: how many windows each kind of building has, and how much of its walls they are.
##   ... --poke=tall --count=3: builds the insides of the highest buildings: how many floors, how long it takes, how big they are.
##   ... --poke=cracks: do the walls inside meet everywhere, or is there a line between two of them that one sees through?
##   ... --poke=gaps [--count=300]: where buildings touch, can anybody look into one from the street, past the end of a wall?
##   ... --poke=leaves [--tiles=9]: has every door a leaf, in a wall of its building, that is drawn from everywhere near?
##   ... --poke=ways: can you walk from each opening between the pieces of a tall building (Skywalks) to the stairs and the doors outside?

const MOST := 0.004          ## how far something may be out before anybody sees it (meters)

var main: Node3D


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	var world: WorldStreamer = main.streamer
	var c := world.tile_of(world.to_world(main.player.global_position))
	while world.catalog.status(c) == MapCatalog.NEED_PACK:
		await get_tree().process_frame
	var most := int(args.get("count", 150))
	var skip := int(args.get("skip", 0))
	var count := int(args.get("tiles", 1))
	var side := ceili(sqrt(count))
	var seen := 0
	var bad := {"inside": 0, "furniture": 0}
	var rooms: bool = args.poke == "rooms"
	var ends := [0, 0, 0]        # walls that end at an outside wall, in a window, buildings with one of those
	var gaps := 0
	var kinds := {}
	var list := []
	for n in count:
		var k := c + Vector2i(n % side - side / 2, n / side - side / 2)
		var t := WorldStreamer._source(world.catalog, k)
		if t.is_empty():
			continue
		var tile := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, world.assets.shared)
		if args.poke == "glass":
			_count_glass(t, tile)
			continue
		if args.poke == "gaps":
			_look_between(k, t, tile, int(args.get("count", 100000)))
			continue
		if args.poke == "leaves":
			_check_leaves(k, t, tile, list)
			continue
		if args.poke == "ways":
			_walk_ways(t, tile)
			continue
		if args.poke == "tall":
			_tallest(t, tile, most, skip)
			continue
		for bi in tile.doors.size():
			if (tile.doors[bi] as Dictionary).is_empty():
				continue
			seen += 1
			if seen <= skip or seen > skip + most:
				continue
			var b: Dictionary = t.vec.buildings[bi]
			var plan: Dictionary = tile.doors[bi]
			var r := InteriorBuilder.build(b, t, plan)
			if r.is_empty():
				continue
			var ring := InteriorBuilder._ring(b)
			if args.poke == "cracks":
				var cracks := _cracks(r.mesh, ring, plan, int(r.floors), tile.buildings)
				gaps += 1 if not cracks.is_empty() else 0
				for h: Array in cracks:
					var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + h[1].x, (k.y + 1) * 1000.0 - h[1].y))
					list.append([h[0], "%s of a %s, tile %s building %d at %.6f,%.6f" % [h[2], plan.kind, k, bi, ll.x, ll.y]])
				continue
			if rooms:
				var hits := _in_windows(r.mesh, ring, plan, ends)
				ends[2] += 1 if not hits.is_empty() else 0
				var open := _open_ceilings(r.mesh, ring, plan, int(r.floors))
				if args.has("seams"):
					open += _seams(r, ring, plan, tile.buildings)
				gaps += 1 if not open.is_empty() else 0
				if not hits.is_empty() or not open.is_empty():
					kinds[plan.kind] = int(kinds.get(plan.kind, 0)) + 1
				for h: Array in hits + open:
					var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + h[1].x, (k.y + 1) * 1000.0 - h[1].y))
					list.append([h[0], "%s of a %s, tile %s building %d at %.6f,%.6f" % [h[2], plan.kind, k, bi, ll.x, ll.y]])
				continue
			var out := {"inside": _worst(r.mesh, ring, plan)}
			var homes: Array = r.homes.filter(func(e): return int(e.k) in [0, 1])
			out["furniture"] = [0.0, Vector3.ZERO]
			if out.inside[0] > MOST and args.has("what"):
				var arr: Array = r.mesh.surface_get_arrays(0)
				for q in range(0, arr[Mesh.ARRAY_VERTEX].size()):
					if (arr[Mesh.ARRAY_VERTEX][q] as Vector3).is_equal_approx(out.inside[1]):
						var tint: Color = arr[Mesh.ARRAY_COLOR][q]
						print("    building %d: %s facing %s, material %d, corners %s, storeys %d x %.2f" % [bi, out.inside[1], arr[Mesh.ARRAY_NORMAL][q], roundi(tint.a * 255.0),
							arr[Mesh.ARRAY_VERTEX].slice(q - 3, q + 4), plan.facade.floors, plan.facade.storey])
			if not homes.is_empty():
				var f := HomeFurnish.build(homes)
				for part: String in ["main", "fine"]:
					var w := _worst(f.get(part), ring, plan)
					if w[0] > out.furniture[0]:
						out.furniture = w
				if out.furniture[0] > MOST and args.has("what"):
					_blame(homes, ring, plan)
			for what: String in out:
				if float(out[what][0]) > MOST:
					bad[what] += 1
					var at: Vector3 = out[what][1]
					var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.z))
					list.append([out[what][0], "%s of a %s, tile %s building %d, %.1f cm out at %.6f,%.6f, %.1f m up" % [what, plan.kind, k, bi, float(out[what][0]) * 100.0,
						ll.x, ll.y, at.y - float(plan.floor)]])
	if args.poke in ["glass", "tall", "ways", "gaps"]:
		get_tree().quit()
		return
	if args.poke == "leaves":
		for l: Array in list.slice(0, int(args.get("list", 25))):
			print("  ", l[1])
		print("AUTOTEST leaves: %d doors in %d groups, the farthest %.0f m from the middle of its group; wrong: %d" % [_leaves[0], _leaves[1], _leaves[2], list.size()])
		get_tree().quit(1 if not list.is_empty() or _leaves[0] == 0 else 0)
		return
	list.sort_custom(func(a, b): return a[0] > b[0])
	for l: Array in list.slice(0, int(args.get("list", 25))):
		print("  ", l[1])
	if args.poke == "cracks":
		var how := {}
		for l: Array in list:
			var mm := roundi(float(l[0]) * 1000.0)
			how[mm] = int(how.get(mm, 0)) + 1
		how.sort()
		print("AUTOTEST cracks: %d buildings, %d of them with %d cracks between walls; by mm: %s" % [clampi(seen - skip, 0, most), gaps, list.size(), how])
		get_tree().quit(1 if not list.is_empty() else 0)
		return
	if rooms:
		print("AUTOTEST rooms: %d buildings, %d walls end at an outside wall, %d of them in a window (%d buildings); ceilings with a gap: %d buildings %s" % [
			clampi(seen - skip, 0, most), ends[0], ends[1], ends[2], gaps, kinds])
		get_tree().quit(1 if not list.is_empty() else 0)
		return
	print("AUTOTEST poke: %d buildings, through the wall: inside of %d, furniture of %d" % [clampi(seen - skip, 0, most), bad.inside, bad.furniture])
	get_tree().quit(1 if not list.is_empty() else 0)


var _leaves := [0, 0, 0.0]           ## doors, groups of leaves, how far the farthest leaf is from the middle of its group


## Has every door a leaf, does it stand in a wall of its building, and is it drawn from everywhere near?
## A leaf is shown and hidden with all of its MultiMesh, by how far the middle of that is from the eye:
## when a tile's leaves were all one, every door in the corners of a tile was open to look through.
func _check_leaves(k: Vector2i, t: Dictionary, tile: Dictionary, list: Array) -> void:
	var boxes := {}                      # MultiMesh -> the box round the middles of its leaves
	var all := []
	for bi in tile.doors.size():
		for d: Dictionary in InteriorBuilder.all_doors(tile.doors[bi]):
			all.append([bi, d])
			if d.has("mm"):
				var at := InteriorBuilder.door_xform(d, 0.0).origin
				boxes[d.mm] = (boxes[d.mm] as AABB).expand(at) if boxes.has(d.mm) else AABB(at, Vector3.ZERO)
	_leaves[0] += all.size()
	_leaves[1] += boxes.size()
	if boxes.size() != (tile.door_mm as Array).size():
		list.append([1000.0, "tile %s: %d groups of leaves are drawn, the doors are in %d" % [k, (tile.door_mm as Array).size(), boxes.size()]])
	for e: Array in all:
		var d: Dictionary = e[1]
		var why := ""
		var far := 0.0
		if not d.has("mm") or int(d.slot) >= (d.mm as MultiMesh).instance_count:
			why = "has no leaf"
			far = 1000.0
		else:
			far = (boxes[d.mm] as AABB).get_center().distance_to(InteriorBuilder.door_xform(d, 0.0).origin)
			_leaves[2] = maxf(_leaves[2], far)
			# (The eye may be DOOR_VIEW from the leaf and that much farther from the middle.)
			var reach := float((d.mm as MultiMesh).get_meta("reach", 0.0))
			if far > reach + 0.01:
				why = "is %.0f m from the middle of its group of leaves, which is drawn only %.0f m farther than a leaf has to be" % [far, reach]
			elif reach > 260.0:
				why = "is in a group of leaves that reaches %.0f m: too many are drawn from far away" % reach
		if why == "":
			# In a wall: both ends on the outline, the inside behind it.
			var ring := InteriorBuilder._ring(t.vec.buildings[e[0]])
			var c: Vector2 = d.c
			var off := INF
			for q in ring.size():
				off = minf(off, c.distance_to(Geometry2D.get_closest_point_to_segment(c, ring[q], ring[(q + 1) % ring.size()])))
			if off > 0.3:
				why = "is %.1f m from the walls" % off
				far = off
			elif not Geometry2D.is_point_in_polygon(c + (d.in as Vector2) * 0.4, ring):
				why = "opens to the outside on both sides"
				far = 1.0
		if why != "":
			var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + d.c.x, (k.y + 1) * 1000.0 - d.c.y))
			list.append([far, "a door of a %s %s, tile %s building %d, at %.6f,%.6f" % [(tile.doors[e[0]] as Dictionary).get("kind", "building"), why, k, e[0], ll.x, ll.y]])


## Which pieces it is (--what=1).
func _blame(homes: Array, ring: PackedVector2Array, plan: Dictionary) -> void:
	for e: Dictionary in homes:
		var h := HomeFurnish.furnisher(e)
		for p: Dictionary in h.furnish(e):
			var maker := MilitaryMaker.new()
			maker.make(p.d, p.s, p.l, HomeFurnish.place(h.s.frame, p, float(e.z)), int(p.seed))
			HomeFurnish._push_in(maker, h.s, [0, 0, 0, 0], 0, 0)
			for m: ArrayMesh in [maker.main.mesh(), maker.fine.mesh()]:
				var w := _worst(m, ring, plan)
				if w[0] > MOST:
					print("    %s in %s of a %s: %.1f cm; %s side %d turn %.2f, room %s whole %s area %.1f, walls %s; middle inside %s, worst at %s" % [p.d.id, h.s.role, plan.kind, w[0] * 100.0, p.at, p.side, p.turn, h.s.box, h.s.whole, h.s.area,
						h.s.walls.filter(func(x): return x.side == p.side).map(func(x): return [snappedf(x.at, 0.001), snappedf(x.t0, 0.01), snappedf(x.t1, 0.01), x.outside]),
						Geometry2D.is_point_in_polygon(h.s.frame.to_uv((p.at as Rect2).get_center()), ring), w[1]])


## The corner of a mesh farthest outside the outline, above the floor: [meters, where]. Not the steps at
## the front doors, which are lower.
static func _worst(mesh: Variant, ring: PackedVector2Array, plan: Dictionary) -> Array:
	var worst := [0.0, Vector3.ZERO]
	if mesh == null:
		return worst
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var done := {}
	for s in (mesh as ArrayMesh).get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p := Vector2(v.x, v.z)
			if v.y < float(plan.floor) + 0.02 or done.has(p):
				continue
			done[p] = true
			# (Asked twice: the answer is wrong for the odd point in line with a corner.)
			if box.has_point(p) and (Geometry2D.is_point_in_polygon(p, ring) or Geometry2D.is_point_in_polygon(p + Vector2(0.0013, 0.0007), ring)):
				continue
			var away := INF
			for q in ring.size():
				away = minf(away, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
			if away > worst[0]:
				worst = [away, v]
	return worst


## Walls between rooms that end in the opening of a window: [[how far in, where, text]].
static func _in_windows(mesh: ArrayMesh, ring: PackedVector2Array, plan: Dictionary, ends: Array) -> Array:
	var out := []
	var look: Dictionary = plan.facade
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var done := {}
	for i in v.size():
		if absf(uv2[i].x - 1.0) > 0.01 or custom[i * 4] > 0.0:
			continue
		var level := floori((v[i].y - float(look.floor) + 0.05) / float(look.storey))
		if v[i].y > float(look.floor) + level * float(look.storey) + 0.5 or level < 0 or level >= int(look.floors):
			continue
		var p := Vector2(v[i].x, v[i].z)
		var key := Vector3i(roundi(p.x * 4.0), roundi(p.y * 4.0), level)
		if done.has(key):
			continue
		for q in ring.size():
			var a := ring[q]
			var e := (ring[(q + 1) % ring.size()] - a).normalized()
			var s := (p - a).dot(e)
			if absf((p - a).cross(e)) > 0.04 or s < 0.15 or s > float(look.walls[q].seg) - 0.15:
				continue
			done[key] = true
			ends[0] += 1
			var into := into_window(look, plan, q, s, level)
			if into > 0.015:            # (the posts of a glass front are 2 cm narrower than a wall)
				ends[1] += 1
				out.append([into, p, "wall %.0f cm into a window (%.1f m of %.1f, style %d, storey %d)" % [into * 100.0, s, look.walls[q].seg,
					look.walls[q].g if level == 0 else look.walls[q].u, level]])
			break
	return out


## How far the point s meters along outside wall q is from the edge of the window it is in, 0 if in none.
static func into_window(look: Dictionary, plan: Dictionary, q: int, s: float, level: int) -> float:
	var w: Dictionary = look.walls[q]
	var style: int = w.g if level == 0 else w.u
	if not Facade.is_glass(style) or int(w.n) == 0 or level < int(w.from):
		return 0.0
	var bay := (s - Facade.MARGIN) / float(w.bw)
	if bay < 0.0 or bay >= float(w.n):
		return 0.0
	if level == 0:
		for pc: Array in Facade.pieces(w, InteriorBuilder.door_gaps(InteriorBuilder.all_doors(plan), q), 0.0, 0.0, look.storey, look.storey):
			if not pc[4] and s >= float(pc[0]) and s <= float(pc[1]):
				return 0.0
	return maxf(Facade.window_width(style, w.bw) * 0.5 - absf(bay - floorf(bay) - 0.5) * float(w.bw), 0.0)


## Places right beside the outside walls without a ceiling over them.
static func _open_ceilings(mesh: ArrayMesh, ring: PackedVector2Array, plan: Dictionary, floors: int) -> Array:
	var look: Dictionary = plan.facade
	var out := []
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var level := floors - 1
	var top := float(look.floor) + floors * float(look.storey)
	var tris := []
	for i in range(0, idx.size(), 3):
		if n[idx[i]].y < -0.9 and absf(v[idx[i]].y - top) < 0.05:
			var t := []
			for j in 3:
				t.append(Vector2(v[idx[i + j]].x, v[idx[i + j]].z))
			tris.append(t)
	for q in ring.size():
		var a := ring[q]
		var d := ring[(q + 1) % ring.size()] - a
		var e := d.normalized()
		for m in range(1, int(d.length() / 0.5)):
			for deep: float in [0.10, 0.05, 0.02]:
				var p := a + e * (m * 0.5) + Vector2(-e.y, e.x) * deep
				if not Geometry2D.is_point_in_polygon(p, ring):
					p = a + e * (m * 0.5) - Vector2(-e.y, e.x) * deep
				if tris.any(func(t): return Geometry2D.point_is_inside_triangle(p, t[0], t[1], t[2])):
					continue
				out.append([deep, p, "ceiling: gap of %.0f cm, storey %d" % [deep * 100.0, level]])
				return out
	return out


## What a player sees where the outside walls meet the ceiling, from inside, if it is not the inside of this house:
## lines of sight from 1.2 m off the wall and 1.6 m above the floor, up to 12 cm in from the wall.
static func _seams(r: Dictionary, ring: PackedVector2Array, plan: Dictionary, outside: ArrayMesh) -> Array:
	var look: Dictionary = plan.facade
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(1.0)
	var sides := []              # inside, outside: [triangles, their normals]
	for mesh: ArrayMesh in [r.mesh, outside]:
		var arr := mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var faces := PackedVector3Array()
		var norms := PackedVector3Array()
		for i in range(0, idx.size(), 3):
			var a := v[idx[i]]
			if mesh == r.mesh or box.has_point(Vector2(a.x, a.z)):
				faces.append_array([a, v[idx[i + 1]], v[idx[i + 2]]])
				norms.append(n[idx[i]])
		var tm := TriangleMesh.new()
		tm.create_from_faces(faces)
		sides.append([tm, norms])
	var out := []
	for level in int(r.floors):
		var floor_at := float(look.floor) + level * float(look.storey)
		var top := floor_at + float(look.storey) - (0.01 if level == int(r.floors) - 1 else InteriorBuilder.SLAB)
		for q in ring.size():
			var a := ring[q]
			var d := ring[(q + 1) % ring.size()] - a
			var e := d.normalized()
			var inward := Vector2(-e.y, e.x)
			if not Geometry2D.is_point_in_polygon(a + d * 0.5 + inward * 0.05, ring):
				inward = -inward
			for m in range(1, int(d.length() / 0.7)):
				var foot := a + e * (m * 0.7)
				var eye := Vector3(foot.x + inward.x * 1.2, floor_at + 1.6, foot.y + inward.y * 1.2)
				for aim: Vector2 in [Vector2(0.10, 0.0), Vector2(0.04, 0.0), Vector2(0.015, 0.0), Vector2(0.0, -0.015), Vector2(0.0, -0.05)]:
					var to := Vector3(foot.x + inward.x * aim.x, top + aim.y, foot.y + inward.y * aim.x)
					var way := (to - eye).normalized()
					var room := _first(sides[0], eye, way)
					var street := _first(sides[1], eye, way)
					if not room.is_empty() and (street.is_empty() or eye.distance_to(room.position) < eye.distance_to(street.position) + 0.002) \
							and eye.distance_to(room.position) < eye.distance_to(to) + 0.5:
						continue
					out.append([0.2, foot, "ceiling: seam at %s, storey %d of %d, storey height %.2f, sees %s" % [aim, level, look.floors, look.storey,
						"nothing" if street.is_empty() else "outside face, normal %s, %.3f above the ceiling, %.2f away" % [street.normal.snappedf(0.01), street.position.y - top, street.position.distance_to(to)]]])
					break
				if out.size() > 8:
					return out
	return out


## The first face turned towards the eye that a line of sight meets.
static func _first(side: Array, eye: Vector3, way: Vector3) -> Dictionary:
	var from := eye
	for turn in 20:
		var hit: Dictionary = side[0].intersect_segment(from, eye + way * 12.0)
		if hit.is_empty() or side[1][hit.face_index].dot(way) < 0.0:
			if not hit.is_empty():
				hit["normal"] = side[1][hit.face_index]
			return hit
		from = hit.position + way * 0.0005
	return {}


func _count_glass(t: Dictionary, tile: Dictionary) -> void:
	var sums := {}
	for bi in tile.doors.size():
		var plan: Dictionary = tile.doors[bi]
		if not plan.has("facade"):
			continue
		var look: Dictionary = plan.facade
		for key: String in [look.kind, "all"]:
			if not sums.has(key):
				sums[key] = [0, 0, 0.0, 0.0]
			sums[key][0] += 1
		for w: Dictionary in look.walls:
			var windows := 0
			var glass := 0.0
			for level in range(int(w.from), int(look.floors)):
				var style: int = w.g if level == 0 else w.u
				if Facade.is_glass(style):
					var size := Facade.window_size(style, w.bw, look.storey)
					windows += int(w.n)
					glass += int(w.n) * size.x * (size.z - size.y)
			for key: String in [look.kind, "all"]:
				sums[key][1] += windows
				sums[key][2] += glass
				sums[key][3] += float(w.seg) * float(look.floors) * float(look.storey)
	for key: String in sums:
		var s: Array = sums[key]
		print("AUTOTEST glass: %-12s %4d buildings, %6d windows (%.1f each), %.0f m2 of glass, %.0f %% of the walls" % [key, s[0], s[1], float(s[1]) / s[0], s[2], 100.0 * s[2] / maxf(s[3], 1.0)])


func _tallest(t: Dictionary, tile: Dictionary, count: int, skip: int) -> void:
	var list := []
	for bi in tile.doors.size():
		if tile.doors[bi].has("facade"):
			list.append([int(tile.doors[bi].facade.floors), bi])
	list.sort_custom(func(a, b): return a[0] > b[0])
	for e: Array in list.slice(skip, skip + count):
		var plan: Dictionary = tile.doors[e[1]]
		var t0 := Time.get_ticks_msec()
		var r := InteriorBuilder.build(t.vec.buildings[e[1]], t, plan)
		if r.is_empty():
			print("TALL building %d: %d floors, no inside" % [e[1], e[0]])
			continue
		var ms := Time.get_ticks_msec() - t0
		var ring := InteriorBuilder._ring(t.vec.buildings[e[1]])
		print("AUTOTEST tall: building %d (%s, %s, %.0f m2): %d of %d floors, %d ms, %d triangles, %d for collision, %d rooms to furnish, ladder %s" % [e[1], plan.kind, plan.get("name", ""),
			absf(InteriorBuilder._signed_area(ring)), r.floors, e[0], ms, r.mesh.surface_get_array_index_len(0) / 3,
			r.shape.get_faces().size() / 3 if r.shape != null else 0, r.homes.size(), r.get("ladder", {}).get("z", "-") if r.get("ladder", {}) is Dictionary else "-"])


func _walk_ways(t: Dictionary, tile: Dictionary) -> void:
	var good := 0
	var all := 0
	for bi in tile.doors.size():
		var plan: Dictionary = tile.doors[bi]
		if not plan.has("links") or plan.has("hosp"):
			continue
		var r := InteriorBuilder.build(t.vec.buildings[bi], t, plan)
		all += 1
		var why := "no inside" if r.is_empty() else _walk(r, plan)
		if why == "":
			good += 1
		else:
			print("WAYS building %d (%s): %s" % [bi, plan.kind, why])
	print("AUTOTEST ways: %d of %d pieces ok" % [good, all])
	var faces: PackedVector3Array = tile.building_shape.get_faces() if tile.get("building_shape") != null else PackedVector3Array()
	for bi in t.vec.buildings.size():
		var b: Dictionary = t.vec.buildings[bi]
		if not b.has("sky"):
			continue
		# Skywalks: how much room there is under them, and does anything of a building stand there?
		var ring := InteriorBuilder._ring(b)
		var mid := Vector2.ZERO
		for p in ring:
			mid += p / ring.size()
		var ground := MapTileBuilder.height_at(t, mid.x, mid.y)
		var under := 0
		for q in range(0, faces.size(), 3):
			var f := faces.slice(q, q + 3)
			var c := (f[0] + f[1] + f[2]) / 3.0
			if c.y < float(b.b) - 0.05 and Geometry2D.is_point_in_polygon(mid + (Vector2(c.x, c.z) - mid) * 1.05, ring):
				under += 1
		print("AUTOTEST ways: skywalk %d is %.1f m over the ground, %d faces under it" % [bi, float(b.b) - ground, under])


## Walks over the ground floor in steps of a quarter meter, through all openings and to the stairs. "" if it gets everywhere.
func _walk(r: Dictionary, plan: Dictionary) -> String:
	const STEP := 0.25
	var y := float(plan.floor) + 1.0
	var walls := {}
	var faces: PackedVector3Array = r.shape.get_faces()
	for q in range(0, faces.size(), 3):
		var cut := []
		for n in 3:
			var a := faces[q + n]
			var b := faces[q + (n + 1) % 3]
			if (a.y > y) != (b.y > y):
				var p := a.lerp(b, (y - a.y) / (b.y - a.y))
				cut.append(Vector2(p.x, p.z))
		if cut.size() == 2:
			for n in ceili((cut[0] as Vector2).distance_to(cut[1]) / STEP) + 1:
				var p: Vector2 = (cut[0] as Vector2).move_toward(cut[1], n * STEP)
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var c := Vector2i((p / STEP).floor()) + Vector2i(dx, dy)
						if not walls.has(c):
							walls[c] = []
						if walls[c].is_empty() or walls[c][-1] != cut:
							walls[c].append(cut)
	var links: Array = plan.links
	var from := Vector2i(((links[0].c + links[0].in * 0.5) / STEP).floor())
	var been := {from: true}
	var todo := [from]
	while not todo.is_empty() and been.size() < 200000:
		var c: Vector2i = todo.pop_back()
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * STEP
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if been.has(c + d) or not (plan.bb as Rect2).grow(0.5).has_point(p):
				continue
			var to := p + Vector2(d) * STEP
			if not walls.get(c, []).any(func(w): return Geometry2D.segment_intersects_segment(p, to, w[0], w[1]) != null):
				been[c + d] = true
				todo.append(c + d)
	for l: Dictionary in links:
		for x: float in [0.6, -0.4]:
			if not been.has(Vector2i(((l.c + l.in * x) / STEP).floor())):
				return "opening to %s is shut (%s)" % [l.to, "inside" if x > 0.0 else "in the wall"]
	if int(r.floors) > 1 and r.get("stair", {}).has("start") and not been.has(Vector2i((r.stair.start / STEP).floor())):
		return "no way to the stairs"
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if not been.has(Vector2i(((d.c + d.in * 0.6) / STEP).floor())):
			return "no way to a door outside"
	return "" if been.size() * STEP * STEP > 12.0 else "only %.0f m2" % (been.size() * STEP * STEP)


## Looks from outside at every place where a wall begins to be hidden by the neighbor, or ends there: whoever gets
## into a building's outline has to get through something drawn.
func _look_between(k: Vector2i, t: Dictionary, tile: Dictionary, most: int) -> void:
	tile["looks"] = range(tile.occ.buildings.size()).map(func(bi): return Facade.plan(tile.occ.buildings[bi], t, tile.doors[bi], bi, tile.occ))
	var occ: Dictionary = tile.occ
	var mesh: ArrayMesh = tile.buildings
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var faces := {}
	for q in range(0, idx.size(), 3):
		var a := v[idx[q]]
		var b := v[idx[q + 1]]
		var c := v[idx[q + 2]]
		var lo := a.min(b).min(c)
		var up := a.max(b).max(c)
		for x in range(floori(lo.x / 8.0), floori(up.x / 8.0) + 1):
			for y in range(floori(lo.z / 8.0), floori(up.z / 8.0) + 1):
				if not faces.has(Vector2i(x, y)):
					faces[Vector2i(x, y)] = []
				faces[Vector2i(x, y)].append(q)
	var places := 0
	var holes := 0
	var wide := 0.0
	var worst := []
	for bi in occ.buildings.size():
		if places >= most:
			break
		var ring: PackedVector2Array = occ.rings[bi]
		if ring.size() < 3 or tile.doors[bi].is_empty() and tile.looks[bi].is_empty():
			continue
		var turn := InteriorBuilder._signed_area(ring) > 0.0
		var floor0: float = tile.looks[bi].floor
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			var long := a.distance_to(b)
			var e := (b - a) / long
			var out := Vector2(e.y, -e.x) if turn else Vector2(-e.y, e.x)
			var n := ceili(long / 0.1)
			var was := false
			for m in n + 1:
				var is_hidden := m < n and InteriorBuilder.neighbour_top(occ, a + e * (m + 0.5) * long / n + out * 0.3, bi) > floor0 + 2.0
				if is_hidden == was:
					continue
				was = is_hidden
				var p := a + e * m * long / n
				places += 1
				var open := 0.0
				for high: float in [1.6, 4.6]:
					for side: float in [-1.0, 1.0]:
						var eye := p + out * 1.3 + e * side * 0.8
						if InteriorBuilder._inside_other(occ, eye, -1):
							eye = p - out * 1.3 + e * side * 1.3      # (the neighbor steps forward: from in front of that)
						if InteriorBuilder._inside_other(occ, eye, -1):
							continue
						var free := 0.0
						for x in range(-20, 21):
							free += 0.02 if _sees_in(occ, tile, faces, v, nrm, idx, eye, p + e * x * 0.02 + out * 0.02, floor0 + high) else 0.0
						open = maxf(open, free)
				if open > 0.03:
					holes += 1
					wide += open
					worst.append([open, bi, p])
	worst.sort_custom(func(x, y): return x[0] > y[0])
	for w: Array in worst.slice(0, 8):
		var ll: Vector2 = main._world_to_lonlat(Vector2(k.x * 1000.0 + w[2].x, (k.y + 1) * 1000.0 - w[2].y))
		print("GAPS %.2f m open at building %d, tile %s at %.6f,%.6f" % [w[0], w[1], k, ll.x, ll.y])
	print("GAPS tile %s: %d places where buildings touch, %d open, %.1f m in all" % [k, places, holes, wide])


func _sees_in(occ: Dictionary, tile: Dictionary, faces: Dictionary, v: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array,
		eye: Vector2, at: Vector2, z: float) -> bool:
	const FAR := 5.0
	var way := (at - eye).normalized()
	var end := eye + way * FAR
	var into := INF
	var cells := {}
	for m in 11:
		var p := eye + way * FAR * m / 10.0
		cells[Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))] = true
	var who := {}
	for c: Vector2i in cells:
		for bi: int in occ.cells.get(c, []):
			who[bi] = true
	for bi: int in who:
		var b: Dictionary = occ.buildings[bi]
		if tile.looks[bi].is_empty() or z > (float(b.e) if b.has("g") else float(b.t)) - 0.1 or z < float(b.b):
			continue
		var ring: PackedVector2Array = occ.rings[bi]
		for q in ring.size():
			var x: Variant = Geometry2D.segment_intersects_segment(eye, end, ring[q], ring[(q + 1) % ring.size()])
			if x != null and eye.distance_to(x) < into:
				into = eye.distance_to(x)
				for d: Dictionary in InteriorBuilder.all_doors(tile.doors[bi]):
					if (d.c as Vector2).distance_to(x) < InteriorBuilder.door_w(d) * 0.5 + 0.2:
						return false
	if into == INF:
		return false
	var from := Vector3(eye.x, z, eye.y)
	var to := from + Vector3(way.x, 0, way.y) * (into + 0.06)
	for c: Vector2i in cells:
		for q: int in faces.get(c, []):
			if nrm[idx[q]].dot(to - from) < 0.0 and Geometry3D.segment_intersects_triangle(from, to, v[idx[q]], v[idx[q + 1]], v[idx[q + 2]]) != null:
				return false
	return true


## Lines where two walls should meet, but don't: [[how wide, where, what], ...]
static func _cracks(mesh: ArrayMesh, ring: PackedVector2Array, plan: Dictionary, floors: int, _outside: ArrayMesh) -> Array:
	var out := []
	var storey: float = plan.facade.storey
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for level in mini(floors, 3):
		var z: float = float(plan.floor) + level * storey + 1.23
		var segs := []           # [from, to, normal]
		var cells := {}
		for q in range(0, idx.size(), 3):
			var n := nrm[idx[q]]
			if absf(n.y) > 0.1:
				continue
			var cut := []
			for m in 3:
				var a := v[idx[q + m]]
				var b := v[idx[q + (m + 1) % 3]]
				if (a.y > z) != (b.y > z):
					var p := a.lerp(b, (z - a.y) / (b.y - a.y))
					cut.append(Vector2(p.x, p.z))
			if cut.size() == 2 and (cut[0] as Vector2).distance_to(cut[1]) > 1e-4:
				var lo := (cut[0] as Vector2).min(cut[1]) - Vector2(0.1, 0.1)
				var up := (cut[0] as Vector2).max(cut[1]) + Vector2(0.1, 0.1)
				for x in range(floori(lo.x / 2.0), floori(up.x / 2.0) + 1):
					for y in range(floori(lo.y / 2.0), floori(up.y / 2.0) + 1):
						if not cells.has(Vector2i(x, y)):
							cells[Vector2i(x, y)] = []
						cells[Vector2i(x, y)].append(segs.size())
				segs.append([cut[0], cut[1], Vector2(n.x, n.z).normalized()])
		var told := {}
		for s: Array in segs:
			for m in 2:
				var p: Vector2 = s[m]
				var away: Vector2 = (p - (s[1 - m] as Vector2)).normalized()
				if told.has(Vector2i(p * 50.0)):
					continue
				# Slowly past the end of the wall, seen from three places in front of it.
				for turn: float in [0.0, -0.6, 0.6]:
					var eye: Vector2 = p + (s[2] as Vector2).rotated(turn) * 0.45
					if not Geometry2D.is_point_in_polygon(eye, ring) or _hit(segs, cells, eye, p - away * 0.004) < eye.distance_to(p - away * 0.004) - 0.003:
						continue
					var wide := 0.0
					var run := 0.0
					for x in 24:
						var at := p + away * (x + 0.5) * 0.0005
						var d := eye.distance_to(at)
						if _hit(segs, cells, eye, eye + (at - eye) * 6.0) > d + 0.04:
							run += 0.0005
						else:
							wide = maxf(wide, run)
							run = 0.0
					if wide > 0.0002:
						# (What stays open to the last step is a doorway or the free end of a wall.)
						told[Vector2i(p * 50.0)] = true
						if OS.has_environment("DBG") and out.size() < 12:
							print("DBG %s wide %.4f p %s away %s n %s eye %s; near: %s" % [turn, wide, p, away, s[2], eye, segs.filter(func(o): return p.distance_to(Geometry2D.get_closest_point_to_segment(p, o[0], o[1])) < 0.02)])
						out.append([wide, p, "%.1f mm open on floor %d" % [wide * 1000.0, level]])
						break
	return out


## How far one sees from a towards b before a wall that faces them.
static func _hit(segs: Array, cells: Dictionary, a: Vector2, b: Vector2) -> float:
	var found := INF
	var long := a.distance_to(b)
	var looked := {}
	var many := ceili(long * 6.0)
	for m in many + 1:
		var c := Vector2i((a.lerp(b, float(m) / many) / 2.0).floor())
		for q: int in cells.get(c, []):
			if looked.has(q):
				continue
			looked[q] = true
			var s: Array = segs[q]
			if (s[2] as Vector2).dot(b - a) < 0.0:
				# (Geometry2D.segment_intersects_segment() misses what goes through close to an end.)
				var d := b - a
				var e: Vector2 = (s[1] as Vector2) - (s[0] as Vector2)
				var to: Vector2 = (s[0] as Vector2) - a
				var under := d.cross(e)
				if absf(under) > 1e-9:
					var t := to.cross(e) / under
					var u := to.cross(d) / under
					var spare := 0.00012 / e.length()          # what the numbers of a mesh are good for
					if t >= 0.0 and t <= 1.0 and u >= -spare and u <= 1.0 + spare:
						found = minf(found, t * long)
	return found
