extends SceneTree
## What Godot's dice and noise give, for the tests of their C# versions. See golden.ps1.

func _init() -> void:
	var dice := []
	for s in [0, 1, 7, 12345, -1, -987654321, 1 << 40, 0x7fffffffffffffff]:
		var r := RandomNumberGenerator.new()
		r.seed = s
		# (Numbers of 64 bits as text: JSON would round them.)
		var o := {"seed": str(s), "state": str(r.state), "randi": [], "randf": [], "randf_range": [], "randi_range": [], "randfn": [], "weighted": []}
		for k in 20: o.randi.append(r.randi())
		for k in 40: o.randf.append(r.randf())
		for k in 20: o.randf_range.append(r.randf_range(-3.5, 100.25))
		for k in 20: o.randi_range.append(r.randi_range(-5, 12))
		for k in 5: o.randi_range.append(r.randi_range(9, 2))
		for k in 3: o.randi_range.append(r.randi_range(4, 4))
		for k in 20: o.randfn.append(r.randfn(1.0, 2.0))
		for k in 30: o.weighted.append(r.rand_weighted(PackedFloat32Array([1.0, 0.0, 2.5, 0.25, 4.0])))
		o["end"] = str(r.state)
		dice.append(o)
	# The three of ground_paint.gd.
	var noise := []
	for n: Array in [[0, 260.0, 3], [7, 34.0, 2], [23, 95.0, 2]]:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.seed = n[0]
		f.frequency = 1.0 / n[1]
		f.fractal_octaves = n[2]
		var r := RandomNumberGenerator.new()
		r.seed = 99
		var at := []
		for k in 300:
			var x := float(r.randi_range(200000, 900000)) + 0.5
			var y := float(r.randi_range(100000, 800000)) + 0.25
			at.append([x, y, f.get_noise_2d(x, y)])
		noise.append({"seed": n[0], "wave": n[1], "octaves": n[2], "at": at})
	var hashes := []
	for v in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-3, 77), Vector2i(2649, 2339)]:
		hashes.append([v.x, v.y, hash(v)])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("dice.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"dice": dice, "noise": noise, "hash": hashes}, "", false, true))
	file.close()
	print("GOLDEN dice ok")
	quit()
