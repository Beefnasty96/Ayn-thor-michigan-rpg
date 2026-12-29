class_name ItemMaker
extends StorageMaker
## Models of items that are not part of any furniture: what comes out of rows on shelves, food, tools, parts of cars. "look" in ItemKinds and
## Items says which shape and how big, "v" of the item which color. It knows all furniture, too, to make things once more (ItemLooks).

const COLORS := {
	"bright": [Color(0.78, 0.16, 0.12), Color(0.90, 0.62, 0.14), Color(0.16, 0.40, 0.68), Color(0.20, 0.52, 0.30), Color(0.90, 0.86, 0.76), Color(0.48, 0.24, 0.52), Color(0.92, 0.78, 0.22), Color(0.12, 0.52, 0.54)],
	"book": [Color(0.16, 0.24, 0.42), Color(0.46, 0.14, 0.13), Color(0.17, 0.32, 0.22), Color(0.34, 0.22, 0.15), Color(0.62, 0.55, 0.42), Color(0.12, 0.12, 0.14), Color(0.55, 0.32, 0.16), Color(0.30, 0.42, 0.46)],
	"cloth": [Color(0.46, 0.52, 0.60), Color(0.68, 0.45, 0.38), Color(0.82, 0.80, 0.76), Color(0.44, 0.52, 0.42), Color(0.30, 0.34, 0.46), Color(0.72, 0.66, 0.54), Color(0.52, 0.30, 0.34), Color(0.26, 0.27, 0.29)],
	"dark": [Color(0.10, 0.10, 0.11), Color(0.16, 0.17, 0.19), Color(0.22, 0.20, 0.18), Color(0.12, 0.14, 0.20)],
	"white": [Color(0.90, 0.90, 0.88), Color(0.86, 0.86, 0.84), Color(0.92, 0.90, 0.84)],
	"card": [Color(0.66, 0.51, 0.34), Color(0.62, 0.48, 0.32)],
	"steel": [Color(0.56, 0.57, 0.58), Color(0.48, 0.49, 0.51)],
	"red": [Color(0.72, 0.11, 0.08)], "yellow": [Color(0.92, 0.72, 0.10)], "green": [Color(0.16, 0.42, 0.24)], "blue": [Color(0.14, 0.30, 0.58)], "orange": [Color(0.88, 0.42, 0.10)],
	"denim": [Color(0.22, 0.30, 0.44), Color(0.16, 0.22, 0.34)], "leather": [Color(0.36, 0.22, 0.12), Color(0.24, 0.15, 0.10), Color(0.14, 0.12, 0.11)], "wool": [Color(0.50, 0.14, 0.12), Color(0.28, 0.32, 0.26), Color(0.42, 0.40, 0.38)],
	"brown": [Color(0.40, 0.26, 0.15), Color(0.34, 0.21, 0.12)], "gold": [Color(0.80, 0.62, 0.24)], "pink": [Color(0.86, 0.48, 0.58)], "rust": [Color(0.36, 0.20, 0.12)],
	"meat": [Color(0.62, 0.18, 0.15), Color(0.70, 0.28, 0.24), Color(0.80, 0.52, 0.44)], "veg": [Color(0.26, 0.46, 0.18), Color(0.80, 0.22, 0.12), Color(0.88, 0.52, 0.14), Color(0.84, 0.74, 0.24), Color(0.40, 0.56, 0.22)],
	"bread": [Color(0.72, 0.50, 0.26), Color(0.62, 0.40, 0.20), Color(0.80, 0.62, 0.36)], "wine": [Color(0.42, 0.08, 0.16), Color(0.34, 0.08, 0.18)], "glass": [Color(0.30, 0.42, 0.34), Color(0.42, 0.26, 0.12), Color(0.60, 0.66, 0.66)],
}


static func model(it: Dictionary) -> FurnitureKit.Buf:
	var m := ItemMaker.new()
	m.rng.seed = hash([it.id, it.get("v", 0)])
	if it.has("dish"):
		m._look_dish(it)
		m._b = m.main
		return m._joined()
	if Books.is_a(it):
		m._read(Books.id_of(it))
		m._b = m.main
		return m._joined()
	m._l = {"body": Color.WHITE, "front": Color.WHITE, "top": Color.WHITE, "metal": St.NICKEL, "cloth": Color.WHITE, "style": ""}
	var look: Array = Items.info(it.id).get("look", ["box", 0.20, 0.14, 0.14, "card"])
	m.call("_look_" + String(look[0]), look, it)
	m._b = m.main
	return m._joined()


func _joined() -> FurnitureKit.Buf:
	var first := main.v.size()
	main.v.append_array(fine.v)
	main.n.append_array(fine.n)
	main.c.append_array(fine.c)
	main.uv.append_array(fine.uv)
	for q in fine.idx:
		main.idx.append(q + first)
	return main


## One of the colors a look has, on a material.
func _item_hue(look: Array, n: int, skin := K.PAINT, other := "bright") -> Color:
	var all: Array = COLORS[look[n] if look.size() > n else other]
	return Color(all[rng.randi() % all.size()], skin / 255.0)


## A band round it with a pale spot for the name.
func _label(w: float, y0: float, y1: float, z: float, c: Color) -> void:
	front(-w * 0.40, w * 0.40, y0, y1, z + 0.0006, Color(c.lightened(0.75), c.a))
	front(-w * 0.26, w * 0.26, lerpf(y0, y1, 0.40), lerpf(y0, y1, 0.62), z + 0.0011, Color(c.darkened(0.35), c.a))


# look: [name, width, height, depth, colors]

func _look_box(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.CARDBOARD if l[4] == "card" else K.PAINT)
	box(-l[1] * 0.5, l[1] * 0.5, 0, l[2], -l[3] * 0.5, l[3] * 0.5, c)
	if l[4] == "card":
		flat(-l[1] * 0.5, l[1] * 0.5, -0.02, 0.02, l[2] + 0.0006, c.lightened(0.14))
	else:
		_label(l[1], l[2] * 0.42, l[2] * 0.84, l[3] * 0.5, c)
		front(-l[1] * 0.5, l[1] * 0.5, l[2] * 0.04, l[2] * 0.14, l[3] * 0.5 + 0.0006, c.darkened(0.3))


## Lying flat: covers, and the pages between them.
func _look_book(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.CLOTH, "book")
	var w: float = l[1] * 0.5
	var d: float = l[3] * 0.5
	var t := minf(0.003, l[2] * 0.2)
	box(-w, w, 0, t, -d, d, c)
	box(-w, w, l[2] - t, l[2], -d, d, c)
	box(-w, -w + 0.003, 0, l[2], -d, d, c)
	box(-w + 0.003, w - 0.004, t, l[2] - t, -d + 0.004, d - 0.004, Color(0.88, 0.85, 0.76, K.PAPER_EDGES / 255.0), SIDES)
	flat(-w * 0.5, w * 0.6, -d * 0.6, -d * 0.2, l[2] + 0.0006, Color(c.lightened(0.55), c.a))


## Something to read lies there with its cover up (the small covers on the sheet of WeedSkins).
func _read(id: String) -> void:
	var k: Array = Books.KINDS[Books.get_book(id).f]
	var w: float = k[2] * 0.5
	var d: float = k[3] * 0.5
	var h := Books.thick(id)
	var c := Color(Books.binding(id), K.PAINT / 255.0)
	var t := 0.003 if k[0] == "Hardcover" or k[0] == "Picture book" else 0.0008
	box(-w, w, 0, t, -d, d, c)
	box(-w, w, h - t, h, -d, d, c, SIDES)
	box(-w, -w + 0.003, t, h - t, -d, d, c, LEFT | FRONT)
	box(-w + 0.003, w - 0.003, t, h - t, -d + 0.003, d - 0.003, Color(0.88, 0.85, 0.76, K.PAPER_EDGES / 255.0), SIDES)
	var at := Books.small(id)
	var r: Rect2 = at[1]
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(-w, h, -d), Vector3(w, h, -d), Vector3(w, h, d), Vector3(-w, h, d), Vector3.UP, WeedSkins.of(at[0]),
		Vector2(r.position.x, 1.0 - r.position.y), Vector2(r.end.x, 1.0 - r.position.y), Vector2(r.end.x, 1.0 - r.end.y), Vector2(r.position.x, 1.0 - r.end.y))
	shift = s


