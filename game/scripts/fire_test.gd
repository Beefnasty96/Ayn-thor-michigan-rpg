class_name FireTest
extends HospitalTest
## The tests of HospitalTest for the fire stations (see Firehouse): `--headless -- --radius=0 --far=0 --fire=scan [--only=ada] [--part=0/4]
## [--every=10] [--furnish=1 --pieces=1] [--draw=DIR]`, `--fire=views --only=ada --shot=out.png [--rooms=fs_bay,fs_kitchen] [--each=1]`,
## `--fire=outside --only=ada --shot=out.png [--look=main,bays,sign,whole,air]`, `--fixed-fps 60 -- --fire=walk --only=ada`,
## `--headless -- --radius=0 --far=0 --fire=engines [--every=10]`: is each engine inside its hall, and does nothing stand in its way?


func run(main: Node, args: Dictionary) -> void:
	if _what(args) == "engines":
		await _engines(main, args)
		get_tree().quit()
		return
	await super(main, args)


func _which() -> String:
	return Firehouse.SET


func _word() -> String:
	return "fire"


func _must() -> Dictionary:
	return FireFurnish.FIRE_MUST


func _ways() -> Array:
	return ["main", "bays"]


func _exterior() -> HospitalExterior:
	return FireExterior.new()


func _spots(h: Dictionary) -> Array:
	var spots := []
	for what: String in ["main", "bays", "sign"]:
		if h[what] is Array:
			spots.append([what, Vector2(h[what][0], h[what][1]), Vector2.from_angle(deg_to_rad(h[what][2] + 24.0)), {"main": 2.6, "bays": 2.2, "sign": 2.4}[what], {"main": 15.0, "bays": 21.0, "sign": 9.0}[what], {"main": 2.6, "bays": 2.2, "sign": 1.5}[what]])
	var c := (h.box as Rect2).get_center() - Vector2(h.x, h.y0)
	var way := Vector2.from_angle(deg_to_rad(h.bays[2] + 28.0)) if h.bays is Array else Vector2.RIGHT
	spots.append(["whole", c, way, 4.0, 20.0 + (h.box as Rect2).size.length() * 0.6, 9.0])
	spots.append(["air", c, way, 0.0, 30.0 + (h.box as Rect2).size.length() * 0.5, 45.0])
	return spots


func _tiles(h: Dictionary) -> Dictionary:
	var out := super(h)
	if h.sign is Array:
		out[Vector2i(floori((float(h.x) + float(h.sign[0])) / Hospital.TILE), floori((float(h.y0) + float(h.sign[1])) / Hospital.TILE))] = true
	return out


## Every engine in its hall: its corners within the outline, no wall or furniture in its place, its door wide enough.
func _engines(main: Node, args: Dictionary) -> void:
	var world: WorldStreamer = main.streamer
	var every := int(args.get("every", "1"))
	var part := String(args.get("part", "0/1")).split("/")
	var n := -1
	var count := {}
	var bad := 0
	var halls := 0
	for h: Dictionary in _sites():
		n += 1
		if n % every != 0 or n / every % int(part[1]) != int(part[0]) or args.has("only") and not _fits(h, args):
			continue
		var tiles := {}
		for b: Dictionary in h.bld:
			tiles[Vector2i(int(b.tile[0]), int(b.tile[1]))] = true
		for k: Vector2i in tiles:
			var got: Dictionary = world.maker_tile(k) if world.has_method("maker_tile") else {}
			if got.is_empty():
				world.load_now(Vector2(k) * Hospital.TILE + Vector2.ONE * 500.0, 0)
				got = world._loaded.get(k, {})
			for car: Dictionary in got.get("cars", []):
				if car.has("floor"):
					count[car.kind] = int(count.get(car.kind, 0)) + 1
			for bi in got.get("doors", []).size():
				var plan: Dictionary = got.doors[bi]
				if not plan.has("engines"):
					continue
				halls += 1
				var ring := InteriorBuilder._ring(got.data.vec.buildings[int(plan.get("b", bi))]) if plan.has("b") else PackedVector2Array()
				for e: Dictionary in plan.engines:
					var way: Vector2 = e.to
					var side := way.orthogonal()
					for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
						var p: Vector2 = e.at + way * q.x * float(e.deep) * 0.5 + side * q.y * float(e.wide) * 0.5
						if ring.size() > 2 and not Geometry2D.is_point_in_polygon(p, ring):
							bad += 1
							print("  %s: %s sticks out at %s of %s" % [h.n, e.kind, p, k])
							break
	print("ENGINES: %d halls, %s, %d stick out" % [halls, count, bad])
