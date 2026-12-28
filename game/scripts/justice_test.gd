class_name JusticeTest
extends HospitalTest
## The same as HospitalTest for police stations, jails and prisons (Justice): `--headless -- --radius=0 --far=0 --justice=scan
## [--only=ionia] [--kind=x] [--part=0/4] [--furnish=1 --pieces=1]`, `--justice=views --only=.. --shot=out.png [--rooms=pd_cells]`,
## `--justice=outside --only=.. --shot=out.png [--look=er,main,sign,whole,gate,tower,yard]`, `--fixed-fps 60 -- --justice=walk --only=..`.
## `--justice=blocks --only=.. --shot=out.png [--count=2] [--eye=x,y,z,x,y]` looks into whole blocks of cells: from the way in, from the highest gallery, into a cell.
## `--fixed-fps 60 -- --justice=cells --only=.. [--count=6]` walks into cells on every tier, by way of the stairs.

var _kind := ""


func run(main: Node, args: Dictionary) -> void:
	_kind = args.get("kind", "")
	if args.justice == "blocks":
		await _blocks(main, args)
		get_tree().quit()
		return
	if args.justice == "cells":
		await _cells(main, args)
		get_tree().quit()
		return
	await super(main, args)


func _word() -> String:
	return "justice"


func _sites() -> Array:
	var dir: String = Hospital.SETS[Justice.KIND].dir
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			Hospital._read(Justice.KIND, dir.path_join(f), "%s_%s" % [Justice.KIND, f.get_basename()])
	return Hospital.all(Justice.KIND).filter(func(h): return _kind == "" or String(h.k) in _kind)


func _must() -> Dictionary:
	return JusticeFurnish.HAS


func _exterior() -> HospitalExterior:
	return JusticeExterior.new()


## A prison's gates, gun towers and yards too.
func _spots(h: Dictionary) -> Array:
	var out := super(h)
	if not h.has("fence"):
		return out
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	for g: Array in h.gates:
		if float(g[3]) > 2.0:
			var n := Vector2.from_angle(deg_to_rad(float(g[2]) + 90.0))
			var p := Vector2(g[0], g[1])
			out.append(["gate", p, (n if n.dot(c - p) < 0.0 else -n).rotated(0.4), 2.4, 15.0, 1.7])
			break
	if not h.guns.is_empty():
		out.append(["tower", Vector2(h.guns[0][0], h.guns[0][1]), Vector2.from_angle(deg_to_rad(float(h.guns[0][2]) + 40.0)), 6.0, 22.0, 2.2])
	if not h.yards.is_empty():
		out.append(["yard", Vector2(h.yards[0][0], h.yards[0][1]), Vector2.from_angle(deg_to_rad(float(h.yards[0][2]) + 60.0)), 1.0, 26.0, 5.0])
	return out