func _look_can(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	var h: float = l[2]
	var c := _item_hue(l, 4, K.ENAMEL)
	var tin := Color(0.70, 0.71, 0.72, K.BRUSHED / 255.0)
	turned(0, 0, [Vector2(r * 0.97, 0), Vector2(r, h * 0.05)], 10, tin)
	turned(0, 0, [Vector2(r, h * 0.05), Vector2(r, h * 0.95)], 10, c)
	turned(0, 0, [Vector2(r, h * 0.95), Vector2(r * 0.97, h), Vector2(r * 0.92, h), Vector2(r * 0.90, h * 0.98), Vector2(0, h * 0.98)], 10, tin)
	turned(0, 0, [Vector2(r * 1.006, h * 0.32), Vector2(r * 1.006, h * 0.62)], 10, Color(c.lightened(0.7), c.a))


func _look_jar(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	var h: float = l[2]
	var c := _item_hue(l, 4, K.ENAMEL, "veg")
	turned(0, 0, [Vector2(r * 0.9, 0), Vector2(r, h * 0.06), Vector2(r, h * 0.72), Vector2(r * 0.78, h * 0.84)], 10, c)
	turned(0, 0, [Vector2(r * 0.84, h * 0.84), Vector2(r * 0.84, h), Vector2(0, h)], 10, _item_hue(["", 0, 0, 0, "steel"], 4, K.BRUSHED))
	turned(0, 0, [Vector2(r * 1.006, h * 0.20), Vector2(r * 1.006, h * 0.56)], 10, Color(0.90, 0.88, 0.80, K.PAINT / 255.0))


func _look_bottle(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	var h: float = l[2]
	var c := _item_hue(l, 4, K.ENAMEL, "glass")
	turned(0, 0, [Vector2(r * 0.94, 0), Vector2(r, h * 0.02), Vector2(r, h * 0.58), Vector2(r * 0.36, h * 0.78), Vector2(r * 0.34, h * 0.93)], 10, c)
	turned(0, 0, [Vector2(r * 0.40, h * 0.93), Vector2(r * 0.40, h), Vector2(0, h)], 8, _item_hue(["", 0, 0, 0, "bright"], 4))
	turned(0, 0, [Vector2(r * 1.006, h * 0.18), Vector2(r * 1.006, h * 0.46)], 10, _item_hue(["", 0, 0, 0, "bright"], 4))


## A jug with a handle: milk, detergent, motor oil.
func _look_jug(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	var h: float = l[2]
	var d: float = l[3] * 0.5
	var c := _item_hue(l, 4, K.PLASTIC)
	turned(0, 0, [Vector2(0.94, 0), Vector2(1, h * 0.03), Vector2(1, h * 0.64), Vector2(0.4, h * 0.88), Vector2(0.34, h * 0.93)], 12, c, w, d, 5.0)
	turned(0, 0, [Vector2(0.40, h * 0.92), Vector2(0.40, h), Vector2(0, h)], 8, _item_hue(["", 0, 0, 0, "bright"], 4), w, w)
	bar([Vector3(w * 0.3, h * 0.86, 0), Vector3(w * 0.95, h * 0.82, 0), Vector3(w * 0.95, h * 0.56, 0)], minf(w, d) * 0.18, c, 6)
	_label(w * 2.0, h * 0.16, h * 0.54, d, c)


## A bag that stands or lies: chips, flour, rice, pet food, soil.
func _look_bag(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	var h: float = l[2]
	var d: float = l[3] * 0.5
	var c := _item_hue(l, 4, K.PLASTIC)
	turned(0, 0, [Vector2(0.7, 0), Vector2(0.96, h * 0.12), Vector2(1, h * 0.5), Vector2(0.9, h * 0.84)], 12, c, w, d, 4.0)
	post(Vector3(0, h * 0.84, 0), Vector2(w * 0.9, d * 0.86), Vector3(0, h, 0), Vector2(w * 0.96, 0.004), c.darkened(0.08))
	_label(w * 1.7, h * 0.28, h * 0.70, d, c)


## Folded cloth.
func _look_folded(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, [K.CLOTH, K.KNIT, K.STRIPED, K.PLAID][rng.randi() % 4], "cloth")
	var n := 2 if l[2] < 0.05 else 3
	for q in n:
		soft(-l[1] * 0.5 + 0.002 * q, l[1] * 0.5 - 0.002 * q, l[2] * q / n, l[2] * (q + 1) / n, -l[3] * 0.5, l[3] * 0.5 - 0.003 * q, l[2] / n * 0.45, c if q % 2 == 0 else c.darkened(0.05))


## A ball, an apple, a melon.
func _look_ball(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	var c := _item_hue(l, 4, K.PLASTIC)
	turned(0, 0, [Vector2(0, 0), Vector2(r * 0.71, r * 0.29), Vector2(r, r), Vector2(r * 0.71, r * 1.71), Vector2(0, r * 2.0)], 12, c, 1.0, float(l[3]) if l[3] > 0.0 else 1.0)


## Flat in a tray under foil: meat, fish, cheese.
func _look_tray(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	var d: float = l[3] * 0.5
	soft(-w, w, 0, l[2] * 0.5, -d, d, 0.008, Color(0.90, 0.90, 0.88, K.PLASTIC / 255.0))
	soft(-w * 0.86, w * 0.86, l[2] * 0.4, l[2], -d * 0.84, d * 0.84, 0.012, _item_hue(l, 4, K.PLASTIC, "meat"))


## A rod with a handle at one end.
func _look_tool(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.PLASTIC)
	rod(Vector3(-l[1] * 0.5, l[3], 0), Vector3(-l[1] * 0.08, l[3], 0), l[3], c, 8)
	rod(Vector3(-l[1] * 0.08, l[3], 0), Vector3(l[1] * 0.5, l[3], 0), l[3] * 0.42, St.NICKEL, 6)


## Two blades crossed, and two loops of colored plastic.
func _look_scissors(_l_: Array, _it: Dictionary) -> void:
	var c := _item_hue(["", 0, 0, 0, "bright"], 4, K.PLASTIC)
	for s: float in [-1.0, 1.0]:
		var y := 0.004 + 0.003 * (s + 1.0)
		inside(Transform3D(Basis(Vector3.UP, s * 0.13), Vector3(0, y, 0)), func():
			box(-0.03, 0.055, -0.0012, 0.0012, -0.008, 0.007, St.NICKEL)
			box(0.055, 0.095, -0.0012, 0.0012, -0.005, 0.004, St.NICKEL)
			var ring := []
			for q in 9:
				var a := TAU * q / 8.0
				ring.append(Vector3(-0.066 + cos(a) * 0.030, 0, s * 0.012 + sin(a) * 0.019))
			bar(ring, 0.0045, c, 5))
	turned(0, 0, [Vector2(0.0045, 0.0), Vector2(0.0045, 0.013), Vector2(0, 0.013)], 6, St.NICKEL)


## Stuck in a card, or nobody would find it again.
func _look_needle(_l_: Array, _it: Dictionary) -> void:
	box(-0.035, 0.035, 0, 0.0015, -0.022, 0.022, Color(0.88, 0.85, 0.76, K.PAINT / 255.0))
	flat(-0.035, 0.035, -0.022, -0.012, 0.0021, _item_hue(["", 0, 0, 0, "bright"], 4))
	rod(Vector3(-0.026, 0.0032, 0.004), Vector3(0.028, 0.0032, 0.004), 0.0012, St.NICKEL, 4)


func _look_spool(_l_: Array, _it: Dictionary) -> void:
	var wood := Color(0.70, 0.54, 0.34, K.PLASTIC / 255.0)
	turned(0, 0, [Vector2(0.017, 0), Vector2(0.017, 0.004), Vector2(0.012, 0.007)], 10, wood)
	turned(0, 0, [Vector2(0.0150, 0.007), Vector2(0.0158, 0.020), Vector2(0.0150, 0.033)], 10, _item_hue(["", 0, 0, 0, "bright"], 4, K.CLOTH))
	turned(0, 0, [Vector2(0.0150, 0.033), Vector2(0.017, 0.036), Vector2(0.017, 0.040), Vector2(0, 0.040)], 10, wood)


## A flat zipped case with a spool and a needle on its lid.
func _look_sewing_kit(_l_: Array, _it: Dictionary) -> void:
	var c := _item_hue(["", 0, 0, 0, "bright"], 4, K.CLOTH)
	soft(-0.10, 0.10, 0, 0.045, -0.07, 0.07, 0.012, c)
	var zip := Color(c.darkened(0.55), c.a)
	box(-0.087, 0.087, 0.020, 0.025, -0.0708, 0.0708, zip, FRONT | BACK)
	box(-0.1008, 0.1008, 0.020, 0.025, -0.057, 0.057, zip, LEFT | RIGHT)
	flat(-0.055, 0.055, -0.035, 0.035, 0.0458, Color(0.90, 0.87, 0.78, K.PAINT / 255.0))
	var ink := Color(c.darkened(0.3), K.PAINT / 255.0)
	flat(-0.042, -0.014, -0.020, 0.020, 0.0464, ink)
	flat(-0.046, -0.010, -0.026, -0.020, 0.0466, Color(0.52, 0.36, 0.20, K.PAINT / 255.0))
	flat(-0.046, -0.010, 0.020, 0.026, 0.0466, Color(0.52, 0.36, 0.20, K.PAINT / 255.0))
	flat(0.006, 0.044, -0.002, 0.001, 0.0466, Color(0.45, 0.46, 0.48, K.PAINT / 255.0))
	box(0.098, 0.104, 0.019, 0.026, 0.030, 0.045, St.NICKEL)


## Everybody's grandmother had one, and there were never cookies in it.
func _look_cookie_tin(_l_: Array, _it: Dictionary) -> void:
	var blue := Color(0.10, 0.20, 0.44, K.ENAMEL / 255.0)
	turned(0, 0, [Vector2(0.096, 0), Vector2(0.10, 0.004), Vector2(0.10, 0.052)], 16, blue)
	turned(0, 0, [Vector2(0.1025, 0.050), Vector2(0.1035, 0.068), Vector2(0.100, 0.072), Vector2(0.092, 0.072), Vector2(0.090, 0.070), Vector2(0, 0.070)], 16, blue)
	turned(0, 0, [Vector2(0.074, 0.0708), Vector2(0, 0.0709)], 16, Color(0.90, 0.86, 0.74, K.ENAMEL / 255.0))
	for q in 5:
		var a := TAU * q / 5.0
		turned(cos(a) * 0.044, sin(a) * 0.044, [Vector2(0.020, 0.0713), Vector2(0.009, 0.0716), Vector2(0.007, 0.0714), Vector2(0, 0.0714)], 9, Color(0.80, 0.60, 0.32, K.ENAMEL / 255.0))


## A flat foil pouch with a curved needle shown on it.
func _look_sutures(_l_: Array, _it: Dictionary) -> void:
	box(-0.055, 0.055, 0, 0.004, -0.038, 0.038, Color(0.80, 0.83, 0.86, K.PAINT / 255.0))
	flat(-0.055, 0.055, -0.038, -0.020, 0.0046, Color(0.14, 0.42, 0.46, K.PAINT / 255.0))
	for q in 6:
		var a := PI * (0.15 + 0.7 * q / 6.0)
		var b := PI * (0.15 + 0.7 * (q + 1) / 6.0)
		rod(Vector3(cos(a) * 0.024, 0.0046, 0.026 - sin(a) * 0.026), Vector3(cos(b) * 0.024, 0.0046, 0.026 - sin(b) * 0.026), 0.0011, Color(0.25, 0.27, 0.30, K.PAINT / 255.0), 4)


## A short wooden handle with an axe head, lying on its side.
## Something to write with, in its own color: a pen has a barrel and a cap, a pencil is yellow and has a point, a crayon has its paper on.
func _look_pen(l: Array, it: Dictionary) -> void:
	var c := Color(PaperMaps.color_of(it), K.PLASTIC / 255.0)
	var w: float = l[1] * 0.5
	var r: float = l[2]
	match String(it.id):
		"pencil":
			rod(Vector3(-w, r, 0), Vector3(-w * 0.86, r, 0), r, Color(0.88, 0.48, 0.50, K.PLASTIC / 255.0), 6)
			rod(Vector3(-w * 0.86, r, 0), Vector3(w * 0.84, r, 0), r, Color(0.94, 0.72, 0.14, K.PAINT / 255.0), 6)
			rod(Vector3(w * 0.84, r, 0), Vector3(w, r, 0), r * 0.45, c, 6)
		"crayon":
			rod(Vector3(-w, r, 0), Vector3(w * 0.80, r, 0), r, Color(PaperMaps.color_of(it).lightened(0.12), K.PAINT / 255.0), 8)
			rod(Vector3(w * 0.80, r, 0), Vector3(w, r, 0), r * 0.55, c, 8)
		"pen":
			rod(Vector3(-w, r, 0), Vector3(w * 0.25, r, 0), r * 0.9, Color(0.90, 0.90, 0.88, K.PLASTIC / 255.0), 8)
			rod(Vector3(w * 0.25, r, 0), Vector3(w, r, 0), r * 1.1, c, 8)
		_:
			rod(Vector3(-w, r, 0), Vector3(w * 0.35, r, 0), r, c if it.id == "highlighter" else Color(0.90, 0.90, 0.88, K.PLASTIC / 255.0), 8)
			rod(Vector3(w * 0.35, r, 0), Vector3(w, r, 0), r * 1.12, Color(PaperMaps.color_of(it).darkened(0.12), K.PLASTIC / 255.0), 8)


func _look_hatchet(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	rod(Vector3(-w, 0.014, 0), Vector3(w, 0.014, 0), 0.013, Color(0.52, 0.36, 0.20, K.PLASTIC / 255.0), 6)
	box(w - 0.075, w - 0.02, 0.0, 0.028, -0.035, 0.020, St.NICKEL)
	box(w - 0.068, w - 0.027, 0.008, 0.020, 0.020, 0.095, St.NICKEL)


## Tools for cars.
func _look_car_tool(_l_: Array, it: Dictionary) -> void:
	ToolModels.draw(self, it.id, ToolModels.color(int(it.get("v", 0))))


## Fish and what catches them.
func _look_fish(_l_: Array, it: Dictionary) -> void:
	FishModel.draw(self, it.get("sp", "yellow_perch"), float(it.get("in", 9.0)))


func _look_fillet(_l_: Array, it: Dictionary) -> void:
	FishModel.fillet(self, it.get("sp", "yellow_perch"), float(it.get("lb", 0.5)))


func _look_tackle(_l_: Array, it: Dictionary) -> void:
	TackleModels.draw(self, it.id, int(it.get("v", 0)))


func _look_wrench(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	box(-w, w, 0, 0.007, -0.010, 0.010, St.NICKEL)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			box(minf(s * w, s * (w + 0.026)), maxf(s * w, s * (w + 0.026)), 0, 0.009, t * 0.014 - 0.008, t * 0.014 + 0.008, St.NICKEL)


## A cross with a socket at each end.
func _look_cross(l: Array, _it: Dictionary) -> void:
	for turn: float in [0.0, PI * 0.5]:
		var d := Vector3(cos(turn), 0, sin(turn)) * float(l[1]) * 0.5
		rod(Vector3.UP * 0.014 - d, Vector3.UP * 0.014 + d, 0.009, St.NICKEL, 6)
		for s: float in [-1.0, 1.0]:
			rod(Vector3.UP * 0.014 + d * s * 0.9, Vector3.UP * 0.014 + d * s, 0.014, St.NICKEL, 8)


func _look_jack(_l_: Array, _it: Dictionary) -> void:
	var c := Color(COLORS.red[0], K.PAINT / 255.0)
	soft(-0.13, 0.13, 0, 0.03, -0.05, 0.05, 0.006, c)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(-0.10 * s, 0.03, 0.02 * s), Vector3(0.10 * s, 0.13, 0.02 * s), 0.011, c, 6)
	rod(Vector3(-0.17, 0.08, 0), Vector3(0.17, 0.08, 0), 0.008, St.NICKEL, 6)
	soft(-0.045, 0.045, 0.13, 0.155, -0.04, 0.04, 0.005, c)


func _look_gascan(_l_: Array, _it: Dictionary) -> void:
	var c := Color(COLORS.red[0], K.PLASTIC / 255.0)
	soft(-0.17, 0.17, 0, 0.27, -0.10, 0.10, 0.03, c)
	bar([Vector3(-0.10, 0.27, 0), Vector3(-0.10, 0.33, 0), Vector3(0.05, 0.33, 0), Vector3(0.05, 0.27, 0)], 0.013, c, 6)
	bar([Vector3(0.12, 0.26, 0), Vector3(0.13, 0.32, 0), Vector3(0.22, 0.38, 0)], 0.014, Color(COLORS.yellow[0], K.PLASTIC / 255.0), 7)
	_label(0.28, 0.08, 0.20, 0.10, c)


## A ring lying flat: tape.
func _look_ring(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	turned(0, 0, [Vector2(r * 0.6, 0), Vector2(r, 0), Vector2(r, l[2]), Vector2(r * 0.6, l[2]), Vector2(r * 0.6, 0)], 14, _item_hue(l, 4, K.PLASTIC))


func _look_tire(_l_: Array, it: Dictionary) -> void:
	var r: float = [0.31, 0.38, 0.32][int(it.get("class", 0))]
	var w: float = [0.20, 0.26, 0.23][int(it.get("class", 0))]
	turned(0, 0, [Vector2(r * 0.62, 0.02), Vector2(r * 0.9, 0), Vector2(r, w * 0.2), Vector2(r, w * 0.8), Vector2(r * 0.9, w), Vector2(r * 0.62, w - 0.02), Vector2(r * 0.58, w * 0.5), Vector2(r * 0.62, 0.02)], 20, Color(0.09, 0.09, 0.09, K.PEBBLED / 255.0))


func _look_battery(_l_: Array, _it: Dictionary) -> void:
	var c := Color(0.09, 0.09, 0.10, K.PLASTIC / 255.0)
	soft(-0.12, 0.12, 0, 0.17, -0.085, 0.085, 0.006, c)
	soft(-0.122, 0.122, 0.17, 0.19, -0.087, 0.087, 0.004, _item_hue(["", 0, 0, 0, "bright"], 4, K.PLASTIC))
	for s: float in [-1.0, 1.0]:
		turned(0.085 * s, 0.045, [Vector2(0.011, 0.19), Vector2(0.009, 0.21), Vector2(0, 0.21)], 8, St.NICKEL)
	_label(0.2, 0.04, 0.13, 0.085, c)


## Two discs and a caliper.
func _look_brake(_l_: Array, _it: Dictionary) -> void:
	for q in 2:
		turned(0.02 * q, 0, [Vector2(0.14, 0.03 * q), Vector2(0.14, 0.03 * q + 0.02), Vector2(0.07, 0.03 * q + 0.02), Vector2(0.065, 0.03 * q + 0.03), Vector2(0, 0.03 * q + 0.03)], 18, St.NICKEL)
	soft(0.07, 0.17, 0.0, 0.09, -0.06, 0.06, 0.012, Color(0.40, 0.38, 0.36, K.STEEL / 255.0))


func _look_spring(_l_: Array, _it: Dictionary) -> void:
	var pts := []
	for q in 41:
		var a := TAU * q / 10.0
		pts.append(Vector3(q * 0.008 - 0.16, 0.06 + sin(a) * 0.055, cos(a) * 0.055))
	bar(pts, 0.007, Color(COLORS.blue[0], K.PAINT / 255.0), 5)
	rod(Vector3(-0.26, 0.06, 0), Vector3(0.24, 0.06, 0), 0.022, Color(0.12, 0.12, 0.13, K.PAINT / 255.0), 8)


func _look_muffler(_l_: Array, _it: Dictionary) -> void:
	inside(Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0, 0.08, 0)), func():
		turned(0, 0, [Vector2(0.0, -0.26), Vector2(0.10, -0.25), Vector2(0.115, -0.22), Vector2(0.115, 0.22), Vector2(0.10, 0.25), Vector2(0, 0.26)], 14, Color(0.46, 0.45, 0.44, K.GALVANIZED / 255.0), 1.0, 0.7))
	rod(Vector3(-0.52, 0.08, 0.02), Vector3(-0.25, 0.08, 0.02), 0.026, Color(0.42, 0.40, 0.38, K.STEEL / 255.0), 8)
	rod(Vector3(0.25, 0.08, -0.02), Vector3(0.48, 0.08, -0.02), 0.026, Color(0.42, 0.40, 0.38, K.STEEL / 255.0), 8)


## A panel of a car, lying down.
func _look_panel(l: Array, it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.PAINT)
	var pane := Color(0.40, 0.50, 0.54, K.ENAMEL / 255.0)
	if it.id in ["window", "windshield", "rear_window"]:
		soft(-l[1] * 0.5, l[1] * 0.5, 0, l[2], -l[3] * 0.5, l[3] * 0.5, 0.002, pane)
		return
	soft(-l[1] * 0.5, l[1] * 0.5, 0, l[2], -l[3] * 0.5, l[3] * 0.5, 0.02, c)
	if it.id == "door":
		soft(-l[1] * 0.42, l[1] * 0.42, l[2], l[2] + 0.003, -l[3] * 0.46, -l[3] * 0.08, 0.001, pane)
		soft(l[1] * 0.26, l[1] * 0.40, l[2], l[2] + 0.018, 0.0, 0.03, 0.006, St.CHROME)


func _look_flashlight(_l_: Array, _it: Dictionary) -> void:
	var c := Color(0.11, 0.11, 0.12, K.PLASTIC / 255.0)
	inside(Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0, 0.03, 0)), func():
		turned(0, 0, [Vector2(0, -0.11), Vector2(0.016, -0.11), Vector2(0.017, 0.04), Vector2(0.030, 0.07), Vector2(0.030, 0.10), Vector2(0.026, 0.10)], 12, c)
		turned(0, 0, [Vector2(0.027, 0.095), Vector2(0, 0.092)], 12, Color(0.94, 0.92, 0.80, K.ENAMEL / 255.0)))


func _look_key(_l_: Array, _it: Dictionary) -> void:
	turned(0, 0, [Vector2(0.006, 0), Vector2(0.014, 0), Vector2(0.014, 0.004), Vector2(0.006, 0.004)], 10, Color(0.10, 0.10, 0.10, K.PLASTIC / 255.0))
	box(0.012, 0.055, 0.001, 0.003, -0.004, 0.004, St.NICKEL)
	soft(-0.045, -0.012, 0, 0.005, -0.011, 0.011, 0.002, _item_hue(["", 0, 0, 0, "bright"], 4, K.PLASTIC))


## Two keys on a ring, without the plastic of a car key.
func _look_house_key(_l_: Array, it: Dictionary) -> void:
	turned(0, 0, [Vector2(0.011, 0), Vector2(0.014, 0), Vector2(0.014, 0.003), Vector2(0.011, 0.003)], 12, St.NICKEL)
	for q in 2:
		inside(Transform3D(Basis(Vector3.UP, 0.35 - 0.8 * q), Vector3(0, 0.002 * q, 0)), func():
			var c: Color = Color(0.76, 0.58, 0.24, K.BRUSHED / 255.0) if (q + int(it.get("v", 0))) % 2 == 0 else St.NICKEL
			turned(0.022, 0, [Vector2(0.004, 0), Vector2(0.011, 0), Vector2(0.011, 0.0025), Vector2(0.004, 0.0025)], 8, c)
			box(0.031, 0.058, 0.0, 0.0025, -0.004, 0.003, c)
			for k in 3:
				box(0.038 + k * 0.007, 0.041 + k * 0.007, 0.0, 0.0025, 0.003, 0.0055, c))


func _look_wallet(_l_: Array, it: Dictionary) -> void:
	var c: Color = [RAWHIDE, _look_as(Color(0.10, 0.09, 0.09), K.LEATHER), _look_as(Color(0.30, 0.16, 0.10), K.LEATHER), _look_as(Color(0.52, 0.14, 0.18), K.LEATHER)][int(it.get("v", 0)) % 4]
	soft(-0.055, 0.055, 0, 0.010, -0.044, 0.044, 0.004, c)
	soft(-0.055, 0.055, 0.0105, 0.020, -0.044, 0.044, 0.004, _dim(c, 0.85))
	box(-0.050, 0.050, 0.0085, 0.0125, -0.040, 0.0420, _look_as(Color(0.62, 0.70, 0.56), K.PAPER_EDGES))


## Lighters stand upright. A lit one has a flame on it.
func _look_lighter(_l_: Array, it: Dictionary) -> void:
	var c: Color = COLORS.bright[int(it.get("v", 0)) % COLORS.bright.size()]
	turned(0, 0, [Vector2(0.0115, 0), Vector2(0.0125, 0.002), Vector2(0.0125, 0.058), Vector2(0.0118, 0.060), Vector2(0, 0.060)], 10, _look_as(c, K.PLASTIC), 1.0, 0.52)
	turned(0, 0, [Vector2(0.0116, 0.060), Vector2(0.0116, 0.064), Vector2(0, 0.064)], 10, GUM, 1.0, 0.52)
	box(-0.0110, 0.0015, 0.064, 0.079, -0.0055, 0.0055, St.NICKEL, ALL & ~TOP)
	inside(Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0.0045, 0.072, 0)), func(): turned(0, 0, [Vector2(0, -0.0045), Vector2(0.0052, -0.0045), Vector2(0.0052, 0.0045), Vector2(0, 0.0045)], 9, DARK_BLADE))
	box(0.0035, 0.0125, 0.063, 0.068, -0.0045, 0.0045, _look_as(Color(0.75, 0.12, 0.10), K.PLASTIC))
	_flame(it, Vector3(-0.005, 0.076, 0), 0.030)


func _look_zappo(_l_: Array, it: Dictionary) -> void:
	var c: Color = [St.NICKEL, Color(0.76, 0.58, 0.24, K.BRUSHED / 255.0), _look_as(Color(0.09, 0.09, 0.10), K.ENAMEL), St.NICKEL][int(it.get("v", 0)) % 4]
	soft(-0.019, 0.019, 0, 0.036, -0.0065, 0.0065, 0.003, c)
	if Gear.light(it).is_empty():
		soft(-0.019, 0.019, 0.0366, 0.057, -0.0065, 0.0065, 0.003, c)
		box(0.0188, 0.0200, 0.030, 0.043, -0.003, 0.003, DARK_BLADE)
		return
	# The lid hangs open on its hinge.
	inside(Transform3D(Basis(Vector3(0, 0, 1), -2.0), Vector3(0.019, 0.0366, 0)), func(): soft(-0.038, 0.0, 0, 0.0205, -0.0065, 0.0065, 0.003, c))
	box(-0.012, 0.004, 0.036, 0.052, -0.0052, 0.0052, _dim(ALU, 0.8))
	inside(Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0.0085, 0.044, 0)), func(): turned(0, 0, [Vector2(0, -0.0035), Vector2(0.0045, -0.0035), Vector2(0.0045, 0.0035), Vector2(0, 0.0035)], 9, DARK_BLADE))
	_flame(it, Vector3(-0.004, 0.050, 0), 0.036)


func _look_torch(_l_: Array, it: Dictionary) -> void:
	var c := _look_as([Color(0.20, 0.21, 0.24), Color(0.12, 0.30, 0.50), Color(0.55, 0.12, 0.10), Color(0.62, 0.63, 0.65)][int(it.get("v", 0)) % 4], K.BRUSHED)
	soft(-0.015, 0.015, 0, 0.058, -0.010, 0.010, 0.004, c)
	soft(-0.013, 0.013, 0.058, 0.070, -0.009, 0.009, 0.003, GUM)
	rod(Vector3(-0.006, 0.068, 0), Vector3(-0.006, 0.080, 0), 0.0055, St.NICKEL, 8)
	box(0.002, 0.014, 0.070, 0.075, -0.006, 0.006, _dim(c, 0.8))
	box(-0.0155, -0.0148, 0.012, 0.045, -0.003, 0.003, _look_as(Color(0.55, 0.75, 0.85), K.ENAMEL))
	_flame(it, Vector3(-0.006, 0.080, 0), 0.034, Color(0.40, 0.62, 1.0), 0.0045)


## A flat yellow can with a red spout.
func _look_fluid(_l_: Array, _it: Dictionary) -> void:
	soft(-0.029, 0.029, 0, 0.118, -0.0115, 0.0115, 0.005, _look_as(Color(0.93, 0.76, 0.16), K.PAINT))
	front(-0.024, 0.024, 0.030, 0.092, 0.0121, _look_as(Color(0.12, 0.16, 0.42), K.PAINT))
	front(-0.019, 0.019, 0.055, 0.070, 0.0127, _look_as(Color(0.94, 0.92, 0.86), K.PAINT))
	turned(0, 0, [Vector2(0.009, 0.118), Vector2(0.009, 0.124), Vector2(0.004, 0.128), Vector2(0.003, 0.140), Vector2(0, 0.140)], 8, _look_as(Color(0.78, 0.14, 0.10), K.PLASTIC))


## The flame of something that burns: two cones, the inner one paler.
func _flame(it: Dictionary, foot: Vector3, high: float, c := Color(1.0, 0.56, 0.14), r := 0.006) -> void:
	if Gear.light(it).is_empty():
		return
	for q in 2:
		var w := r * (1.0 - 0.45 * q)
		var h := high * (1.0 - 0.40 * q)
		inside(Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.002, w * 0.4 * q)), func():
			turned(0, 0, [Vector2(w * 0.5, 0), Vector2(w, h * 0.25), Vector2(w * 0.7, h * 0.55), Vector2(0, h)], 7, Color(c.lightened(0.15 + 0.5 * q), K.AM_LAMP / 255.0)))


