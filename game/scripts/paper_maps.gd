class_name PaperMaps
extends RefCounted
## Folded maps of Michigan to find, open and write on (MapReader): the whole state, its regions, metro Detroit, one of campgrounds and
## lighthouses. tools/paper_maps.py draws them, data/maps.json says what each is and where in the world its corner lies.
## An item says which one it is with "map", and has what somebody wrote on it in "marks":
##   [kind of pen, number of the color, PackedVector2Array]          a line, in pixels of the map
##   [kind of pen, number of the color, Vector2, "x"]                one of STAMPS
##   [kind of pen, number of the color, Vector2, "=" + words]        something written

const DIR := "res://data/maps/"
const REGIONS := ["west_up", "east_up", "northwest", "northeast", "west", "thumb", "southwest", "southeast", "detroit"]
## What one can write with: how wide (pixels of the map), how dense, and its colors with their names.
const INKS := {
	"pen": {"n": "pen", "wide": 4.0, "alpha": 0.95, "colors": [[Color(0.10, 0.16, 0.56), "Blue"], [Color(0.07, 0.07, 0.09), "Black"], [Color(0.76, 0.08, 0.10), "Red"]]},
	"pencil": {"n": "pencil", "wide": 4.0, "alpha": 0.72, "colors": [[Color(0.24, 0.24, 0.27), "Gray"]]},
	"crayon": {"n": "crayon", "wide": 15.0, "alpha": 0.86, "colors": [[Color(0.86, 0.16, 0.14), "Red"], [Color(0.94, 0.50, 0.12), "Orange"], [Color(0.96, 0.80, 0.14), "Yellow"], [Color(0.22, 0.62, 0.28), "Green"],
		[Color(0.14, 0.38, 0.80), "Blue"], [Color(0.50, 0.24, 0.66), "Purple"], [Color(0.48, 0.28, 0.14), "Brown"], [Color(0.10, 0.10, 0.11), "Black"]]},
	"marker": {"n": "marker", "wide": 11.0, "alpha": 0.90, "colors": [[Color(0.05, 0.05, 0.06), "Black"], [Color(0.84, 0.05, 0.10), "Red"], [Color(0.05, 0.25, 0.75), "Blue"], [Color(0.02, 0.52, 0.24), "Green"],
		[Color(0.90, 0.10, 0.56), "Pink"], [Color(0.96, 0.44, 0.04), "Orange"]]},
	"highlighter": {"n": "highlighter", "wide": 30.0, "alpha": 0.42, "colors": [[Color(1.0, 0.92, 0.05), "Yellow"], [Color(0.30, 1.0, 0.35), "Green"], [Color(1.0, 0.45, 0.75), "Pink"]]},
}
## A box or a cup of them has all colors.
const SETS := {"pen_cup": ["pen", "pencil"], "pencils": ["pencil"], "crayons": ["crayon"], "marker_set": ["marker"]}
## Small signs, as lines in a square from -1 to 1.
const STAMPS := {
	"x": [[Vector2(-0.8, -0.8), Vector2(0.8, 0.8)], [Vector2(0.75, -0.85), Vector2(-0.8, 0.8)]],
	"circle": [],
	"check": [[Vector2(-0.8, 0.0), Vector2(-0.25, 0.7), Vector2(0.9, -0.85)]],
	"arrow": [[Vector2(0.0, 0.0), Vector2(0.5, -0.65), Vector2(1.5, -1.3)], [Vector2(0.05, -0.62), Vector2(0.0, 0.0), Vector2(0.62, -0.12)]],
	"house": [[Vector2(-0.65, 0.8), Vector2(-0.65, -0.1), Vector2(0.65, -0.1), Vector2(0.65, 0.8), Vector2(-0.65, 0.8)], [Vector2(-0.9, 0.0), Vector2(0.0, -0.95), Vector2(0.9, 0.0)], [Vector2(-0.12, 0.8), Vector2(-0.12, 0.3), Vector2(0.2, 0.3), Vector2(0.2, 0.8)]],
	"skull": [[Vector2(-0.4, 0.35), Vector2(-0.72, 0.1), Vector2(-0.75, -0.45), Vector2(-0.35, -0.9), Vector2(0.35, -0.9), Vector2(0.75, -0.45), Vector2(0.72, 0.1), Vector2(0.4, 0.35), Vector2(0.38, 0.85), Vector2(-0.38, 0.85), Vector2(-0.4, 0.35)],
		[Vector2(-0.42, -0.3), Vector2(-0.2, -0.05)], [Vector2(-0.2, -0.3), Vector2(-0.42, -0.05)], [Vector2(0.2, -0.3), Vector2(0.42, -0.05)], [Vector2(0.42, -0.3), Vector2(0.2, -0.05)], [Vector2(0.0, 0.45), Vector2(0.0, 0.8)]],
	"question": [[Vector2(-0.5, -0.5), Vector2(-0.3, -0.9), Vector2(0.25, -0.9), Vector2(0.5, -0.55), Vector2(0.35, -0.15), Vector2(0.0, 0.1), Vector2(0.0, 0.4)], [Vector2(0.0, 0.75), Vector2(0.03, 0.85)]],
	"star": [[Vector2(-0.6, 0.85), Vector2(0.0, -0.95), Vector2(0.6, 0.85), Vector2(-0.95, -0.25), Vector2(0.95, -0.25), Vector2(-0.6, 0.85)]],
}
const SAY := {"x": "Cross", "circle": "Circle", "check": "Check", "arrow": "Arrow", "house": "House", "skull": "Danger", "question": "Question mark", "star": "Star"}
const BIG := 36.0                    ## half the size of a sign, pixels of the map
const THIN := 8.0
const LETTERS := 46                  ## the size of what is written
const MOST := 2000                   ## marks on one map

