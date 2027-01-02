extends SceneTree
## Who was there before the player, and what they left on the shelves: ransack.bytes, a line for each case, read by LootTests.
## Run like the others here: --script .../ransack.gd -- <folder for the file>

func _init() -> void:
	var out := PackedStringArray()
	var kinds := []
	for k: String in Ransack.KINDS:
		kinds.append_array((Ransack.KINDS[k] as Array).slice(0, 3))
	kinds.append("something nobody knows")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for q in 4000:
		var id := rng.randi() - (1 << 31) if q % 3 == 0 else rng.randi()
		var use: String = ["", "gp_sales", "private", "su_unit", "am_floor", "wd_sales", "break"][q % 7]
		var e := {"seed": id, "home": id, "use": use}
		var r := Ransack.with(Ransack.fate_of(e))
		var piece := rng.randi()
		r.piece(piece)
		var what: String = kinds[q % kinds.size()]
		var row := [rng.randi_range(-3, 40), q % 2 == 0]
		var x0 := rng.randf_range(-2.0, 1.0)
		var x1 := x0 + rng.randf_range(0.1, 3.0)
		var spans := PackedStringArray()
		for s: Array in r.spans(what, row, x0, x1):
			spans.append("%.5f:%.5f" % [s[0], s[1]])
		var left := ""
		for n in 12:
			left += "1" if r.left(what, n) else "0"
		out.append("%d|%s|%d|%s|%d|%d|%s|%s|%d|%.9f|%s|%s|%d" % [id, use, piece, what, row[0], int(row[1]), var_to_str(x0), var_to_str(x1), r.fate, r.share(what), left, " ".join(spans), int(Ransack.locked_up(id))])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0] + "/ransack.bytes", FileAccess.WRITE)
	f.store_buffer("\n".join(out).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print(out.size(), " cases, ", out[1])
	quit()