## A box of small parts.
func _look_parts(_l_: Array, _it: Dictionary) -> void:
	box(-0.11, 0.11, 0, 0.09, -0.08, 0.08, Color(COLORS.card[0], K.CARDBOARD / 255.0), ALL & ~TOP)
	for q in 5:
		var x := -0.075 + q * 0.037
		rod(Vector3(x, 0.08, -0.05), Vector3(x + 0.01, 0.09, 0.05), 0.016, St.NICKEL if q % 2 == 0 else Color(0.2, 0.2, 0.2, K.PLASTIC / 255.0), 6)


func _look_bulb(_l_: Array, _it: Dictionary) -> void:
	inside(Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0, 0.016, 0)), func():
		turned(0, 0, [Vector2(0, -0.03), Vector2(0.008, -0.03), Vector2(0.008, -0.005)], 8, St.NICKEL)
		turned(0, 0, [Vector2(0.008, -0.005), Vector2(0.016, 0.012), Vector2(0.012, 0.028), Vector2(0, 0.032)], 10, Color(0.92, 0.90, 0.78, K.ENAMEL / 255.0)))


func _look_candy(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.PLASTIC)
	soft(-l[1] * 0.4, l[1] * 0.4, 0, l[2], -l[3] * 0.5, l[3] * 0.5, 0.006, c)
	for s: float in [-1.0, 1.0]:
		post(Vector3(l[1] * 0.45 * s, l[2] * 0.35, 0), Vector2(l[1] * 0.06, l[3] * 0.5), Vector3(l[1] * 0.45 * s, l[2] * 0.6, 0), Vector2(l[1] * 0.06, l[3] * 0.5), c.lightened(0.2))


func _look_stick(l: Array, _it: Dictionary) -> void:
	rod(Vector3(-l[1] * 0.5, l[3], 0), Vector3(l[1] * 0.5, l[3], 0), l[3], _item_hue(l, 4, K.OAK, "brown"), 7)


## A pair of shoes.
func _look_shoes(l: Array, _it: Dictionary) -> void:
	var c := _item_hue(l, 4, K.LEATHER, "dark")
	for s: float in [-1.0, 1.0]:
		soft(s * 0.06 - 0.045, s * 0.06 + 0.045, 0.012, 0.06, -0.13, 0.13, 0.022, c)
		soft(s * 0.06 - 0.04, s * 0.06 + 0.04, 0.05, l[2], -0.13, 0.0, 0.02, c)
		box(s * 0.06 - 0.046, s * 0.06 + 0.046, 0, 0.014, -0.132, 0.132, Color(0.86, 0.85, 0.80, K.PLASTIC / 255.0))


# ------------------------------------------------------------------ food

const LEAF := Color(0.24, 0.48, 0.18, K.PLASTIC / 255.0)
const STALK := Color(0.42, 0.34, 0.18, K.PLASTIC / 255.0)
const P := K.PLASTIC / 255.0


