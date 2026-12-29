class_name ItemMaker
extends MilitaryMaker
## Models of items that are not part of any furniture: what comes out of rows on shelves, tools, parts of cars. "look" in ItemKinds and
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
	"brown": [Color(0.40, 0.26, 0.15), Color(0.34, 0.21, 0.12)], "gold": [Color(0.80, 0.62, 0.24)], "pink": [Color(0.86, 0.48, 0.58)], "rust": [Color(0.36, 0.20, 0.12)],
	"meat": [Color(0.62, 0.18, 0.15), Color(0.70, 0.28, 0.24), Color(0.80, 0.52, 0.44)], "veg": [Color(0.26, 0.46, 0.18), Color(0.80, 0.22, 0.12), Color(0.88, 0.52, 0.14), Color(0.84, 0.74, 0.24), Color(0.40, 0.56, 0.22)],
	"bread": [Color(0.72, 0.50, 0.26), Color(0.62, 0.40, 0.20), Color(0.80, 0.62, 0.36)], "glass": [Color(0.30, 0.42, 0.34), Color(0.42, 0.26, 0.12), Color(0.60, 0.66, 0.66)],
}


static func model(it: Dictionary) -> FurnitureKit.Buf:
	var m := ItemMaker.new()
	m.rng.seed = hash([it.id, it.get("v", 0)])
	m._l = {"body": Color.WHITE, "front": Color.WHITE, "top": Color.WHITE, "metal": St.NICKEL, "cloth": Color.WHITE, "style": ""}
	var look: Array = Items.info(it.id).get("look", ["box", 0.20, 0.14, 0.14, "card"])
	m.call("_look_" + String(look[0]), look, it)
	m._b = m.main
	var first := m.main.v.size()
	m.main.v.append_array(m.fine.v)
	m.main.n.append_array(m.fine.n)
	m.main.c.append_array(m.fine.c)
	m.main.uv.append_array(m.fine.uv)
	for q in m.fine.idx:
		m.main.idx.append(q + first)
	return m.main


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


## A short wooden handle with an axe head, lying on its side.
func _look_hatchet(l: Array, _it: Dictionary) -> void:
	var w: float = l[1] * 0.5
	rod(Vector3(-w, 0.014, 0), Vector3(w, 0.014, 0), 0.013, Color(0.52, 0.36, 0.20, K.PLASTIC / 255.0), 6)
	box(w - 0.075, w - 0.02, 0.0, 0.028, -0.035, 0.020, St.NICKEL)
	box(w - 0.068, w - 0.027, 0.008, 0.020, 0.020, 0.095, St.NICKEL)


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
