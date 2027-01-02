extends SceneTree
## The letters of the names over shop doors as Godot draws them (Label3D in WorldStreamer._add_sign): a picture of them all, and
## where each is and how far apart they stand, for ShopNames.cs. Only needed again when the font or its size changes:
##   golden.ps1 letters

const SIZE := 40
const OUTLINE := 9
const GAP := 5                   ## pixels between two letters, for the smaller versions of the picture
const WIDE := 1024
const MORE := "–—‘’“”•…™"

var ts: TextServer
var rids: Array[RID]


func _shape(text: String) -> Array:
	var line := ts.create_shaped_text()
	ts.shaped_text_add_string(line, text, rids, SIZE, ThemeDB.fallback_font.get_opentype_features())
	ts.shaped_text_shape(line)
	var out := ts.shaped_text_get_glyphs(line)
	ts.free_rid(line)
	return out


## How far the next letter stands from this one, to a 64th of a pixel. Each letter of a line stands on a whole pixel, and what was
## rounded off is carried on to the next: many of them in a line give the real distance. (Dots between them, or an f would join the next.)
func _advance(text: String) -> float:
	if text == " ":                  # always 10 pixels, and what the letters before it left over is forgotten: 0.39 are carried on
		return 10.39
	var sum := 0.0
	for g: Dictionary in _shape((text + ".").repeat(64)):
		sum += g.advance
	for g: Dictionary in _shape(".".repeat(64)):
		sum -= g.advance
	return sum / 64.0


func _init() -> void:
	ts = TextServerManager.get_primary_interface()
	rids = ThemeDB.fallback_font.get_rids()
	var codes := PackedInt32Array()
	for c in range(32, 127):
		codes.append(c)
	for c in range(161, 384):
		codes.append(c)
	for q in MORE.length():
		codes.append(MORE.unicode_at(q))
	var letters := []                # [code, advance, glyph]
	for c in codes:
		var g := _shape(char(c))
		if g.size() == 1 and g[0].index != 0 and g[0].font_rid == rids[0]:
			letters.append([c, _advance(char(c)), g[0]])
	# Letters that are drawn as one: under the numbers Unicode has for them.
	for l: Array in [[0xFB00, "ff"], [0xFB01, "fi"], [0xFB02, "fl"], [0xFB03, "ffi"], [0xFB04, "ffl"]]:
		var g := _shape(l[1])
		if g.size() == 1:
			letters.append([l[0], _advance(l[1]), g[0]])
	# The picture: each letter plain, then with its outline.
	var high := 64
	var picture := Image.create_empty(WIDE, 2048, false, Image.FORMAT_L8)
	var x := GAP
	var y := GAP
	var row := 0
	var list := PackedFloat32Array()
	for l: Array in letters:
		list.append_array([l[0], l[1]])
		for outline: int in [0, OUTLINE]:
			var size := Vector2i(SIZE, outline)
			var rid: RID = l[2].font_rid
			ts.font_render_glyph(rid, size, l[2].index)
			var at := ts.font_get_glyph_offset(rid, size, l[2].index)
			var big := ts.font_get_glyph_size(rid, size, l[2].index)
			var page := ts.font_get_glyph_texture_idx(rid, size, l[2].index)
			if page < 0 or big.x < 1.0:
				list.append_array([0, 0, 0, 0, 0, 0])
				continue
			var from := ts.font_get_texture_image(rid, size, page)
			var uv := ts.font_get_glyph_uv_rect(rid, size, l[2].index)
			var w := int(uv.size.x)
			var h := int(uv.size.y)
			if x + w + GAP > WIDE:
				x = GAP
				y += row + GAP
				row = 0
			for v in h:
				for u in w:
					var a := from.get_pixel(int(uv.position.x) + u, int(uv.position.y) + v).a
					picture.set_pixel(x + u, y + v, Color(a, a, a))
			# Where it stands from the pen, its size (the same as in the picture), its place in the picture.
			list.append_array([at.x, at.y, big.x, big.y, x, y])
			assert(is_equal_approx(big.x, w) and is_equal_approx(big.y, h))
			x += w + GAP
			row = maxi(row, h)
	while high < y + row + GAP:
		high *= 2
	picture.crop(WIDE, high)
	var out := PackedByteArray()
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	tools.put(out, PackedFloat32Array([SIZE, WIDE, high, ts.font_get_ascent(rids[0], SIZE), ts.font_get_descent(rids[0], SIZE)]))
	tools.put(out, list)
	var to := OS.get_cmdline_user_args()[0].path_join("../../Michigan").simplify_path()
	var file := FileAccess.open(to.path_join("Models/letters.bytes"), FileAccess.WRITE)
	file.store_buffer(out.compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	picture.save_png(to.path_join("Textures/letters.png"))
	print("%d letters of %s, picture %d x %d" % [letters.size(), ThemeDB.fallback_font.get_font_name(), WIDE, high])
	print("GOLDEN letters ok")
	quit()
