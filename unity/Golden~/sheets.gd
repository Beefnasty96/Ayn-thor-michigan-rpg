extends SceneTree
## Unity cannot read WebP: takes the pictures that have gaps apart into their colours (JPEG) and what is there of them (PNG), as
## Editor/PictureSheet.cs puts them together again. Only needed again when one of them has changed:
##   godot --headless --path game --script unity/Golden~/sheets.gd -- unity/Assets/Michigan/Textures/Sheets [name ...]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var to: String = args[0]
	if to.ends_with("Golden"):
		to = to.path_join("../../Michigan/Textures/Sheets").simplify_path()
	DirAccess.make_dir_recursive_absolute(to)
	for name: String in Array(args).slice(1) if args.size() > 1 else ["tree_far", "tree_leaves"]:
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://textures/%s.webp" % name))
		var gaps := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_L8)
		image.convert(Image.FORMAT_RGBA8)
		var raw := image.get_data()
		var alpha := PackedByteArray()
		alpha.resize(raw.size() / 4)
		for q in alpha.size():
			alpha[q] = raw[q * 4 + 3]
		gaps.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_L8, alpha)
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg(to.path_join(name + "_color.bytes.jpg"), 0.93)
		gaps.save_png(to.path_join(name + "_gaps.bytes.png"))
		for part: String in ["_color.bytes.jpg", "_gaps.bytes.png"]:
			DirAccess.rename_absolute(to.path_join(name + part), to.path_join(name + part.get_basename()))
		print("%s: %d x %d" % [name, image.get_width(), image.get_height()])
	print("GOLDEN sheets ok")
	quit()
