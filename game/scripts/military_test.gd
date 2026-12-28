class_name MilitaryTest
extends FireTest
## The tests of HospitalTest and FireTest for the military bases (see Military): `--headless -- --radius=0 --far=0 --base=scan [--only=custer]
## [--part=0/4] [--every=10] [--furnish=1 --pieces=1]`, `--base=overlaps`, `--base=names`, `--fixed-fps 60 -- --base=walk --only=NAME`, pictures
## `--base=views|outside|hall --only=NAME --shot=out.png [--rooms=mb_bunk] [--each=1]`,
## `--base=ground --at=LON,LAT`: how many vehicles, fences and gates the tiles of each base have,
## `--base=flight --only=BASE --shot=out.jpg --from=X,Y,HIGH --look=X,Y,HIGH`: a picture of a base with everything on its ground, in map meters.


## What pictures of drill halls look at (--heart=mb_cot), instead of the flags.
var _heart := ""


func run(main: Node, args: Dictionary) -> void:
	_heart = String(args.get("heart", ""))
	match _what(args):
		"ground": await _ground_of(main, args)
		"flight": await _flight(main, args)
		_:
			await super(main, args)
			return
	get_tree().quit()


func _which() -> String:
	return Military.SET


## (What is only ground has no rooms.)
func _sites() -> Array:
	return super().filter(func(h): return h.k != "g")


func _word() -> String:
	return "base"


func _must() -> Dictionary:
	return MilitaryFurnish.ARMY_MUST if _heart == "" else MilitaryFurnish.ARMY_MUST.merged({"mb_drill": _heart}, true)


func _exterior() -> HospitalExterior:
	return MilitaryExterior.new()


## Rows of vehicles, fences and gates: does what the data has come out in the tiles?
func _ground_of(main: Node, args: Dictionary) -> void:
	var shared: Dictionary = WorldAssets.new().shared
	var part := String(args.get("part", "0/1")).split("/")
	var n := -1
	var sum := {}
	for h: Dictionary in Hospital.all(Military.SET):
		if h.k != "g" or args.has("only") and not String(h.base).to_lower().contains(String(args.only).to_lower()):
			continue
		n += 1
		if n % int(part[1]) != int(part[0]):
			continue
		var k := Vector2i(floori(float(h.x) / Hospital.TILE), floori(float(h.y0) / Hospital.TILE))
		var t: Dictionary = WorldStreamer._source(main.streamer.catalog, k)
		if t.is_empty():
			print("GROUND no map of %s" % k)
			continue
		var got := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, shared)
		var army: int = got.get("cars", []).filter(func(c): return CarCatalog.ARMY.has(c.kind) and not c.has("floor")).size()
		var row := [h.get("cars", []).size(), army, h.get("fence", []).size(), h.get("gates", []).size(), h.get("things", []).size()]
		print("GROUND %s %s: %d vehicles planned, %d there, %d fences, %d gates, %d things" % ([h.base, k] + row))
		for q in 5:
			sum[q] = int(sum.get(q, 0)) + row[q]
	print("GROUND: %d tiles, %s" % [n + 1, sum])


func _flight(main: Node, args: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	main.hud.visible = false
	var world: WorldStreamer = main.streamer
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "60"))
	cam.near = 0.1
	cam.far = 6000.0
	add_child(cam)
	cam.current = true
	var shots := String(args.from).split(";")
	var looks := String(args.look).split(";")
	main.player.set_flying(true)
	for n in shots.size():
		var a := shots[n].split_floats(",")
		var b := looks[n].split_floats(",")
		var c := Vector2(b[0], b[1])
		main.player.global_position = world.to_scene(Vector2(a[0], a[1]), 340.0)
		var k0 := Vector2i(floori(c.x / Hospital.TILE), floori(c.y / Hospital.TILE))
		var ka := Vector2i(floori(a[0] / Hospital.TILE), floori(a[1] / Hospital.TILE))
		for k: Vector2i in {k0: true, ka: true}:
			world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
		for _f in 4:
			await get_tree().process_frame
		var g := world.height_at(c)
		main.player.global_position = world.to_scene(Vector2(a[0], a[1]), g + a[2] + 1.0)
		cam.global_position = world.to_scene(Vector2(a[0], a[1]), g + a[2])
		cam.look_at(world.to_scene(c, g + b[2]))
		for _f in 700:
			await get_tree().process_frame
			OS.delay_msec(4)
			if _f > 80 and world.interiors_pending() == 0 and main.cars._to_pose.size() < 3:
				break
		RenderingServer.render_loop_enabled = true
		for _f in 3:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var file := String(args.path).replace(".", "_%d." % n)
		get_viewport().get_texture().get_image().save_jpg(file, 0.92)
		print("Saved ", file)