## A can of food: steel with a paper label that shows what is in it. l: see Foods.MORE. An open one has its lid bent up.
func _look_tin(l: Array, it: Dictionary) -> void:
	var r: float = l[1]
	var h: float = l[2]
	var sz: float = float(l[3]) / r if l[3] > 0.0 else 1.0
	var square := 4.0 if l[3] > 0.0 else 2.0
	var n := 12 if l[3] == 0.0 else 16
	var tin := Color(0.70, 0.71, 0.72, K.BRUSHED / 255.0)
	var food := Color(l[5], P)
	# Two makers: one prints on the color of the label, the other has only a band of it.
	var plain: bool = int(it.get("v", 0)) % 3 == 2
	var paper := Color(Color(0.92, 0.89, 0.80) if plain else l[4], K.PAINT / 255.0)
	var ink := Color(l[4] if plain else (Color(0.94, 0.90, 0.78) if (l[4] as Color).get_luminance() < 0.6 else Color(0.62, 0.12, 0.09)), K.PAINT / 255.0)
	var low := h < r * 1.3
	turned(0, 0, [Vector2(r * 0.96, 0), Vector2(r, h * 0.04), Vector2(r, h * 0.09)], n, tin, 1.0, sz, square)
	turned(0, 0, [Vector2(r, h * 0.09), Vector2(r, h * 0.92)], n, paper, 1.0, sz, square)
	turned(0, 0, [Vector2(r * 1.004, h * 0.10), Vector2(r * 1.004, h * (0.18 if not low else 0.24))], n, ink, 1.0, sz, square)
	turned(0, 0, [Vector2(r, h * 0.92), Vector2(r, h * 0.96), Vector2(r * 0.97, h), Vector2(r * 0.93, h), Vector2(r * 0.92, h * 0.96)], n, tin, 1.0, sz, square)
	if it.has("open"):
		var left := clampf(float(Foods.portions(it)) / float(Foods.of(it.id)[2]), 0.3, 1.0)
		var y := h * 0.86 * left
		turned(0, 0, [Vector2(r * 0.92, h * 0.96), Vector2(r * 0.92, y), Vector2(0, y + 0.002)], n, food, 1.0, sz, square)
		inside(Transform3D(Basis(Vector3.RIGHT, -1.2), Vector3(0, h, -r * sz * 0.94)), func():
			turned(0, r * 0.86 * sz, [Vector2(0, 0), Vector2(r * 0.90, 0), Vector2(r * 0.90, 0.0012), Vector2(0, 0.0012)], n, tin, 1.0, sz, square))
	else:
		turned(0, 0, [Vector2(r * 0.92, h * 0.96), Vector2(r * 0.62, h * 0.96), Vector2(r * 0.58, h * 0.975), Vector2(0, h * 0.975)], n, tin, 1.0, sz, square)
	# What the label shows, on two sides: a name over a picture.
	var w := r * (0.62 if l[3] == 0.0 else 0.74)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func():
			var z := r * sz * 1.02
			front(-w, w, h * 0.68, h * 0.84, z, ink)
			front(-w * 0.72, w * 0.72, h * 0.73, h * 0.79, z + 0.0008, paper)
			_shown(String(l[6]), w, h * (0.28 if low else 0.22), h * 0.64, z, food))


## A cardboard box with a picture. l: as for cans, but width, height and depth.
func _look_pack(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	var h: float = l[2]
	var d: float = l[3] * 0.5
	var paper := Color(l[4], K.PAINT / 255.0)
	box(-w, w, 0, h, -d, d, paper)
	if h < w * 0.8 and h < 0.08:                         # bars are seen from above
		inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, h, 0)), func(): _printed(l, w, -d, d, 0.0006))
	else:
		_printed(l, w, 0.0, h, d + 0.0006)


## A bag of plastic or foil that stands on its foot, with a picture.
func _look_pouch(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	var h: float = l[2]
	var d: float = l[3] * 0.5
	var c := Color(l[4], P)
	turned(0, 0, [Vector2(0.86, 0), Vector2(0.98, h * 0.07), Vector2(1, h * 0.20), Vector2(1, h * 0.74), Vector2(0.96, h * 0.86)], 12, c, w, d, 5.0)
	post(Vector3(0, h * 0.86, 0), Vector2(w * 0.93, d * 0.90), Vector3(0, h * 0.95, 0), Vector2(w * 0.97, 0.0022), c.darkened(0.05))
	box(-w * 0.97, w * 0.97, h * 0.945, h, -0.0022, 0.0022, c.darkened(0.12))
	_printed(l, w * 0.84, h * 0.12, h * 0.84, d + 0.0006)


func _look_cup(l: Array, _it: Dictionary) -> void:
	var r: float = l[1]
	var h: float = l[2]
	var white := Color(0.94, 0.93, 0.89, P)
	turned(0, 0, [Vector2(r * 0.72, 0), Vector2(r * 0.76, h * 0.18)], 12, white)
	turned(0, 0, [Vector2(r * 0.76, h * 0.18), Vector2(r * 0.94, h * 0.86)], 12, Color(l[4], K.PAINT / 255.0))
	turned(0, 0, [Vector2(r * 0.94, h * 0.86), Vector2(r * 0.96, h * 0.95), Vector2(r, h * 0.96), Vector2(r, h * 0.985), Vector2(r * 0.96, h), Vector2(0, h)], 12, white)
	_shown(String(l[6]), r * 0.5, h * 0.30, h * 0.80, r * 0.97, Color(l[5], P))


func _look_pail(l: Array, _it: Dictionary) -> void:
	_food_pail(l[1], l[2], l[4])
	_shown(String(l[6]), l[1] * 0.5, l[2] * 0.20, l[2] * 0.48, l[1] * 0.93, Color(l[5], P))


func _look_cook(_l_: Array, it: Dictionary) -> void:
	lids = Cooking.empty(it)
	_cookware(it.id, int(it.get("v", 0)))
	if not lids:
		_in_the_pot(it)


## How wide a pot or a pan is inside at the bottom and at the rim, where that is, and how high food can stand in it. Trays: half their size.
const ROOMY := {
	"saucepan": [0.078, 0.080, 0.010, 0.088], "pot": [0.104, 0.105, 0.012, 0.115], "stock_pot": [0.133, 0.135, 0.014, 0.220], "pressure_cooker": [0.113, 0.115, 0.012, 0.150], "dutch_oven": [0.112, 0.127, 0.014, 0.105],
	"cast_skillet": [0.110, 0.122, 0.010, 0.036], "frying_pan": [0.096, 0.118, 0.008, 0.034], "wok": [0.050, 0.155, 0.010, 0.080], "camp_pot": [0.074, 0.075, 0.010, 0.095], "jet_cup": [0.048, 0.050, 0.030, 0.128],
}
const TRAYS := {"griddle": [0.215, 0.110, 0.012], "roasting_pan": [0.190, 0.130, 0.010], "baking_sheet": [0.212, 0.147, 0.006], "baking_dish": [0.163, 0.098, 0.010], "mess_kit": [0.092, 0.070, 0.062]}


## Water, and the food in it or on its bottom, each in its color.
func _in_the_pot(it: Dictionary) -> void:
	var foods := Cooking.food_in(it)
	var liquid: Dictionary = Items.liquid(it)
	var fill := clampf(maxf(Items.weight_of(foods) / Items.cap(it.id), 0.12 if not foods.is_empty() else 0.0) + (float(liquid.oz) / float(ItemKinds.VESSELS[it.id][0]) if ItemKinds.VESSELS.has(it.id) else 0.0), 0.10, 1.0)
	if TRAYS.has(it.id):
		var t: Array = TRAYS[it.id]
		var n := mini(foods.size(), 6)
		for q in n:
			var c := Color(Cooking.shown(foods[q]), P)
			var x: float = lerpf(-t[0], t[0], (q + 0.5) / n)
			var r: float = minf(t[0] / n, t[1]) * 0.86
			turned(x, 0.0, [Vector2(r, t[2]), Vector2(r * 0.94, t[2] + 0.012), Vector2(r * 0.55, t[2] + 0.022), Vector2(0, t[2] + 0.025)], 10, c)
		return
	if not ROOMY.has(it.id):
		return                               # a kettle: nobody sees in
	var o: Array = ROOMY[it.id]
	var y: float = lerpf(o[2], o[3], fill)
	var r: float = lerpf(o[0], o[1], fill)
	var wet := float(liquid.oz) > 0.05
	var soup := Color(0.34, 0.46, 0.50, K.ENAMEL / 255.0) if foods.is_empty() else Color(Cooking.shown(foods[0]).lerp(Color(0.62, 0.62, 0.52), 0.55), K.ENAMEL / 255.0)
	turned(0, 0, [Vector2(r, y), Vector2(0, y + (0.0 if wet else 0.004))], 14, soup if wet else Color(Cooking.shown(foods[0]), P))
	if foods.is_empty():
		return
	# Lumps of what is in it.
	var many := 11
	for q in many:
		var a := q * 2.4
		var d := r * 0.80 * sqrt((q + 0.4) / many)
		var c := Color(Cooking.shown(foods[q % foods.size()]).lightened([0.0, 0.12, -0.10][q % 3]) if q % 3 != 2 else Cooking.shown(foods[q % foods.size()]).darkened(0.14), P)
		var big := r * (0.20 + 0.05 * (q % 3))
		turned(cos(a) * d, sin(a) * d, [Vector2(big, y), Vector2(big * 0.8, y + big * (0.18 if wet else 0.38)), Vector2(0, y + big * (0.24 if wet else 0.52))], 7, c)


## Cooked food by itself: on a paper plate.
func _look_dish(it: Dictionary) -> void:
	var white := Color(0.93, 0.92, 0.88, K.PAINT / 255.0)
	turned(0, 0, [Vector2(0.072, 0), Vector2(0.112, 0.013), Vector2(0.114, 0.015), Vector2(0.074, 0.005), Vector2(0, 0.005)], 14, white)
	var c := Cooking.shown(it)
	for q in 9:
		var a := q * 2.4 + rng.randf()
		var d := 0.056 * sqrt((q + 0.2) / 9.0)
		var r := 0.019 + 0.004 * (q % 3)
		turned(cos(a) * d, sin(a) * d, [Vector2(r, 0.005), Vector2(r * 0.85, 0.018 + 0.006 * (q % 2)), Vector2(0, 0.024 + 0.006 * (q % 2))], 8, Color(c.lightened(0.10) if q % 3 == 1 else c.darkened(0.12) if q % 3 == 2 else c, P))


# ------------------------------------------------------------------ what cooks: camp stoves, gas, fire

const PROPANE := Color(0.18, 0.36, 0.22, K.ENAMEL / 255.0)
const BUTANE := Color(0.72, 0.18, 0.12, K.ENAMEL / 255.0)

func _look_gas_bottle(_l_: Array, it: Dictionary) -> void:
	_gas_of(it.id)


## A bottle of cooking gas, its foot at (0, 0, 0).
func _gas_of(id: String) -> void:
	var brass := Color(0.72, 0.58, 0.28, K.BRUSHED / 255.0)
	match id:
		"camp_stove_gas":
			turned(0, 0, [Vector2(0.036, 0), Vector2(0.049, 0.006), Vector2(0.050, 0.150), Vector2(0.040, 0.176), Vector2(0.016, 0.186), Vector2(0.016, 0.206), Vector2(0, 0.206)], 14, PROPANE)
			turned(0, 0, [Vector2(0.0505, 0.040), Vector2(0.0505, 0.105)], 14, Color(0.90, 0.88, 0.80, K.PAINT / 255.0))
			turned(0, 0, [Vector2(0.0510, 0.062), Vector2(0.0510, 0.084)], 14, Color(0.76, 0.14, 0.09, K.PAINT / 255.0))
			turned(0, 0, [Vector2(0.012, 0.206), Vector2(0.012, 0.214), Vector2(0, 0.214)], 8, brass)
		"butane_can":
			turned(0, 0, [Vector2(0.046, 0), Vector2(0.054, 0.006), Vector2(0.055, 0.050), Vector2(0.048, 0.072), Vector2(0.020, 0.084), Vector2(0.018, 0.090), Vector2(0, 0.090)], 14, BUTANE)
			turned(0, 0, [Vector2(0.0555, 0.018), Vector2(0.0555, 0.040)], 14, Color(0.92, 0.90, 0.84, K.PAINT / 255.0))
			turned(0, 0, [Vector2(0.008, 0.090), Vector2(0.008, 0.098), Vector2(0, 0.098)], 8, brass)
		"propane_tank":
			var c := Color(0.84, 0.84, 0.81, K.ENAMEL / 255.0)
			turned(0, 0, [Vector2(0.105, 0), Vector2(0.105, 0.030), Vector2(0.130, 0.045), Vector2(0.154, 0.090), Vector2(0.156, 0.250), Vector2(0.130, 0.315), Vector2(0.060, 0.345), Vector2(0, 0.350)], 16, c)
			turned(0, 0, [Vector2(0.1575, 0.150), Vector2(0.1575, 0.215)], 16, Color(0.14, 0.28, 0.52, K.PAINT / 255.0))
			for s: float in [-1.0, 1.0]:                     # the collar with its two grips
				box(minf(s * 0.092, s * 0.100), maxf(s * 0.092, s * 0.100), 0.320, 0.450, -0.055, 0.055, c.darkened(0.06))
			box(-0.095, 0.095, 0.425, 0.450, -0.060, -0.050, c.darkened(0.06))
			rod(Vector3(0, 0.345, 0), Vector3(0, 0.400, 0), 0.016, brass, 8)
			turned(0, 0, [Vector2(0.030, 0.400), Vector2(0.030, 0.418), Vector2(0, 0.420)], 8, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0))