func _blocks(main: Node, args: Dictionary) -> void:
	const UP := 900.0
	var assets := WorldAssets.new()
	(main.get_node("Sun") as Node3D).visible = false
	main.hud.visible = false
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 76
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var left := int(args.get("count", "2"))
	for h: Dictionary in _sites():
		if not String(h.n).to_lower().contains(String(args.only).to_lower()):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
			var out := MapTileBuilder.build(t, MapTileBuilder.LOD_FAR, assets.shared)
			for bi in t.vec.buildings.size():
				var b: Dictionary = t.vec.buildings[bi]
				if left <= 0 or not Justice.is_block(b) or b.hosp.h.key != h.key or (out.doors[bi] as Dictionary).is_empty() or args.has("wing") and not String(b.hosp.id).ends_with(args.wing):
					continue
				left -= 1
				var r := InteriorBuilder.build(b, t, out.doors[bi])
				var ring := InteriorBuilder._ring(b)
				var fr := HospitalRooms.frame(ring, b)
				var c := Hospital._box(ring).get_center()
				var node := Node3D.new()
				node.position = Vector3(-c.x, UP, -c.y)
				add_child(node)
				var mi := MeshInstance3D.new()
				mi.mesh = r.mesh
				mi.material_override = assets.interior_material
				node.add_child(mi)
				node.add_child(FurnitureStreamer._node(HomeFurnish.build(r.homes)))
				var cells := []
				for e: Dictionary in r.homes:
					if e.use == "pd_cells":
						cells.append_array(e.cells.map(func(q): return [q, float(e.z)]))
				var eyes := []           # [name, from, height, to, height], in the frame
				var d: Dictionary = InteriorBuilder.all_doors(out.doors[bi])[0]
				var into := (d["in"] as Vector2)
				var z: float = d.floor
				eyes.append(["way", fr.to_f(d.c + into * 1.2), z + 1.7, fr.to_f(c), z + 1.6])
				cells.sort_custom(func(x, y): return x[1] > y[1])
				var top: Array = cells[0]
				eyes.append(["top", top[0].at + top[0].n * 0.75, top[1] + 1.7, fr.to_f(c), z + 2.0])
				for q: Array in cells:
					if q[0].open:
						eyes.append(["cell", q[0].at + q[0].n * 0.55, q[1] + 1.68, q[0].at - q[0].n * 1.6, q[1] + 0.8])
						break
				var low: Array = cells[-1]
				eyes.append(["hall", low[0].at + low[0].n * 1.8, low[1] + 1.7, low[0].at + low[0].n * 2.4 + (low[0].a as Vector2) * (12.0 if (fr.to_f(c) - low[0].at).dot(low[0].a) > 0.0 else -12.0), low[1] + 2.0])
				if args.has("eye"):       # x,y,z,x,y in the tile
					var x := String(args.eye).split_floats(",")
					eyes = [["eye", fr.to_f(Vector2(x[0], x[1])), x[2], fr.to_f(Vector2(x[3], x[4])), x[2] - 0.8]]
				for e: Array in eyes:
					var a: Vector2 = fr.to_uv(e[1])
					var o: Vector2 = fr.to_uv(e[3])
					cam.position = Vector3(a.x - c.x, UP + float(e[2]), a.y - c.y)
					cam.look_at(Vector3(o.x - c.x, UP + float(e[4]), o.y - c.y))
					RenderingServer.render_loop_enabled = true
					for _f in 3:
						await RenderingServer.frame_post_draw
					RenderingServer.render_loop_enabled = false
					var file := "%s_%s_%s.jpg" % [String(args.path).replace(".png", ""), b.hosp.id, e[0]]
					get_viewport().get_texture().get_image().save_jpg(file, 0.92)
					print("Saved %s, from %s at %.1f towards %s, %d thousand triangles, %d draw calls" % [file, a, e[2], o,
						RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
				node.queue_free()


## Up every flight of stairs, and through the doors of a few cells on every gallery: open ones let the player in, locked ones don't.
func _cells(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var player: Player = main.player
	for _f in 10:
		await get_tree().process_frame
	var left := int(args.get("count", "2"))
	for h: Dictionary in _sites():
		if not String(h.n).to_lower().contains(String(args.only).to_lower()):
			continue
		player.set_flying(true)
		player.global_position = world.to_scene(Vector2(h.x, h.y0), 400.0)
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
			var t: Dictionary = WorldStreamer._source(world.catalog, k)
			MapTileBuilder.build(t, MapTileBuilder.LOD_FAR, WorldAssets.new().shared)
			for bi in t.vec.buildings.size():
				var b: Dictionary = t.vec.buildings[bi]
				if left <= 0 or not Justice.is_block(b) or b.hosp.h.key != h.key or (world.door_of(k, bi) as Dictionary).is_empty():
					continue
				left -= 1
				var r := InteriorBuilder.build(b, t, world.door_of(k, bi))
				var fr := HospitalRooms.frame(InteriorBuilder._ring(b), b)
				var mine := "%d_%d_%d" % [k.x, k.y, bi]
				var up := [0, 0]
				var open := [0, 0]
				var shut := [0, 0]
				for f: Array in r.flights:
					var got: Vector3 = await _go(world, player, mine, k, f[0], f[1], f[2])
					up[1] += 1
					if absf(got.z - float(f[3])) < 0.25 and got.x > -0.5:
						up[0] += 1
					else:
						print("  stairs: %s at %s: %.2f m from the head, %.2f of %.2f up" % [mine, f[0], got.x, got.z, f[3]])
				for e: Dictionary in r.homes:
					if e.use != "pd_cells":
						continue
					for q: Dictionary in e.cells.slice(0, 3):
						var a: Vector2 = fr.to_uv(q.at + q.n * 0.6)
						var o: Vector2 = fr.to_uv(q.at - q.n * 0.75)
						var got: Vector3 = await _go(world, player, mine, k, a, o, e.z)
						var list := open if q.open else shut
						list[1] += 1
						if q.open == (got.x > -0.4) and absf(got.z) < 0.2:
							list[0] += 1
						else:
							print("  cell: %s at %s to %s, floor %.1f, open %s: %.2f m from inside, %.2f up" % [mine, a, o, e.z, q.open, got.x, got.z])
				print("CELLS %s %s: stairs %d of %d, open cells entered %d of %d, locked cells kept shut %d of %d" % [h.n, b.hosp.id, up[0], up[1], open[0], open[1], shut[0], shut[1]])


## Walks from a to o (in the tile, on a floor at z): [how far past o, aside, how much higher].
func _go(world: WorldStreamer, player: Player, mine: String, k: Vector2i, a: Vector2, o: Vector2, z: float) -> Vector3:
	var at := func(p: Vector2) -> Vector2: return Vector2(k.x * Hospital.TILE + p.x, (k.y + 1) * Hospital.TILE - p.y)
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	player.global_position = world.to_scene(at.call(a), z + 0.12)
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 15000 and world._interiors.get(mine, {}).get("node") == null:
		await get_tree().process_frame
	await get_tree().process_frame
	player.global_position = world.to_scene(at.call(a), z + 0.12)
	var d := (o - a).normalized()
	player.set_look(atan2(-d.x, -d.y), 0.0)
	player.set_flying(false)
	player.velocity = Vector3.ZERO
	for _f in 12:
		await get_tree().physics_frame
	player.auto_move = Vector2(0, -1)
	var w := Vector2.ZERO
	for _f in 90 + int(a.distance_to(o) * 30.0):
		await get_tree().physics_frame
		w = world.to_world(player.global_position)
		if (w - at.call(o)).dot((at.call(o) - at.call(a)).normalized()) > 0.0:
			break
	player.auto_move = Vector2.ZERO
	for _f in 10:
		await get_tree().physics_frame
	w = world.to_world(player.global_position)
	var on: Vector2 = (at.call(o) - at.call(a)).normalized()
	return Vector3((w - at.call(o)).dot(on), absf((w - at.call(o)).dot(on.orthogonal())), player.global_position.y - world.to_scene(at.call(a), z).y)
