extends SceneTree
## What there is to read, for Unity: Resources/covers/ID.bytes and maps/KEY.bytes (JPG, since Unity reads no WebP) and reading.json. And golden data:
## reading.bytes, lines of text: for each book what it is called, how long it takes and what it does, first, second and third time.
func _init() -> void:
	var to := String(OS.get_cmdline_user_args()[0])
	DirAccess.make_dir_recursive_absolute(to.path_join("covers"))
	DirAccess.make_dir_recursive_absolute(to.path_join("maps"))
	Books.load_all()
	var f := FileAccess.open("res://data/covers.bin", FileAccess.READ)
	var books := {}
	var lines := PackedStringArray()
	var size := 0
	for b: Dictionary in Books.all:
		f.seek(int(b.at[0]))
		var im := Image.new()
		im.load_webp_from_buffer(f.get_buffer(int(b.at[1])))
		im.convert(Image.FORMAT_RGB8)
		var d := im.save_jpg_to_buffer(0.82)
		size += d.size()
		FileAccess.open(to.path_join("covers/%s.bytes" % b.id), FileAccess.WRITE).store_buffer(d)
		var e := {"joy": b.joy, "fun": b.fun, "p": b.p, "x": b.x}
		if b.has("more"):
			e["more"] = b.more
			e["ad"] = b.ad
		books[b.id] = e
		var m := Mood.new()
		var what := [Books.full_title(b), Books.say_secs(Books.secs(b.id)), "%.6f" % Books.secs(b.id), Books.kind(b)]
		for k in 3:
			m.boredom = 50.0
			m.sadness = 50.0
			var n := 0
			while not m.reads(b.id, 0.13):
				n += 1
			what.append("%d %.6f %.6f" % [n, m.boredom, m.sadness])
		lines.append("|".join([b.id] + what))
	for key: String in PaperMaps.all():
		var im := Image.new()
		im.load_webp_from_buffer(FileAccess.get_file_as_bytes(PaperMaps.DIR + key + ".bin"))
		im.convert(Image.FORMAT_RGB8)
		var d := im.save_jpg_to_buffer(0.86)
		print(key, " ", im.get_size(), " ", d.size())
		FileAccess.open(to.path_join("maps/%s.bytes" % key), FileAccess.WRITE).store_buffer(d)
	FileAccess.open(to.path_join("reading.json"), FileAccess.WRITE).store_string(JSON.stringify({"books": books, "maps": PaperMaps.all(), "genres": Books.GENRES, "stamps": {}}))
	FileAccess.open(to.path_join("reading.bytes"), FileAccess.WRITE).store_string("\n".join(lines))
	print("GOLDEN reading ok ", books.size(), " covers, ", size, " bytes")
	quit()