## The camp stove with two burners: shut a flat green case, set up ("up") with its lid as a wind screen. What gas is on it, too.
func _look_coalman(_l_: Array, it: Dictionary) -> void:
	var green := Color(0.13, 0.30, 0.19, K.ENAMEL / 255.0)
	var steel := Color(0.62, 0.63, 0.64, K.BRUSHED / 255.0)
	var dark := Color(0.12, 0.12, 0.13, K.STEEL / 255.0)
	var w := 0.28
	var d := 0.17
	if not it.has("up"):
		soft(-w, w, 0.0, 0.062, -d, d, 0.008, green)
		soft(-w, w, 0.064, 0.112, -d, d, 0.008, green.darkened(0.08))
		for x: float in [-0.16, 0.16]:
			box(x - 0.014, x + 0.014, 0.045, 0.085, d, d + 0.006, steel)
		bar([Vector3(-0.055, 0.066, d), Vector3(-0.050, 0.066, d + 0.034), Vector3(0.050, 0.066, d + 0.034), Vector3(0.055, 0.066, d)], 0.007, dark, 6)
		_word("COALMAN", 0, 0.022, 0.024, d + 0.0008, Color(0.90, 0.86, 0.74, K.PAINT / 255.0), 0.30)
		return
	box(-w, w, 0.0, 0.085, -d, d, green, SIDES | BOTTOM)
	flat(-w + 0.004, w - 0.004, -d + 0.004, d - 0.004, 0.070, steel.darkened(0.10))
	for s: float in [-1.0, 1.0]:
		flat(minf(s * w, s * (w - 0.006)), maxf(s * w, s * (w - 0.006)), -d, d, 0.085, green)
		flat(-w, w, minf(s * d, s * (d - 0.006)), maxf(s * d, s * (d - 0.006)), 0.085, green)
	for x: float in [-0.135, 0.135]:
		turned(x, 0.02, [Vector2(0.034, 0.070), Vector2(0.034, 0.084), Vector2(0.028, 0.088), Vector2(0, 0.088)], 12, dark)
		turned(x, 0.02, [Vector2(0.078, 0.0708), Vector2(0.050, 0.0712)], 14, steel.darkened(0.3))
		turned_out(x, 0.036, d, [Vector2(0.018, 0.0), Vector2(0.016, 0.018), Vector2(0, 0.019)], 10, dark)
		box(x - 0.002, x + 0.002, 0.036, 0.052, d + 0.018, d + 0.0195, Color(0.86, 0.18, 0.10, K.PLASTIC / 255.0), FRONT)
	# The grate.
	for q in 9:
		var x := lerpf(-w + 0.02, w - 0.02, q / 8.0)
		rod(Vector3(x, 0.104, -d + 0.02), Vector3(x, 0.104, d - 0.02), 0.0028, steel, 4)
	for z: float in [-d + 0.02, 0.02, d - 0.02]:
		rod(Vector3(-w + 0.01, 0.1015, z), Vector3(w - 0.01, 0.1015, z), 0.0032, steel, 4)
	_word("COALMAN", 0, 0.030, 0.024, d + 0.0008, Color(0.90, 0.86, 0.74, K.PAINT / 255.0), 0.20)
	# The lid behind it, and the two wings that keep the wind out.
	inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.085, -d)), func(): box(-w, w, 0.0, 0.315, -0.012, 0.0, green))
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, -s * 0.18), Vector3(s * (w - 0.004), 0.085, -d)), func(): box(minf(0.0, s * 0.004), maxf(0.0, s * 0.004), 0.0, 0.20, 0.0, 0.25, green.lightened(0.08)))
	var tank: Dictionary = (it.get("heat", {}) as Dictionary).get("tank", {})
	if not tank.is_empty():
		rod(Vector3(w, 0.050, 0.09), Vector3(w + 0.075, 0.062, 0.09), 0.007, Color(0.72, 0.58, 0.28, K.BRUSHED / 255.0), 6)
		if tank.id == "camp_stove_gas":
			inside(Transform3D(Basis(Vector3.BACK, 1.25), Vector3(w + 0.265, 0.052, 0.09)), func(): _gas_of("camp_stove_gas"))


## One burner on three legs, the canister under it.
func _look_jet(_l_: Array, it: Dictionary) -> void:
	var dark := Color(0.13, 0.13, 0.14, K.PLASTIC / 255.0)
	var steel := Color(0.66, 0.67, 0.68, K.BRUSHED / 255.0)
	var tank: Dictionary = (it.get("heat", {}) as Dictionary).get("tank", {})
	if it.has("up"):
		for q in 3:
			var a := TAU * q / 3.0 + 0.5
			var o := Vector3(cos(a), 0, sin(a))
			bar([o * 0.030 + Vector3.UP * 0.108, o * 0.075 + Vector3.UP * 0.090, o * 0.092], 0.004, dark, 5)
	var low := 0.0 if it.has("up") else -0.098
	if not tank.is_empty() and it.has("up"):
		_gas_of("butane_can")
	turned(0, 0, [Vector2(0.012, 0.098 + low), Vector2(0.024, 0.104 + low), Vector2(0.024, 0.118 + low), Vector2(0.040, 0.130 + low), Vector2(0.046, 0.146 + low), Vector2(0.040, 0.146 + low), Vector2(0.034, 0.136 + low), Vector2(0, 0.136 + low)], 14, steel)
	turned(0, 0, [Vector2(0.0465, 0.132 + low), Vector2(0.0465, 0.140 + low)], 14, Color(0.90, 0.46, 0.08, K.PLASTIC / 255.0))
	for q in 3:
		var a := TAU * q / 3.0
		var o := Vector3(cos(a), 0, sin(a))
		bar([o * 0.040 + Vector3.UP * (0.142 + low), o * 0.058 + Vector3.UP * (0.154 + low), o * 0.022 + Vector3.UP * (0.154 + low)], 0.0025, steel, 4)
	rod(Vector3(0.022, 0.111 + low, 0), Vector3(0.070, 0.111 + low, 0), 0.003, steel, 5)
	box(0.066, 0.086, 0.104 + low, 0.118 + low, -0.004, 0.004, dark)


## A ring of stones with an iron grate over it. The wood in it goes by "heat".
func _look_campfire(_l_: Array, it: Dictionary) -> void:
	for q in 11:
		var a := TAU * q / 11.0
		var g := 0.42 + 0.05 * (q % 3)
		inside(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.40, 0, sin(a) * 0.40)), func(): soft(-0.075, 0.075, -0.03, 0.13 + 0.03 * (q % 3), -0.105, 0.105, 0.035, Color(g, g * 0.98, g * 0.94, K.PAINT / 255.0)))
	turned(0, 0, [Vector2(0.36, 0.012), Vector2(0.18, 0.030), Vector2(0, 0.036)], 12, Color(0.20, 0.19, 0.18, K.PAINT / 255.0))
	var heat: Dictionary = it.get("heat", {})
	var burnt: bool = heat.get("burnt", false)
	var logs := clampi(ceili(float(heat.get("wood", Cooking.WOOD_LASTS)) / Cooking.WOOD_LASTS * 2.0) + 1, 0, 6) if float(heat.get("wood", 1.0)) > 0.0 else 0
	for q in logs:
		var a := q * 1.05 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		_split_log(o * -0.24 + Vector3.UP * (0.05 + 0.022 * q), o * 0.20 + Vector3.UP * (0.10 + 0.020 * q), 0.036, burnt)
	_grate(0.312)


func _grate(y: float) -> void:
	var iron := Color(0.13, 0.13, 0.13, K.STEEL / 255.0)
	for q in 9:
		var x := -0.28 + q * 0.07
		rod(Vector3(x, y - 0.004, -0.19), Vector3(x, y - 0.004, 0.19), 0.004, iron, 4)
	for z: float in [-0.19, 0.19]:
		rod(Vector3(-0.30, y - 0.006, z), Vector3(0.30, y - 0.006, z), 0.006, iron, 5)
	for x: float in [-0.29, 0.29]:
		for z: float in [-0.19, 0.19]:
			rod(Vector3(x, 0.0, z), Vector3(x, y - 0.006, z), 0.006, iron, 5)


func _split_log(a: Vector3, b: Vector3, r: float, burnt := false) -> void:
	var bark := Color(0.34, 0.25, 0.17, K.OAK / 255.0) if not burnt else Color(0.07, 0.065, 0.06, K.PAINT / 255.0)
	rod(a, b, r, bark, 6)
	for e: Array in [[b, (b - a).normalized()], [a, (a - b).normalized()]]:
		var q := Quaternion(Vector3.UP, e[1])
		inside(Transform3D(Basis(q), e[0]), func(): turned(0, 0, [Vector2(r * 0.88, 0.0008), Vector2(0, 0.0008)], 6, Color(0.74, 0.58, 0.38, K.PINE / 255.0) if not burnt else bark.lightened(0.05)))


## A bundle of split logs with a string round it.
func _look_firewood(_l_: Array, _it: Dictionary) -> void:
	for e: Vector2 in [Vector2(-0.075, 0.040), Vector2(0.0, 0.038), Vector2(0.075, 0.041), Vector2(-0.038, 0.104), Vector2(0.038, 0.103), Vector2(0.0, 0.166)]:
		_split_log(Vector3(-0.20, e.y, e.x), Vector3(0.20, e.y, e.x), 0.038)
	for x: float in [-0.10, 0.10]:
		bar([Vector3(x, 0.0, -0.118), Vector3(x, 0.040, -0.124), Vector3(x, 0.208, -0.018), Vector3(x, 0.208, 0.018), Vector3(x, 0.040, 0.124), Vector3(x, 0.0, 0.118)], 0.003, Color(0.88, 0.80, 0.60, K.CLOTH / 255.0), 4)


## The front of a pack: the name over a picture, or only letters ("!MRE").
func _printed(l: Array, w: float, y0: float, y1: float, z: float) -> void:
	var paper := Color(l[4], K.PAINT / 255.0)
	var food := Color(l[5], P)
	var h := y1 - y0
	if String(l[6]).begins_with("!"):
		_word(String(l[6]).substr(1), 0, y0 + h * 0.50, minf(h * 0.24, w * 0.44), z, food, w * 1.6)
		for q in 3:
			front(-w * 0.62, w * [0.62, 0.40, 0.52][q], y0 + h * (0.34 - q * 0.10), y0 + h * (0.38 - q * 0.10), z, food)
		return
	var ink := Color(Color(0.94, 0.90, 0.78) if paper.get_luminance() < 0.55 else Color(0.62, 0.12, 0.09), paper.a)
	front(-w * 0.80, w * 0.80, y0 + h * 0.72, y0 + h * 0.92, z, ink)
	front(-w * 0.58, w * 0.58, y0 + h * 0.785, y0 + h * 0.855, z + 0.0006, paper)
	# (White food on a white pack can't be seen.)
	if absf(food.get_luminance() - paper.get_luminance()) < 0.12:
		front(-w * 0.80, w * 0.80, y0 + h * 0.10, y0 + h * 0.66, z, Color(paper.darkened(0.45), paper.a))
	_shown(String(l[6]), w * 0.86, y0 + h * 0.12, y0 + h * 0.64, z + 0.0008, food)


