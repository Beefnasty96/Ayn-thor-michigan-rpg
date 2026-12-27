class_name DepthTest
extends Node
## Automated check of the depth of the water (LakeBeds).
##   godot --headless --fixed-fps 60 -- --depths=1 --at=LON,LAT [--around=2] [--deep=FEET]
## Looks at the tiles around a place: only ground under water may differ from the map pack. --deep is about how deep
## the deepest water there has to be. Then drops the player in there: they have to come up and stay up.

var _bad := 0


func run(main: Node3D, args: Dictionary) -> void:
	var player: Player = main.player
	var world: WorldStreamer = main.streamer
	var around := int(args.get("around", "2"))
	var c := world.tile_of(world.to_world(player.global_position))
	var most := 0.0
	var best := 0.0
	var where := Vector2.INF
	var changed := 0
	var dry := 0
	var shallow := 0
	var took := 0
	var tiles := 0
	for dj in range(-around, around + 1):
		for di in range(-around, around + 1):
			var k := c + Vector2i(di, dj)
			var t := WorldStreamer._source(world.catalog, k)
			if t.is_empty():
				continue
			tiles += 1
			var old := t
			if not t.get("open_water", false):
				var raw := world.catalog.read_tile(k)
				var t0 := Time.get_ticks_usec()
				old = MapTileBuilder.decode_tile(raw, k.x, k.y)
				var t1 := Time.get_ticks_usec()
				MapTileBuilder.decode_tile(raw, k.x, k.y, true)
				took += Time.get_ticks_usec() - t1 - (t1 - t0)
			var ride := RideSurface.build(t, {})
			for row in int(t.n) + 1:
				for col in int(t.n) + 1:
					var p: int = row * (int(t.n) + 1) + col
					var moved: bool = absf(t.h[p] - old.h[p]) > 0.001
					if not moved and not t.get("open_water", false):
						continue
					var at := Vector2(col, row) * float(t.s)
					var w := RideSurface.water_at(ride, clampf(at.x + 0.02, 0.01, 999.97), clampf(at.y + 0.03, 0.01, 999.96))      # (not on the seam of two triangles)
					changed += 1
					if w.is_empty() or old.h[p] >= w[0]:
						dry += 1
						if dry <= 5:
							print("  on land: tile %s row %d col %d, %.2f -> %.2f, water %s" % [k, row, col, old.h[p], t.h[p], w])
						continue
					var deep: float = w[0] - t.h[p]
					if deep < 0.25:
						shallow += 1
					most = maxf(most, deep)
					if deep > best and row % int(t.n) != 0 and col % int(t.n) != 0:      # (not on the edge of the tile)
						best = deep
						where = Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.y)
	print("AUTOTEST depths: %d tiles, %d posts with a surveyed depth, deepest %.1f m (%.0f ft), %.1f ms a tile" % [
		tiles, changed, most, most / 0.3048, took / 1000.0 / maxi(tiles, 1)])
	_check("found some", changed > 0)
	_check("only under water", dry == 0, "%d on land" % dry)
	_check("water stays water", shallow == 0, "%d too shallow" % shallow)
	if args.has("deep"):
		var want := float(args.deep) * 0.3048
		_check("as deep as it really is", absf(most - want) < maxf(want * 0.12, 1.0), "%.1f m, should be %.1f m" % [most, want])
	if where != Vector2.INF and best > 2.0:
		player.set_flying(false)
		player.velocity = Vector3.ZERO
		player.global_position = world.to_scene(where, 400.0)
		var until := Time.get_ticks_msec() + 90000
		while Time.get_ticks_msec() < until:    # until the tile there is loaded
			player.velocity = Vector3.ZERO
			player.global_position.y = 400.0
			await get_tree().physics_frame
			if world.has_surface(where):
				break
		var w := world.water_at(where)
		_check("the tile is there", not w.is_empty())
		if not w.is_empty():
			player.global_position = world.to_scene(where, w[0] - minf(best * 0.8, 6.0))
			await get_tree().create_timer(8.0, true, true).timeout
			var level: float = world.water_at(world.to_world(player.global_position))[0]
			var under := level - player.global_position.y
			_check("floats", under > 0.9 and under < 1.6, "feet %.2f m under water, bed %.1f m down" % [under, level - world.height_at(world.to_world(player.global_position))])
	print("AUTOTEST depths: %s" % ("OK" if _bad == 0 else "%d FAILED" % _bad))
	get_tree().quit(1 if _bad > 0 else 0)


func _check(what: String, good: bool, more := "") -> void:
	print("AUTOTEST depths %s: %s %s" % [what, "ok" if good else "FAILED", more])
	if not good:
		_bad += 1
