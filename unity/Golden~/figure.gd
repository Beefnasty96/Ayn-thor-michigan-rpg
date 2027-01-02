extends SceneTree
## The flat picture of the body (body_figure.gd) for Resources/figure.bytes, and the small pictures of hud_icons.gd in one row, icons.png.
## figure.bytes, floats: for man and woman how many corners, the middles of the 17 parts (x, y), then for each corner x, y (down, meters), part, light.
func _init() -> void:
	var to := String(OS.get_cmdline_user_args()[0])
	var out := PackedFloat32Array()
	for kind: String in ["man", "woman"]:
		var f := BodyFigure.figure(kind)
		var a: Array = (f[0] as ArrayMesh).surface_get_arrays(0)
		var v: Variant = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		out.append(v.size())
		for id: String in BodyHealth.PARTS:
			out.append_array([f[1][id].x, f[1][id].y])
		for k in v.size():
			out.append_array([v[k].x, v[k].y, roundf(c[k].r * 255.0), c[k].g])
	FileAccess.open(to.path_join("figure.bytes"), FileAccess.WRITE).store_buffer(out.to_byte_array())
	var names := HudIcons.SHAPES.keys()
	var sheet := Image.create_empty(96 * (names.size() + 1), 96, false, Image.FORMAT_RGBA8)
	for k in names.size():
		var i := HudIcons.get_icon(names[k]).get_image()
		i.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(i, Rect2i(0, 0, 96, 96), Vector2i(96 * k, 0))
	# New: a glass of water, for thirst.
	var glass := Image.new()
	glass.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 48 48'><path d='M11 7 L15 41 H33 L37 7' fill='none' stroke='#f2efe6' stroke-width='3.6' stroke-linecap='round' stroke-linejoin='round'/><path d='M14.5 24 Q19 20 24 24 T33.5 24 L31.5 38 H16.5 Z' fill='#f2efe6'/></svg>", 2.0)
	glass.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(glass, Rect2i(0, 0, 96, 96), Vector2i(96 * names.size(), 0))
	sheet.save_png(to.path_join("icons.png"))
	print("GOLDEN figure ok ", out.size(), " ", names)
	quit()