## The picture on a label: from -w to w, y0 to y1.
func _shown(what: String, w: float, y0: float, y1: float, z: float, c: Color) -> void:
	var dark := Color(c.darkened(0.25), P)
	var light := Color(c.lightened(0.25), P)
	var mid := (y0 + y1) * 0.5
	var r := minf((y1 - y0) * 0.5, w * 0.95)
	match what:
		"dots":
			for q in 9:
				var p := Vector2((q % 3 - 1) * r * 0.62 + (q / 3 % 2) * r * 0.2, (q / 3 - 1) * r * 0.60)
				_dot(p.x, mid + p.y, r * 0.30, z, [c, light, dark][q % 3 if q % 2 else 0])
		"grains":
			for q in 14:
				var a := q * 2.4
				var p := Vector2(cos(a), sin(a)) * r * 0.86 * sqrt((q + 0.5) / 14.0)
				var t := Vector2(cos(a * 1.7), sin(a * 1.7)) * r * 0.17
				var s := Vector2(-t.y, t.x) * 0.42
				_four(Vector3(p.x - t.x - s.x, mid + p.y - t.y - s.y, z), Vector3(p.x + t.x - s.x, mid + p.y + t.y - s.y, z), Vector3(p.x + t.x + s.x, mid + p.y + t.y + s.y, z), Vector3(p.x - t.x + s.x, mid + p.y - t.y + s.y, z), Vector3.BACK, [c, light, dark][q % 3])
		"bows":
			for q in 3:
				var o := Vector2([-0.40, 0.40, 0.0][q], [0.42, 0.42, -0.42][q]) * r
				for s: float in [-1.0, 1.0]:
					var p := [Vector3(o.x, mid + o.y - r * 0.07, z), Vector3(o.x + s * r * 0.42, mid + o.y - r * 0.28, z), Vector3(o.x + s * r * 0.42, mid + o.y + r * 0.28, z), Vector3(o.x, mid + o.y + r * 0.07, z)]
					if s < 0.0:
						p.reverse()
					_four(p[0], p[1], p[2], p[3], Vector3.BACK, [c, light, dark][q])
		"rings":
			for q in 3:
				var x := (q - 1) * r * 0.70
				_dot(x, mid + (q % 2) * r * 0.42 - r * 0.2, r * 0.52, z + q * 0.0004, c if q % 2 else light)
				_dot(x, mid + (q % 2) * r * 0.42 - r * 0.2, r * 0.17, z + q * 0.0004 + 0.0003, dark)
		"slices":
			for q in 4:
				var p := Vector2((q % 2) * 2 - 1, q / 2 * 2 - 1) * r * 0.42
				_dot(p.x, mid + p.y, r * 0.42, z + q * 0.0003, c)
				_dot(p.x, mid + p.y, r * 0.20, z + q * 0.0003 + 0.0002, light)
		"sticks":
			for q in 5:
				var x := (q - 2) * r * 0.36
				_four(Vector3(x - r * 0.22, y0, z), Vector3(x - r * 0.02, y0, z), Vector3(x + r * 0.24, y1, z), Vector3(x + r * 0.04, y1, z), Vector3.BACK, [c, light, dark][q % 3])
		"mixed":
			for q in 9:
				_dot((q % 3 - 1) * r * 0.62, mid + (q / 3 - 1) * r * 0.60, r * 0.28, z, Color([LEAF.lightened(0.15), c.lightened(0.0), Color(0.96, 0.82, 0.34), Color(0.82, 0.20, 0.14)][(q * 2 + q / 3) % 4], P))
		"leaf":
			for q in 3:
				var x := (q - 1) * r * 0.62
				_four(Vector3(x, y0, z), Vector3(x + r * 0.36, mid, z), Vector3(x, y1, z), Vector3(x - r * 0.36, mid, z), Vector3.BACK, [c, light, dark][q])
		"fish":
			_dot(-r * 0.12, mid, r * 0.62, z, c, 0.48)
			_four(Vector3(r * 0.36, mid, z), Vector3(r * 0.95, mid - r * 0.42, z), Vector3(r * 0.80, mid, z), Vector3(r * 0.95, mid + r * 0.42, z), Vector3.BACK, dark)
			_dot(-r * 0.48, mid + r * 0.08, r * 0.07, z + 0.0004, Color(0.08, 0.08, 0.09, P))
		"block":
			front(-r * 0.80, r * 0.80, mid - r * 0.50, mid + r * 0.42, z, c)
			for q in 3:
				front(-r * 0.80 + r * 0.52 * q, -r * 0.80 + r * 0.52 * q + r * 0.08, mid - r * 0.50, mid + r * 0.42, z + 0.0004, dark)
			front(-r * 0.80, r * 0.80, mid + r * 0.28, mid + r * 0.42, z + 0.0006, light)
		"bowl":
			_dot(0, mid + r * 0.22, r * 0.86, z + 0.0004, c, 0.42)
			for q in 3:
				_dot((q - 1) * r * 0.40, mid + r * (0.30 - 0.14 * (q % 2)), r * 0.12, z + 0.0008, light if q % 2 else dark)
			_four(Vector3(-r * 0.44, mid - r * 0.78, z), Vector3(r * 0.44, mid - r * 0.78, z), Vector3(r * 0.94, mid + r * 0.24, z), Vector3(-r * 0.94, mid + r * 0.24, z), Vector3.BACK, Color(0.95, 0.94, 0.90, P))
		_:
			_dot(-r * 0.36, mid - r * 0.10, r * 0.60, z, dark)
			_dot(r * 0.26, mid, r * 0.72, z + 0.0004, c)
			_dot(r * 0.06, mid + r * 0.24, r * 0.17, z + 0.0008, light)


## Four corners and nothing printed on them.
func _four(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	quad(a, b, c, d, n, col, Vector2.ZERO, Vector2(0.03, 0), Vector2(0.03, 0.03), Vector2(0, 0.03))


## A flat round spot on the front. high: against how wide it is.
func _dot(x: float, y: float, r: float, z: float, c: Color, high := 1.0) -> void:
	var p := []
	for q in 8:
		p.append(Vector3(x + cos(TAU * (q + 0.5) / 8.0) * r, y + sin(TAU * (q + 0.5) / 8.0) * r * high, z))
	_four(p[0], p[1], p[2], p[3], Vector3.BACK, c)
	_four(p[0], p[3], p[4], p[7], Vector3.BACK, c)
	_four(p[4], p[5], p[6], p[7], Vector3.BACK, c)


## Vegetables and fruit: l[5] says how they are made.
func _look_veg(l: Array, it: Dictionary) -> void:
	var c := Color((l[4] as Color).lightened(rng.randf_range(0.0, 0.10)).darkened(rng.randf_range(0.0, 0.10)), P)
	call("_veg_" + String(l[5]), float(l[1]), float(l[2]), float(l[3]), c, it)


## Something round of eight or so sides. flat_: against a ball. dent: how deep the top is.
func _round(x: float, y: float, z: float, r: float, c: Color, flat_ := 1.0, sides := 9, dent := 0.0) -> void:
	turned(x, z, [Vector2(0, y), Vector2(r * 0.66, y + r * flat_ * 0.22), Vector2(r, y + r * flat_ * 0.92), Vector2(r * 0.74, y + r * flat_ * 1.70), Vector2(r * 0.28, y + r * flat_ * 2.0), Vector2(0, y + r * flat_ * (2.0 - dent))], sides, c)


## Lying along x: profile is [how far along, radius], ...
func _lying(profile: Array, sides: int, c: Color, up := -1.0, at_ := Vector3.ZERO, turn := 0.0, squash := 1.0) -> void:
	var r := 0.0
	var pts := []
	for p: Vector2 in profile:
		r = maxf(r, p.y)
		pts.append(Vector2(p.y, p.x))
	var y := up if up >= 0.0 else r * squash
	inside(Transform3D(Basis(Vector3.UP, turn), at_) * Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0, y, 0)), func(): turned(0, 0, pts, sides, c, 1.0, squash))


## A few leaves out of one point.
func _tuft(foot: Vector3, n: int, long: float, wide: float, rise: float, c: Color, droop := 0.6, shape := IndoorPlants.LANCE) -> void:
	var a := rng.randf() * TAU
	for q in n:
		IndoorPlants.leaf(self, foot, a + TAU * q / n, long * rng.randf_range(0.8, 1.1), wide, rise + rng.randf_range(-0.15, 0.15), droop, shape, c, Color(0, 0, 0, 0), 0.35, true)


func _veg_tomato(r: float, _h: float, _k: float, c: Color, _it: Dictionary) -> void:
	_round(0, 0, 0, r, c, 0.86, 10, 0.16)
	_tuft(Vector3(0, r * 1.60, 0), 5, r * 0.75, r * 0.30, 0.25, LEAF, 1.0)
	rod(Vector3(0, r * 1.55, 0), Vector3(0.002, r * 1.95, 0), 0.0025, LEAF, 5)


func _veg_apple(r: float, _h: float, _k: float, c: Color, it: Dictionary) -> void:
	if int(it.get("v", 0)) % 4 == 3:
		c = Color(0.56, 0.70, 0.22, P)
	turned(0, 0, [Vector2(0, 0.003), Vector2(r * 0.46, 0), Vector2(r * 0.90, r * 0.62), Vector2(r, r * 1.12), Vector2(r * 0.80, r * 1.62), Vector2(r * 0.36, r * 1.80), Vector2(0, r * 1.52)], 10, c)
	rod(Vector3(0, r * 1.52, 0), Vector3(0.004, r * 2.05, 0), 0.0018, STALK, 5)
	if rng.randf() < 0.5:
		IndoorPlants.leaf(self, Vector3(0.003, r * 1.9, 0), 0.4, r * 0.8, r * 0.42, 0.4, 0.8, IndoorPlants.OVAL, LEAF)


func _veg_citrus(r: float, _h: float, _k: float, c: Color, _it: Dictionary) -> void:
	_round(0, 0, 0, r, c, 0.96, 10, 0.04)
	turned(0, 0, [Vector2(r * 0.13, r * 1.90), Vector2(0, r * 1.95)], 6, LEAF)


## Peaches, apricots and plums: a ball with a seam.
func _veg_stone(r: float, _h: float, _k: float, c: Color, _it: Dictionary) -> void:
	_round(0, 0, 0, r, c, 0.96, 10, 0.18)
	var pts := []
	for q in 6:
		var a := -0.5 + q * 0.42
		pts.append(Vector3(0, r * 0.97 + sin(a) * r * 0.985, cos(a) * r * 0.985))
	bar(pts, r * 0.045, c.darkened(0.22), 4)
	if c.r > 0.6:                                        # red where the sun was
		turned(0, 0, [Vector2(r * 0.90, r * 1.27), Vector2(r * 0.76, r * 1.64), Vector2(r * 0.30, r * 1.935), Vector2(0, r * 1.76)], 10, Color(c.lerp(Color(0.80, 0.22, 0.16), 0.5), P))
	rod(Vector3(0, r * 1.7, 0), Vector3(0.003, r * 2.1, 0), 0.0016, STALK, 5)