static var _all := {}
static var _grain: Texture2D


static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))
	return _all


static func is_a(it: Dictionary) -> bool:
	return it.id in ["road_map", "trail_map"]


## Which map an item is. One from before there were several is always the same for its look.
static func key_of(it: Dictionary) -> String:
	if it.id == "trail_map":
		return "trails"
	if not all().has(it.get("map", "")):
		it["map"] = (["state"] + REGIONS)[posmod(int(it.get("v", 0)), REGIONS.size() + 1)]
	return it.map


static func info(it: Dictionary) -> Dictionary:
	return all()[key_of(it)]


static func title(it: Dictionary) -> String:
	return "Map of Michigan's trails" if it.id == "trail_map" else "Map: " + String(info(it).n)


static func note(it: Dictionary) -> String:
	var n: int = it.get("marks", []).size()
	return "" if n == 0 else "1 mark" if n == 1 else "%d marks" % n


static func about(it: Dictionary, have: Array) -> String:
	return "%s   %s" % [info(it).x, "You have something to write on it with." if not inks(have).is_empty() else "With a pen, a pencil, a crayon or a marker you could write on it."]


## One for sale or lost near a place (in kilometers, or INF): of the whole state, of the region it is in, or of somewhere else.
static func pick(rng: RandomNumberGenerator, at: Vector2) -> String:
	var x := rng.randf()
	if x < 0.42:
		return "state"
	var here := REGIONS.filter(func(k):
		var b: Array = all()[k].box
		return at != Vector2.INF and Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).has_point(at * 1000.0))
	if x < 0.86 and not here.is_empty():
		return here[rng.randi() % here.size()]
	return REGIONS[rng.randi() % REGIONS.size()]


static func image(key: String) -> ImageTexture:
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes(DIR + key + ".bin"))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## The world (meters) at a place on a map, and back.
static func to_world(key: String, p: Vector2) -> Vector2:
	var i: Dictionary = all()[key]
	return Vector2(float(i.at[0]) + p.x * float(i.m), float(i.at[1]) - p.y * float(i.m))


static func from_world(key: String, w: Vector2) -> Vector2:
	var i: Dictionary = all()[key]
	return Vector2(w.x - float(i.at[0]), float(i.at[1]) - w.y) / float(i.m)


# ------------------------------------------------------------------ pens

static func writes(id: String) -> bool:
	return INKS.has(id) or SETS.has(id)


## What color a pen in the hand has.
static func color_of(it: Dictionary) -> Color:
	var c: Array = INKS[it.id].colors
	return c[posmod(int(it.get("v", 0)), c.size())][0]


static func pen_title(it: Dictionary) -> String:
	var i: Dictionary = INKS[it.id]
	return "Pencil" if it.id == "pencil" else "%s %s" % [i.colors[posmod(int(it.get("v", 0)), i.colors.size())][1], i.n]


## Everything somebody can write with who has these things: [[kind, number of the color], ...], each once.
static func inks(have: Array) -> Array:
	var got := {}
	for it: Dictionary in have:
		if INKS.has(it.id):
			got[[it.id, posmod(int(it.get("v", 0)), INKS[it.id].colors.size())]] = true
		for kind: String in SETS.get(it.id, []):
			for k in INKS[kind].colors.size():
				got[[kind, k]] = true
	var out := []
	for kind: String in INKS:
		for k in INKS[kind].colors.size():
			if got.has([kind, k]):
				out.append([kind, k])
	return out