func _veg_pear(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	turned(0, 0, [Vector2(0, 0.002), Vector2(r * 0.52, 0), Vector2(r * 0.96, h * 0.20), Vector2(r, h * 0.38), Vector2(r * 0.62, h * 0.66), Vector2(r * 0.46, h * 0.86), Vector2(r * 0.22, h * 0.97), Vector2(0, h * 0.95)], 10, c, 1.0, 1.0)
	if k == 0.0:
		rod(Vector3(0, h * 0.95, 0), Vector3(0.006, h * 1.16, 0), 0.0018, STALK, 5)


## Carrots and parsnips.
func _veg_root(l: float, r: float, _k: float, c: Color, _it: Dictionary) -> void:
	_lying([Vector2(-l, 0), Vector2(-l * 0.96, r * 0.72), Vector2(-l * 0.80, r), Vector2(0.0, r * 0.70), Vector2(l * 0.70, r * 0.30), Vector2(l, 0.001)], 8, c)
	for q in 3:
		var x := -l * 0.55 + q * l * 0.36
		rod(Vector3(x, r * (1.90 - q * 0.22), -r * 0.35), Vector3(x + 0.002, r * (1.90 - q * 0.22), r * 0.30), r * 0.05, c.darkened(0.25), 4)
	if c.g < 0.65:
		for q in 5:
			IndoorPlants.leaf(self, Vector3(-l * 0.97, r, 0), PI + (q - 2) * 0.28, l * rng.randf_range(0.45, 0.65), r * 0.55, 0.15 + 0.2 * (q % 2), 0.4, IndoorPlants.LANCE, LEAF, Color(0, 0, 0, 0), 0.35, true)


## Cucumbers (0), zucchini (1), eggplants (2).
func _veg_long(l: float, r: float, k: float, c: Color, _it: Dictionary) -> void:
	if k == 2.0:
		_lying([Vector2(-l, r * 0.30), Vector2(-l * 0.72, r * 0.56), Vector2(-l * 0.1, r * 0.78), Vector2(l * 0.55, r), Vector2(l * 0.88, r * 0.72), Vector2(l, 0)], 10, c)
		_lying([Vector2(-l * 1.32, r * 0.10), Vector2(-l * 1.02, r * 0.16), Vector2(-l * 0.98, r * 0.44), Vector2(-l * 0.70, r * 0.64)], 7, LEAF, r)
		return
	_lying([Vector2(-l, 0), Vector2(-l * 0.93, r * 0.66), Vector2(-l * 0.6, r * 0.95), Vector2(l * 0.5, r), Vector2(l * 0.9, r * 0.74), Vector2(l, 0)], 8, c)
	if k == 1.0:
		_lying([Vector2(-l * 1.18, r * 0.30), Vector2(-l * 0.94, r * 0.50)], 6, Color(0.62, 0.66, 0.40, P), r)
		return
	for q in 5:                                          # paler stripes at the tip
		var a := PI * q / 4.0
		rod(Vector3(l * 0.25, r + sin(a) * r, cos(a) * r), Vector3(l * 0.9, r + sin(a) * r * 0.75, cos(a) * r * 0.75), r * 0.07, c.lightened(0.22), 4)


func _veg_pepper(r: float, h: float, _k: float, c: Color, it: Dictionary) -> void:
	c = [c, Color(0.78, 0.12, 0.08, P), Color(0.94, 0.72, 0.14, P), c][int(it.get("v", 0)) % 4]
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		turned(cos(a) * r * 0.42, sin(a) * r * 0.42, [Vector2(r * 0.22, 0.001), Vector2(r * 0.46, h * 0.08), Vector2(r * 0.58, h * 0.55), Vector2(r * 0.56, h * 0.78), Vector2(r * 0.30, h * 0.90), Vector2(0, h * 0.86)], 7, c)
	turned(0, 0, [Vector2(r * 0.42, h * 0.84), Vector2(r * 0.10, h * 0.88), Vector2(r * 0.09, h * 1.08), Vector2(0, h * 1.09)], 6, LEAF)


func _veg_chili(l: float, r: float, _k: float, c: Color, _it: Dictionary) -> void:
	bar([Vector3(-l, r, 0), Vector3(-l * 0.4, r, 0.004), Vector3(l * 0.2, r, 0.002)], r, c, 7)
	_lying([Vector2(l * 0.18, r * 0.98), Vector2(l * 0.7, r * 0.5), Vector2(l, 0)], 7, c, r)
	_lying([Vector2(-l * 1.5, r * 0.22), Vector2(-l * 1.06, r * 0.3), Vector2(-l, r * 1.08), Vector2(-l * 0.88, r * 1.04)], 6, LEAF, r)


## A heap of beans or pods, or stalks side by side (few of them).
func _veg_sticks(l: float, r: float, k: float, c: Color, _it: Dictionary) -> void:
	var n := int(k)
	for q in n:
		var y := r + (q % 3) * r * 1.5
		var z := (q - n * 0.5) * r * (0.9 if n > 6 else 2.1)
		var a := rng.randf_range(-0.35, 0.35) if n > 6 else 0.0
		var d := Vector3(cos(a), 0, sin(a)) * l
		var m := Vector3(rng.randf_range(-0.01, 0.01), y, z)
		if n <= 6:                                       # rhubarb: red below, green above, a leaf cut short
			rod(m - d, m + d * 0.4, r, c, 6)
			rod(m + d * 0.4, m + d, r * 0.95, c.lerp(LEAF, 0.6), 6)
			continue
		var bow := Vector3(0, 0, rng.randf_range(-0.008, 0.008))
		bar([m - d, m + bow, m + d], r, c.lightened(rng.randf_range(0.0, 0.15)), 5)


## Asparagus: spears in a bundle, with a band round it.
func _veg_spears(l: float, r: float, k: float, c: Color, _it: Dictionary) -> void:
	for q in int(k):
		var a := q * 2.4
		var d := sqrt(q / k) * r * 4.2
		var y := r * 4.6 + sin(a) * d
		_lying([Vector2(-l + (q % 3) * 0.004, r * 0.9), Vector2(l * 0.62, r), Vector2(l * 0.80, r * 1.2), Vector2(l * 1.02 + (q % 4) * 0.004, 0)], 5, c.lightened(0.06 * (q % 3)), y, Vector3(0, 0, cos(a) * d))
	for x: float in [-l * 0.5, l * 0.3]:
		_lying([Vector2(x, r * 5.3), Vector2(x + 0.012, r * 5.3)], 10, Color(0.36, 0.30, 0.66, P), r * 4.6)


## Potatoes, sweet potatoes, lemons, limes, kiwis and mangos: l: half its length.
func _veg_tuber(l: float, r: float, k: float, c: Color, it: Dictionary) -> void:
	var nose: bool = it.id in ["lemon", "lime"]
	var tip := l * 1.0
	_lying([Vector2(-tip, 0), Vector2(-l * 0.86, r * (0.30 if nose else 0.52)), Vector2(-l * 0.5, r * 0.90), Vector2(l * 0.12, r), Vector2(l * 0.66, r * 0.80), Vector2(l * 0.88, r * (0.30 if nose else 0.46)), Vector2(tip, 0)], 8, c, -1.0, Vector3.ZERO, 0.0, 0.88 if not nose else 1.0)
	if k == 1.0:                                         # a mango blushes
		_lying([Vector2(-tip * 1.01, 0), Vector2(-l * 0.87, r * 0.54), Vector2(-l * 0.5, r * 0.92), Vector2(-l * 0.1, r * 0.975)], 8, Color(c.lerp(Color(0.74, 0.16, 0.14), 0.6), P), r * 0.88, Vector3.ZERO, 0.0, 0.88)
	if it.id in ["potato", "sweet_potato"]:
		for q in 4:
			var a := 0.6 + q * 0.6
			var x := l * (-0.5 + q * 0.32)
			rod(Vector3(x, r * 0.88 + sin(a) * r * 0.84, cos(a) * r * 0.90), Vector3(x + 0.004, r * 0.88 + sin(a) * r * 0.85, cos(a) * r * 0.90), 0.0022, c.darkened(0.35), 4)


## Garlic (0) and onions (1).
func _veg_bulb(r: float, h: float, k: float, c: Color, it: Dictionary) -> void:
	if k == 1.0 and int(it.get("v", 0)) % 4 == 3:
		c = Color(0.46, 0.14, 0.28, P)                   # a red one
	turned(0, 0, [Vector2(r * 0.30, 0), Vector2(r * 0.85, h * 0.18), Vector2(r, h * 0.40), Vector2(r * 0.72, h * 0.68), Vector2(r * 0.18, h * 0.88), Vector2(r * 0.12, h * 1.06), Vector2(0, h * 1.06)], 8 if k == 0.0 else 10, c)
	if k == 0.0:
		for q in 6:
			var a := TAU * q / 6.0
			bar([Vector3(cos(a) * r * 0.86, h * 0.18, sin(a) * r * 0.86), Vector3(cos(a) * r * 1.0, h * 0.40, sin(a) * r * 1.0), Vector3(cos(a) * r * 0.70, h * 0.68, sin(a) * r * 0.70), Vector3(cos(a) * r * 0.18, h * 0.88, sin(a) * r * 0.18)], 0.0014, Color(0.78, 0.66, 0.72, P), 4)
	else:
		for q in 5:
			var a := TAU * q / 5.0
			bar([Vector3(cos(a) * r * 0.86, h * 0.18, sin(a) * r * 0.86), Vector3(cos(a) * r * 1.0, h * 0.40, sin(a) * r * 1.0), Vector3(cos(a) * r * 0.72, h * 0.68, sin(a) * r * 0.72)], 0.0012, c.darkened(0.18), 4)
		_tuft(Vector3(0, 0.002, 0), 5, r * 0.35, 0.003, -0.05, Color(0.80, 0.72, 0.54, P), 0.1)


## Beets (0) and turnips (1), with short leaves.
func _veg_turnip(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	inside(Transform3D(Basis(Vector3.FORWARD, -1.15), Vector3(-r * 0.3, r * 0.92, 0)), func():
		if k == 1.0:
			turned(0, 0, [Vector2(r, h * 0.02), Vector2(r * 0.84, h * 0.30), Vector2(r * 0.24, h * 0.42), Vector2(0, h * 0.38)], 10, Color(0.58, 0.24, 0.48, P))
			turned(0, 0, [Vector2(0, -h * 0.98), Vector2(r * 0.10, -h * 0.66), Vector2(r * 0.68, -h * 0.34), Vector2(r, h * 0.02)], 10, c)
		else:
			turned(0, 0, [Vector2(0, -h * 0.98), Vector2(r * 0.10, -h * 0.66), Vector2(r * 0.68, -h * 0.34), Vector2(r, 0), Vector2(r * 0.80, h * 0.32), Vector2(r * 0.22, h * 0.44), Vector2(0, h * 0.40)], 10, c)
		for q in 6:
			var a := TAU * q / 6.0
			var foot := Vector3(cos(a) * r * 0.10, h * 0.40, sin(a) * r * 0.10)
			var top := foot + Vector3(cos(a) * r * 0.35, h * 0.55, sin(a) * r * 0.35)
			rod(foot, top, 0.0026, c if k == 0.0 else Color(0.66, 0.76, 0.44, P), 5)
			IndoorPlants.leaf(self, top, a, r * 1.3, r * 0.75, 1.1, 0.7, IndoorPlants.OVAL, LEAF, Color(0, 0, 0, 0), 0.35, true))


## Radishes, held together at their leaves.
func _veg_bunch(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	for q in int(k):
		var a := (q - (k - 1) * 0.5) * 0.30
		var d := Vector3(cos(a), 0, sin(a))
		var m := d * (0.050 + 0.018 * (q % 2)) + Vector3.UP * (r + 0.016 * (q % 2))
		_round(m.x, m.y - r, m.z, r, c.lightened(0.06 * (q % 3)), 0.95, 7)
		rod(m + d * r * 0.8, m + d * (r + h * 0.7), 0.0016, Color(0.94, 0.90, 0.88, P), 4)
		rod(Vector3(-0.012, 0.014, a * 0.02), m - d * r * 0.8, 0.0018, LEAF, 4)
		IndoorPlants.leaf(self, Vector3(-0.010, 0.012 + 0.004 * (q % 3), a * 0.02), PI + a * 1.6, 0.095, 0.038, 0.25 + 0.12 * (q % 3), 0.7, IndoorPlants.OVAL, LEAF, Color(0, 0, 0, 0), 0.35, true)
	_lying([Vector2(-0.016, 0.012), Vector2(-0.006, 0.012)], 8, Color(0.24, 0.40, 0.72, P), 0.014)


## Broccoli (0) and cauliflower (1): a stem and a crown of knobs.
func _veg_florets(r: float, _h: float, k: float, c: Color, _it: Dictionary) -> void:
	var stem := Color(0.58, 0.70, 0.40, P)
	turned(0, 0, [Vector2(r * 0.30, 0), Vector2(r * 0.28, r * 0.62), Vector2(r * 0.62, r * 1.05)], 8, stem)
	_round(0, r * 0.90, 0, r * 0.62, c, 0.72, 8)
	for q in 13:
		var a := q * 2.4
		var d := sqrt((q + 0.5) / 13.0)
		var y := r * (1.0 + 0.62 * sqrt(1.0 - d * d * 0.9))
		_round(cos(a) * r * d * 0.80, y - r * 0.12, sin(a) * r * d * 0.80, r * rng.randf_range(0.24, 0.32), c.lightened(0.05 * (q % 3)), 0.80, 6)
	if k == 1.0:
		for q in 6:
			IndoorPlants.leaf(self, Vector3(cos(q * 1.05) * r * 0.30, r * 0.30, sin(q * 1.05) * r * 0.30), q * 1.05, r * 1.35, r * 0.95, 0.95, -0.35, IndoorPlants.OVAL, Color(0.42, 0.60, 0.30, P), Color(0, 0, 0, 0), 0.35, true)


## Heads of cabbage (0) and lettuce (1).
func _veg_head(r: float, _h: float, k: float, c: Color, _it: Dictionary) -> void:
	_round(0, r * 0.10, 0, r * 0.84, c.lightened(0.16), 0.98, 9)
	for ring in 2:
		var n := 5 + ring
		for q in n:
			var a := TAU * (q + ring * 0.5) / n
			IndoorPlants.leaf(self, Vector3(cos(a) * r * 0.20, r * 0.04 + ring * 0.004, sin(a) * r * 0.20), a, r * (2.15 - ring * 0.25), r * (1.25 if k == 0.0 else 1.05), 0.18 + 0.12 * ring, -1.9 + 0.75 * ring + (0.35 if k == 1.0 else 0.0), IndoorPlants.OVAL,
				c.darkened(0.06 + 0.10 * ring), Color(c.lightened(0.14)) if k == 1.0 else Color(0, 0, 0, 0), 0.25)
	turned(0, 0, [Vector2(r * 0.20, 0), Vector2(r * 0.26, r * 0.12)], 7, Color(0.86, 0.88, 0.70, P))


## A bunch of spinach (0) or kale (1), lying.
func _veg_leaves(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	var pale := Color(0.62, 0.72, 0.42, P)
	for q in 11:
		var a := (q - 5) * 0.13 + rng.randf_range(-0.05, 0.05)
		var d := Vector3(cos(a), 0, sin(a))
		var y := 0.012 + (q % 3) * 0.013
		var from := Vector3(-h * 0.5, y, (q - 5) * 0.0035)
		rod(from, from + d * h * 0.42, 0.003, pale, 4)
		IndoorPlants.leaf(self, from + d * h * 0.40, a, h * rng.randf_range(0.55, 0.68), r * (0.75 if k == 0.0 else 0.95), 0.14 + 0.16 * (q % 3), 0.45, IndoorPlants.OVAL, c.lightened(0.05 * (q % 3)), Color(c.lightened(0.20)) if k == 1.0 else Color(0, 0, 0, 0), 0.4)
	_lying([Vector2(-h * 0.36, 0.024), Vector2(-h * 0.36 + 0.010, 0.024)], 9, Color(0.76, 0.16, 0.14, P), 0.024)


func _veg_celery(r: float, h: float, _k: float, c: Color, _it: Dictionary) -> void:
	for q in 7:
		var a := TAU * q / 7.0
		var d := Vector2(cos(a), sin(a)) * r * (0.62 if q > 0 else 0.0)
		var from := Vector3(-h * 0.5, r + d.x, d.y)
		var to := Vector3(h * 0.26, r + d.x * 1.5, d.y * 1.6)
		rod(from, to, r * 0.36, c.lightened(0.07 * (q % 3)), 6)
		for t in 3:
			IndoorPlants.leaf(self, to, (t - 1) * 0.6 + d.y * 6.0, h * 0.22, r * 0.75, 0.3 + d.x * 9.0, 0.6, IndoorPlants.OVAL, LEAF, Color(0, 0, 0, 0), 0.35, true)
	_lying([Vector2(-h * 0.52, r * 0.70), Vector2(-h * 0.44, r * 1.02), Vector2(-h * 0.36, r * 0.98)], 9, Color(0.86, 0.90, 0.70, P), r)


## A leek (0), or a bunch of green onions (how many).
func _veg_leek(l: float, r: float, k: float, c: Color, _it: Dictionary) -> void:
	var n := maxi(int(k), 1)
	var white := Color(0.94, 0.94, 0.86, P)
	for q in n:
		var z := (q - (n - 1) * 0.5) * r * 2.1
		var y := r * (1.25 + 1.6 * (q % 2)) if n > 1 else r * 1.25
		_lying([Vector2(-l, 0), Vector2(-l * 0.97, r * 0.9), Vector2(-l * 0.90, r * 1.22), Vector2(-l * 0.80, r), Vector2(-l * 0.2, r)], 7, white, y, Vector3(0, 0, z))
		_lying([Vector2(-l * 0.2, r), Vector2(l * 0.15, r * 1.02)], 7, white.lerp(c, 0.5), y, Vector3(0, 0, z))
		_lying([Vector2(l * 0.15, r * 1.02), Vector2(l * 0.35, r * 0.9)], 7, c, y, Vector3(0, 0, z))
		for t in (5 if n == 1 else 2):
			IndoorPlants.leaf(self, Vector3(l * 0.30, y, z), (t - (2.0 if n == 1 else 0.5)) * 0.22, l * rng.randf_range(0.65, 0.85), r * 2.0, 0.12 * (t % 3), 0.3, IndoorPlants.STRAP, c, Color(0, 0, 0, 0), 0.4, true)
	if n > 1:
		_lying([Vector2(-l * 0.1, r * n * 0.62), Vector2(-l * 0.1 + 0.008, r * n * 0.62)], 9, Color(0.24, 0.40, 0.72, P), r * 2.1, Vector3.ZERO, 0.0, 0.55)


## Brussels sprouts in a net.
func _veg_net(r: float, h: float, _k: float, c: Color, _it: Dictionary) -> void:
	for q in 26:
		var layer_ := q / 10
		var a := q * 2.4
		var d := sqrt(((q % 10) + 0.4) / 10.0) * (0.066 - layer_ * 0.014)
		_round(cos(a) * d, layer_ * r * 1.5, sin(a) * d, r * rng.randf_range(0.9, 1.1), c.lightened(0.07 * (q % 3)), 1.0, 6)
	turned(0, 0, [Vector2(0.020, h * 0.86), Vector2(0.006, h * 0.98), Vector2(0.016, h * 1.10)], 7, Color(0.80, 0.16, 0.14, P))
	for q in 8:
		var a := TAU * q / 8.0
		bar([Vector3(cos(a) * 0.080, 0.002, sin(a) * 0.080), Vector3(cos(a) * 0.080, h * 0.36, sin(a) * 0.080), Vector3(cos(a) * 0.050, h * 0.74, sin(a) * 0.050), Vector3(cos(a) * 0.008, h * 0.96, sin(a) * 0.008)], 0.0012, Color(0.86, 0.22, 0.18, P), 4)


func _veg_butternut(l: float, r: float, _k: float, c: Color, _it: Dictionary) -> void:
	_lying([Vector2(-l, r * 0.30), Vector2(-l * 0.95, r * 0.58), Vector2(-l * 0.2, r * 0.62), Vector2(l * 0.15, r * 0.80), Vector2(l * 0.55, r), Vector2(l * 0.88, r * 0.74), Vector2(l, 0)], 10, c)
	_lying([Vector2(-l * 1.14, r * 0.13), Vector2(-l * 0.98, r * 0.20)], 6, STALK, r)


## Something ribbed: acorn squash (0), pumpkins (1).
func _veg_acorn(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	var n := 8 if k == 0.0 else 9
	for q in n:
		var a := TAU * q / n
		turned(cos(a) * r * 0.50, sin(a) * r * 0.50, [Vector2(r * 0.10, h * 0.04), Vector2(r * 0.38, h * 0.12), Vector2(r * 0.52, h * 0.52), Vector2(r * 0.40, h * 0.84), Vector2(0, h * (0.93 if k == 0.0 else 0.90))], 7, c.lightened(0.05 * (q % 2)))
	if k == 0.0 and rng.randf() < 0.6:
		_round(r * 0.72, h * 0.30, r * 0.35, r * 0.30, Color(0.86, 0.50, 0.14, P), 1.0, 7)
	turned(0, 0, [Vector2(r * 0.17, h * 0.80), Vector2(r * 0.10, h * 0.98), Vector2(r * 0.13, h * 1.12), Vector2(0, h * 1.12)], 6, Color(0.44, 0.46, 0.24, P) if k == 1.0 else STALK)


## An open box full of small ones. h: how high. k: 0 berries, 1 cherries with stalks, 2 strawberries with leaves.
func _veg_box(r: float, h: float, k: float, c: Color, _it: Dictionary) -> void:
	var w := 0.052 + h * 0.40
	var crate := Color(0.86, 0.90, 0.88, P) if c.b > 0.15 and c.r < 0.7 else Color(0.36, 0.58, 0.34, P)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * turn), Vector3.ZERO), func():
			box(-w, w, 0, h * 0.72, w - 0.0025, w, crate)
			box(-w * 1.03, w * 1.03, h * 0.66, h * 0.76, w - 0.004, w * 1.03, crate.lightened(0.15)))
	flat(-w + 0.003, w - 0.003, -w + 0.003, w - 0.003, h * 0.55, c.darkened(0.45))
	var n := clampi(roundi(w / r / 1.02), 2, 7)
	for q in n * n:
		var x := (q % n - (n - 1) * 0.5) * (2.0 * w - r * 2.2) / maxf(n - 1, 1) + rng.randf_range(-r, r) * 0.2
		var z := (q / n - (n - 1) * 0.5) * (2.0 * w - r * 2.2) / maxf(n - 1, 1) + rng.randf_range(-r, r) * 0.2
		var y := h * 0.62 - r * 0.9 + rng.randf_range(0.0, r * 0.9)
		var shade_ := Color(c.lightened(rng.randf_range(0.0, 0.14)), P)
		if k == 2.0:
			turned(x, z, [Vector2(0, y), Vector2(r * 0.72, y + r * 0.7), Vector2(r * 0.92, y + r * 1.35), Vector2(r * 0.4, y + r * 1.9), Vector2(0, y + r * 1.85)], 6, shade_)
			_tuft(Vector3(x, y + r * 1.85, z), 4, r * 0.7, r * 0.35, 0.1, LEAF, 0.6)
		elif c.r > 0.85 and c.g > 0.75:                  # mushrooms: caps on stems
			turned(x, z, [Vector2(r * 0.36, y), Vector2(r * 0.34, y + r * 0.8)], 6, c.lightened(0.3))
			turned(x, z, [Vector2(r * 0.5, y + r * 0.78), Vector2(r, y + r * 0.86), Vector2(r * 0.84, y + r * 1.5), Vector2(0, y + r * 1.82)], 8, shade_)
		else:
			_round(x, y, z, r, shade_, 1.0, 6 if r < 0.012 else 7)
			if k == 1.0 and q % 2 == 0:
				rod(Vector3(x, y + r * 1.9, z), Vector3(x + rng.randf_range(-0.01, 0.01), y + r * 4.2, z + rng.randf_range(-0.01, 0.01)), 0.0009, LEAF, 4)


func _veg_grapes(r: float, _h: float, _k: float, c: Color, it: Dictionary) -> void:
	if int(it.get("v", 0)) % 2 == 1:
		c = Color(0.62, 0.72, 0.32, P)
	var n := 0
	for row in 9:
		var wide_: int = [2, 4, 5, 6, 5, 5, 4, 3, 1][row]
		for q in wide_:
			var x := (row - 4) * r * 1.65
			var z := (q - (wide_ - 1) * 0.5) * r * 1.55 + rng.randf_range(-0.2, 0.2) * r
			var top := sqrt(maxf(1.0 - pow(absf(z) / (r * 5.0), 2.0), 0.0))
			_round(x, 0.0, z, r, Color(c.lightened(rng.randf_range(0.0, 0.14)), P), 1.0, 6)
			if absf(z) < r * 3.2 and row > 0 and row < 8:
				_round(x + r * 0.8, r * 1.35 * top, z + r * 0.3, r, Color(c.lightened(rng.randf_range(0.0, 0.18)), P), 1.0, 6)
			n += 1
	bar([Vector3(-r * 4.2, r * 1.2, 0), Vector3(-r * 8.0, r * 1.6, 0), Vector3(-r * 9.0, r * 1.3, r * 1.6)], 0.0026, STALK, 5)


func _veg_bananas(l: float, r: float, _k: float, c: Color, it: Dictionary) -> void:
	var n := Foods.portions(it) + (1 if not it.has("left") else 0)
	for q in n:
		var side_ := (q - (n - 1) * 0.5)
		var pts := []
		for t in 7:
			var a := -0.95 + 1.9 * t / 6.0
			pts.append(Vector3(sin(a) * l, 0.0, 0.0) + Vector3(0, r + 0.010 + (1.0 - cos(a)) * l * 0.75, side_ * r * 1.75 * (0.35 + 0.65 * minf(t / 3.0, 1.0))))
		for t in 6:
			var thick: float = r * [0.62, 0.95, 1.0, 1.0, 0.92, 0.66][t]
			rod(pts[t], pts[t + 1] + (pts[t + 1] - pts[t]).normalized() * r * 0.22, thick, c.darkened(0.03 * (q % 2)), 6)
		rod(pts[6], pts[6] + (pts[6] - pts[5]).normalized() * 0.010, r * 0.30, Color(0.20, 0.14, 0.08, P), 5)
		rod(pts[0], Vector3(-l * 1.02, l * 0.62, side_ * r * 0.4), r * 0.42, Color(0.62, 0.60, 0.22, P), 5)
	_lying([Vector2(-l * 1.08, r * 0.7), Vector2(-l * 0.96, r * 0.8)], 6, Color(0.40, 0.32, 0.14, P), l * 0.62)


## An ear of corn, half out of its husk.
func _veg_corn(l: float, r: float, _k: float, c: Color, _it: Dictionary) -> void:
	_lying([Vector2(-l * 0.8, r * 0.7), Vector2(-l * 0.3, r), Vector2(l * 0.35, r * 0.94), Vector2(l * 0.85, r * 0.5), Vector2(l, 0)], 10, c)
	for q in 9:                                          # rows of kernels
		var x := -l * 0.12 + q * l * 0.105
		var w := r * (1.012 - maxf(q - 4.0, 0.0) * 0.07)
		_lying([Vector2(x, w), Vector2(x + l * 0.018, w)], 10, c.darkened(0.16), r)
	for q in 6:
		var a := TAU * q / 6.0
		var d := Vector3(0, sin(a), cos(a))
		var from := Vector3(-l * 0.96, r, 0) + d * r * 0.35
		var mid := Vector3(-l * 0.35, r, 0) + d * r * 1.10
		var to := Vector3(l * (0.15 + 0.2 * (q % 2)), r, 0) + d * r * (1.25 if q % 2 else 1.6)
		var w := Vector3(0, cos(a), -sin(a)) * r * 0.62
		if to.y < 0.003:
			to.y = 0.003
		var husk := Color(0.56, 0.70, 0.32, P).lightened(0.08 * (q % 2))
		for out: float in [1.0, -1.0]:
			_four(from - w * 0.4, from + w * 0.4, mid + w, mid - w, d * out, husk)
			_four(mid - w, mid + w, to + w * 0.12, to - w * 0.12, d * out, husk.lightened(0.06))
	_lying([Vector2(-l * 1.12, r * 0.30), Vector2(-l * 0.90, r * 0.42)], 7, Color(0.72, 0.78, 0.50, P), r)


## Watermelons (0) with stripes, cantaloupes (1) with a net.
func _veg_melon(l: float, r: float, k: float, c: Color, _it: Dictionary) -> void:
	var out := []
	for q in 9:
		var a := -PI * 0.5 + PI * q / 8.0
		out.append(Vector2(sin(a) * l, maxf(cos(a), 0.0) * r))
	_lying(out, 16 if k == 0.0 else 12, c)
	if k == 0.0:
		for s in 8:
			var a := TAU * (s + 0.5) / 8.0
			for q in 7:
				var p: Vector2 = out[q + (1 if q < 7 else 0)]
				var o: Vector2 = out[q + 2] if q + 2 < 9 else out[8]
				if q == 6:
					continue
				var off := (0.05 if q % 2 else -0.05)
				var d0 := Vector3(0, sin(a - off), cos(a - off))
				var d1 := Vector3(0, sin(a + off), cos(a + off))
				var w0 := Vector3(0, cos(a), -sin(a)) * p.y * 0.13
				var w1 := Vector3(0, cos(a), -sin(a)) * o.y * 0.13
				var m0 := Vector3(p.x, r, 0) + d0 * p.y * 1.012
				var m1 := Vector3(o.x, r, 0) + d1 * o.y * 1.012
				var way := (Vector3(0, sin(a), cos(a)) + Vector3(p.x + o.x, 0, 0) * 1.2 / l * 0.5).normalized()
				_four(m0 - w0, m0 + w0, m1 + w1, m1 - w1, way, Color(0.10, 0.24, 0.10, P))
	else:
		for s in 6:
			_lying([Vector2(lerpf(-0.75, 0.70, s / 5.0) * l, sqrt(1.0 - pow(lerpf(-0.75, 0.70, s / 5.0), 2.0)) * r * 1.012), Vector2(lerpf(-0.75, 0.70, s / 5.0) * l + 0.003, sqrt(1.0 - pow(lerpf(-0.75, 0.70, s / 5.0), 2.0)) * r * 1.012)], 12, c.lightened(0.24), r)
	rod(Vector3(-l * 0.98, r, 0), Vector3(-l * 1.10, r * 1.05, 0.004), 0.004, STALK, 5)


func _veg_pineapple(r: float, h: float, _k: float, c: Color, _it: Dictionary) -> void:
	turned(0, 0, [Vector2(r * 0.62, 0), Vector2(r * 0.94, h * 0.14), Vector2(r, h * 0.45), Vector2(r * 0.90, h * 0.80), Vector2(r * 0.50, h), Vector2(0, h)], 11, c)
	for row in 6:                                        # the eyes, each a small point
		for q in 9:
			var a := TAU * (q + 0.5 * (row % 2)) / 9.0
			var y := h * (0.12 + row * 0.148)
			var e: float = r * [0.92, 0.98, 1.0, 0.99, 0.94, 0.82][row]
			var d := Vector3(cos(a), 0, sin(a))
			turned(d.x * e * 0.96, d.z * e * 0.96, [Vector2(0.0, y - 0.008), Vector2(0.0085, y), Vector2(0.0, y + 0.008)], 4, c.darkened(0.30) if (q + row) % 2 else c.darkened(0.16))
	for ring in 3:
		_tuft(Vector3(0, h * 0.98, 0), 7 - ring, h * (0.55 + 0.20 * ring), r * 0.42, 0.75 + 0.30 * ring, Color(0.30, 0.48, 0.28, P), 0.35 - 0.1 * ring, IndoorPlants.SWORD)