static func say_ink(ink: Array) -> String:
	return "Pencil" if ink[0] == "pencil" else "%s %s" % [INKS[ink[0]].colors[ink[1]][1], INKS[ink[0]].n]


# ------------------------------------------------------------------ marks

## The lines of a mark, in pixels of the map. A hand is never quite steady: the same sign looks a little different elsewhere.
static func strokes(mark: Array) -> Array:
	if mark[2] is PackedVector2Array:
		return [mark[2]]
	var at: Vector2 = mark[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at, mark[3]])
	var turn := rng.randf_range(-0.12, 0.12)
	var out := []
	var shape: Array = STAMPS.get(mark[3], [])
	if mark[3] == "circle":
		var ring := []
		var from := rng.randf() * TAU
		for k in 27:
			ring.append(Vector2.from_angle(from + k * TAU / 24.0) * Vector2(1.25, 1.05) * (1.0 + 0.05 * sin(k * 0.8) + (0.06 if k > 23 else 0.0)))
		shape = [ring]
	for line: Array in shape:
		var pts := PackedVector2Array()
		for p: Vector2 in line:
			pts.append(at + (p + Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06))).rotated(turn) * BIG)
		out.append(pts)
	return out


static func words(mark: Array) -> String:
	return String(mark[3]).substr(1) if mark.size() > 3 and String(mark[3]).begins_with("=") else ""


## A mark as something to see, in the coordinates of the map.
static func drawn(mark: Array) -> Node2D:
	var ink: Dictionary = INKS[mark[0]]
	var color := Color(ink.colors[posmod(int(mark[1]), ink.colors.size())][0], ink.alpha)
	var out := Node2D.new()
	var text := words(mark)
	if text != "":
		var l := Label.new()
		l.text = text
		l.add_theme_font_override("font", preload("res://fonts/PatrickHand-Regular.ttf"))
		l.add_theme_font_size_override("font_size", LETTERS)
		l.add_theme_color_override("font_color", color)
		if mark[0] in ["crayon", "marker"]:
			l.add_theme_constant_override("outline_size", 5)
			l.add_theme_color_override("font_outline_color", color)
		l.position = mark[2] + Vector2(0, -LETTERS * 0.75)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_child(l)
		return out
	for pts: PackedVector2Array in strokes(mark):
		var l := line(mark[0], color, pts)
		if mark[2] is Vector2:
			l.width = minf(l.width, THIN)    # (small signs with the edge of a marker, or nothing could be made out)
		out.add_child(l)
	return out


static func line(kind: String, color: Color, pts: PackedVector2Array) -> Line2D:
	var l := Line2D.new()
	l.points = pts if pts.size() != 1 else PackedVector2Array([pts[0], pts[0] + Vector2(0.5, 0.5)])
	l.width = INKS[kind].wide
	l.default_color = color
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	var round_ := Line2D.LINE_CAP_NONE if kind == "highlighter" else Line2D.LINE_CAP_ROUND
	l.begin_cap_mode = round_
	l.end_cap_mode = round_
	if kind in ["crayon", "pencil"]:
		l.texture = grain()
		l.texture_mode = Line2D.LINE_TEXTURE_TILE
		l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return l


## Wax and lead only stick to the high spots of paper.
static func grain() -> Texture2D:
	if _grain == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var im := Image.create(96, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			var edge := clampf(minf(y, 15 - y) / 3.0, 0.0, 1.0)
			for x in 96:
				im.set_pixel(x, y, Color(1, 1, 1, clampf(rng.randf_range(0.35, 1.45), 0.0, 1.0) * lerpf(rng.randf_range(0.0, 0.9), 1.0, edge)))
		im.generate_mipmaps()
		_grain = ImageTexture.create_from_image(im)
	return _grain


## How near a point is to a mark, in pixels of the map.
static func away(mark: Array, p: Vector2) -> float:
	var text := words(mark)
	if text != "":
		var r := Rect2(mark[2] + Vector2(0, -LETTERS * 0.5), Vector2(text.length() * LETTERS * 0.42, LETTERS * 0.8))
		return p.distance_to(p.clamp(r.position, r.end))
	var best := INF
	for pts: PackedVector2Array in strokes(mark):
		for k in pts.size():
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[maxi(k - 1, 0)], pts[k])))
	return best
