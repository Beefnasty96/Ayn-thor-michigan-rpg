class_name StadiumMaker
extends JusticeMaker
## Builds the designs of FurnitureStadium. Knows everything the makers before it do. The look has the team's colours
## ("back", "ink") and what they play ("sport").

const RINK_WOOD := Color(0.70, 0.54, 0.36, K.MAPLE / 255.0)
const RUBBER_ := Color(0.16, 0.16, 0.17, K.PEBBLED / 255.0)
const TROPHY_GOLD := Color(0.88, 0.68, 0.24, K.HAMMERED / 255.0)
const TROPHY_SILVER := Color(0.82, 0.84, 0.86, K.HAMMERED / 255.0)
const FURS := [Color(0.76, 0.47, 0.22), Color(0.47, 0.32, 0.22), Color(0.55, 0.56, 0.58), Color(0.86, 0.80, 0.66), Color(0.88, 0.62, 0.20), Color(0.30, 0.42, 0.62), Color(0.40, 0.55, 0.28)]
const SEGMENTS := [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]


func _sport() -> String:
	return _l.get("sport", "football")


## A number of square strokes, its middle at x, y.
func _digits(no: int, x: float, y: float, z: float, h: float, col: Color) -> void:
	var s := str(no)
	var w := h * 0.52
	var t := h * 0.15
	for q in s.length():
		var c := x + (q - (s.length() - 1) * 0.5) * (w + t * 1.1)
		var bits: int = SEGMENTS[int(s[q])]
		var r := [[c - w * 0.5, c + w * 0.5, y + h * 0.5 - t, y + h * 0.5], [c + w * 0.5 - t, c + w * 0.5, y, y + h * 0.5], [c + w * 0.5 - t, c + w * 0.5, y - h * 0.5, y], [c - w * 0.5, c + w * 0.5, y - h * 0.5, y - h * 0.5 + t],
			[c - w * 0.5, c - w * 0.5 + t, y - h * 0.5, y], [c - w * 0.5, c - w * 0.5 + t, y, y + h * 0.5], [c - w * 0.5, c + w * 0.5, y - t * 0.5, y + t * 0.5]]
		for b in 7:
			if bits & (1 << b):
				front(r[b][0], r[b][1], r[b][2], r[b][3], z, col)


## A jersey seen from the back, hanging: its middle at x, its shoulders at y.
func _jersey(x: float, y: float, z: float, no: int, body: Color, ink: Color) -> void:
	thing("jersey")
	var c := _tone(body, K.CLOTH)
	var i := _tone(ink, K.CLOTH)
	box(x - 0.23, x + 0.23, y - 0.66, y - 0.04, z - 0.035, z + 0.035, c, ALL & ~TOP)
	for s: float in [-1.0, 1.0]:
		quad(Vector3(x + s * 0.23, y - 0.30, z + 0.02), Vector3(x + s * 0.36, y - 0.36, z), Vector3(x + s * 0.30, y - 0.08, z), Vector3(x + s * 0.12, y, z + 0.02), Vector3.BACK, c, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0, 0.3))
		quad(Vector3(x + s * 0.245, y - 0.31, z + 0.022), Vector3(x + s * 0.36, y - 0.36, z + 0.002), Vector3(x + s * 0.35, y - 0.30, z + 0.002), Vector3(x + s * 0.24, y - 0.25, z + 0.022), Vector3.BACK, i, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
	quad(Vector3(x - 0.23, y - 0.04, z + 0.035), Vector3(x + 0.23, y - 0.04, z + 0.035), Vector3(x + 0.10, y + 0.02, z), Vector3(x - 0.10, y + 0.02, z), Vector3(0, 0.5, 0.8), c, Vector2.ZERO, Vector2(0.4, 0), Vector2(0.3, 0.1), Vector2(0.1, 0.1))
	front(x - 0.23, x + 0.23, y - 0.64, y - 0.58, z + 0.037, i)
	detail(true)
	_digits(no, x, y - 0.34, z + 0.038, 0.28, i)
	front(x - 0.14, x + 0.14, y - 0.145, y - 0.105, z + 0.038, i)
	detail(false)
	done()


func _headgear(p: Vector3, col: Color, stripe: Color, cage := true) -> void:
	thing("sports_helmet")
	turned(p.x, p.z, [Vector2(0.115, p.y), Vector2(0.135, p.y + 0.09), Vector2(0.12, p.y + 0.18), Vector2(0.07, p.y + 0.24), Vector2(0.0, p.y + 0.255)], 9, _tone(col, K.ENAMEL))
	box(p.x - 0.018, p.x + 0.018, p.y + 0.10, p.y + 0.262, p.z - 0.12, p.z + 0.125, _tone(stripe, K.ENAMEL), FRONT | TOP | LEFT | RIGHT)
	if cage:
		detail(true)
		for y: float in [0.02, 0.07]:
			bar([Vector3(p.x - 0.10, p.y + y, p.z + 0.08), Vector3(p.x, p.y + y - 0.01, p.z + 0.19), Vector3(p.x + 0.10, p.y + y, p.z + 0.08)], 0.008, STEEL, 4)
		detail(false)
	done()


## The ball they play with.
func _game_ball(p: Vector3, r := 0.12) -> void:
	thing({"football": "football", "basketball": "basketball", "baseball": "baseball", "softball": "baseball", "hockey": "hockey_puck"}.get(_sport(), "soccer_ball"))
	match _sport():
		"football":
			var c := _tone(Color(0.46, 0.25, 0.13), K.LEATHER)
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), p), func(): turned(0, 0, [Vector2(0.0, -r * 1.35), Vector2(r * 0.5, -r * 0.85), Vector2(r * 0.8, 0.0), Vector2(r * 0.5, r * 0.85), Vector2(0.0, r * 1.35)], 8, c))
		"basketball":
			_ball(p, r, _tone(Color(0.83, 0.40, 0.14), K.PEBBLED))
		"baseball", "softball":
			_ball(p, r * 0.5, _tone(Color(0.93, 0.92, 0.88), K.LEATHER))
		"hockey":
			box(p.x - 0.04, p.x + 0.04, p.y - r, p.y - r + 0.05, p.z - 0.04, p.z + 0.04, RUBBER_)
		_:
			_ball(p, r * 0.9, _tone(Color(0.93, 0.93, 0.92), K.LEATHER))
	done()


# ------------------------------------------------------------------ those who play

func _st_stalls() -> void:
	var n := 3
	var w := _w / n
	var wood := RINK_WOOD
	box(0, _w, 0, 0.10, 0.03, _dp - 0.06, BLACK, SIDES)
	box(0, _w, 0.10, 0.44, 0.0, _dp, wood, ALL & ~BACK)
	box(0, _w, 0.44, _h - 0.03, 0.0, 0.03, wood, FRONT)
	box(0, _w, 1.78, 1.81, 0.03, _dp - 0.14, wood)
	box(0, _w, _h - 0.03, _h, 0.0, _dp - 0.10, wood)
	box(0, _w, _h - 0.16, _h - 0.03, _dp - 0.13, _dp - 0.10, _back(), FRONT)
	for q in n + 1:
		var x := clampf(q * w, 0.0, _w - 0.03)
		box(x, x + 0.03, 0.44, _h - 0.03, 0.0, _dp - 0.10, wood, SIDES)
	for q in n:
		var x := (q + 0.5) * w
		var no := 1 + rng.randi() % 98
		box(x - w * 0.42, x + w * 0.42, 0.44, 0.49, 0.06, _dp - 0.02, _back(K.LEATHER), FRONT | TOP | LEFT | RIGHT)
		detail(true)
		front(x - 0.16, x + 0.16, _h - 0.135, _h - 0.055, _dp - 0.098, _ink())
		_digits(no, x, _h - 0.095, _dp - 0.096, 0.055, _back())
		detail(false)
		if rng.randf() < 0.75:
			rod(Vector3(x - w * 0.45, 1.66, 0.30), Vector3(x + w * 0.45, 1.66, 0.30), 0.012, STEEL, 5)
			_jersey(x, 1.60, 0.30, no, _l.get("back", Color.NAVY_BLUE), _l.get("ink", Color.WHITE))
		if rng.randf() < 0.7:
			if _sport() in ["football", "hockey", "lacrosse", "baseball", "softball"]:
				_headgear(Vector3(x - 0.14, 1.81, 0.32), _l.get("back", Color.NAVY_BLUE), _l.get("ink", Color.WHITE), _sport() != "baseball")
			else:
				_game_ball(Vector3(x - 0.14, 1.93, 0.30))
		for s: float in [-0.08, 0.08]:
			if rng.randf() < 0.8:                  # shoes under the seat's edge
				soft(x + s - 0.05, x + s + 0.05, 0.0, 0.09, _dp - 0.02, _dp + 0.24, 0.03, _tone(Color(0.90, 0.90, 0.90) if no % 2 else Color(0.14, 0.14, 0.15), K.LEATHER))
		if rng.randf() < 0.4:
			soft(x + 0.05, x + 0.33, 0.49, 0.72, 0.15, 0.48, 0.07, _back(K.CLOTH))


func _st_bench() -> void:
	box(0, _w, _h - 0.05, _h, 0, _dp, RINK_WOOD)
	for x: float in [0.18, _w - 0.24]:
		box(x, x + 0.06, 0.02, _h - 0.05, _dp * 0.5 - 0.03, _dp * 0.5 + 0.03, DARK_STEEL, SIDES)
		box(x - 0.02, x + 0.08, 0.0, 0.02, 0.05, _dp - 0.05, DARK_STEEL)
	if rng.randf() < 0.5:
		var x := rng.randf_range(0.2, _w - 0.6)
		soft(x, x + 0.36, _h, _h + 0.05, 0.05, 0.32, 0.02, _tone(Color(0.94, 0.94, 0.93), K.CLOTH))


## Xs, Os and arrows. Nobody has ever understood them.
func _st_playboard() -> void:
	box(0, _w, 0, _h, 0, 0.03, _tone(Color(0.70, 0.71, 0.72), K.BRUSHED))
	front(0.04, _w - 0.04, 0.04, _h - 0.04, 0.032, _tone(Color(0.93, 0.94, 0.94), K.ENAMEL))
	box(0.2, _w - 0.2, -0.02, 0.0, 0.0, 0.05, _tone(Color(0.70, 0.71, 0.72), K.BRUSHED))
	detail(true)
	var red := _tone(Color(0.80, 0.12, 0.10), K.ENAMEL)
	var blue := _tone(Color(0.10, 0.24, 0.62), K.ENAMEL)
	var stroke := func(a: Vector2, b: Vector2, col: Color) -> void:
		var n := (b - a).normalized().orthogonal() * 0.009
		quad(Vector3(a.x - n.x, a.y - n.y, 0.034), Vector3(b.x - n.x, b.y - n.y, 0.034), Vector3(b.x + n.x, b.y + n.y, 0.034), Vector3(a.x + n.x, a.y + n.y, 0.034), Vector3.BACK, col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.02), Vector2(0, 0.02))
	stroke.call(Vector2(0.12, _h * 0.5), Vector2(_w - 0.12, _h * 0.5), _tone(Color(0.35, 0.36, 0.38), K.ENAMEL))
	for q in 6:
		var c := Vector2(0.28 + q * (_w - 0.56) / 5.0, _h * 0.40 - 0.10 * float(q % 2))
		for k in 6:
			var g := TAU * k / 6.0
			stroke.call(c + Vector2(cos(g), sin(g)) * 0.045, c + Vector2(cos(g + TAU / 6.0), sin(g + TAU / 6.0)) * 0.045, blue)
		var x := Vector2(0.24 + q * (_w - 0.50) / 5.0, _h * 0.60 + 0.12 * float((q + 1) % 2))
		stroke.call(x - Vector2(0.04, 0.04), x + Vector2(0.04, 0.04), red)
		stroke.call(x - Vector2(0.04, -0.04), x + Vector2(0.04, -0.04), red)
		if q % 2 == 0:
			var a := c + Vector2(0, 0.06)
			var b := a + Vector2(rng.randf_range(-0.12, 0.12), 0.22)
			var e := b + Vector2(rng.randf_range(-0.25, 0.25), 0.16)
			stroke.call(a, b, blue)
			stroke.call(b, e, blue)
			var d := (e - b).normalized()
			stroke.call(e, e - d.rotated(0.5) * 0.06, blue)
			stroke.call(e, e - d.rotated(-0.5) * 0.06, blue)
	detail(false)


func _st_cooler() -> void:
	box(0.02, _w - 0.02, 0.10, 0.62, 0.02, _dp - 0.02, STEEL, SIDES)
	box(0, _w, 0.62, 0.65, 0, _dp, STEEL)
	for x: float in [0.08, _w - 0.08]:
		for z: float in [0.08, _dp - 0.08]:
			rod(Vector3(x - 0.02, 0.05, z), Vector3(x + 0.02, 0.05, z), 0.05, BLACK, 8)
	var orange := _tone(Color(0.95, 0.46, 0.08), K.PLASTIC)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.19, 0.65), Vector2(0.215, 0.72), Vector2(0.215, 1.10), Vector2(0.20, 1.13)], 14, orange)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.225, 1.12), Vector2(0.225, 1.19), Vector2(0.10, _h - 0.02), Vector2(0.0, _h - 0.02)], 14, _tone(Color(0.95, 0.95, 0.93), K.PLASTIC))
	box(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.70, 0.76, _dp * 0.5 + 0.20, _dp * 0.5 + 0.27, _tone(Color(0.95, 0.95, 0.93), K.PLASTIC))
	detail(true)
	front(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.84, 1.02, _dp * 0.5 + 0.217, _tone(Color(0.10, 0.42, 0.20), K.ENAMEL))
	for q in 4:
		turned(0.09, 0.10, [Vector2(0.03, 0.65 + q * 0.03), Vector2(0.04, 0.72 + q * 0.03)], 7, _tone(Color(0.12, 0.45, 0.22), K.ENAMEL))
	detail(false)


func _st_table() -> void:
	box(0.06, _w - 0.06, 0.06, _h - 0.12, 0.06, _dp - 0.06, RINK_WOOD, SIDES)
	soft(0, _w, _h - 0.12, _h, 0, _dp, 0.03, _back(K.LEATHER))
	detail(true)
	front(_w * 0.5 - 0.004, _w * 0.5 + 0.004, 0.10, _h - 0.16, _dp - 0.058, BLACK)
	for s: float in [-0.08, 0.08]:
		box(_w * 0.5 + s - 0.01, _w * 0.5 + s + 0.01, 0.36, 0.50, _dp - 0.06, _dp - 0.03, DARK_STEEL)
	for q in 3:
		turned(0.14 + q * 0.13, 0.14, [Vector2(0.0, _h), Vector2(0.05, _h), Vector2(0.05, _h + 0.045), Vector2(0.0, _h + 0.046)], 9, _tone(Color(0.94, 0.93, 0.90), K.CLOTH))
	detail(false)


func _st_icebath() -> void:
	soft(0, _w, 0.05, _h, 0, _dp, 0.05, STEEL)
	box(0.07, _w - 0.07, _h - 0.04, _h + 0.002, 0.07, _dp - 0.07, _tone(Color(0.52, 0.72, 0.80), K.ENAMEL), TOP)
	for q in 34:
		var x := rng.randf_range(0.10, _w - 0.18)
		var z := rng.randf_range(0.10, _dp - 0.18)
		var s := rng.randf_range(0.05, 0.09)
		box(x, x + s, _h - 0.02, _h + rng.randf_range(0.02, 0.05), z, z + s, _tone(Color(0.86, 0.94, 0.98), K.ENAMEL), ALL & ~BOTTOM)
	bar([Vector3(_w - 0.12, _h, 0.04), Vector3(_w - 0.12, _h + 0.24, 0.04), Vector3(_w - 0.12, _h + 0.24, 0.20)], 0.02, STEEL, 6)


func _st_ballrack() -> void:
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.02, _dp - 0.06]:
			box(x, x + 0.04, 0.06, _h, z, z + 0.04, DARK_STEEL, SIDES)
	for y: float in [0.24, 0.66, 1.08]:
		for z: float in [0.10, _dp - 0.10]:
			rod(Vector3(0.02, y, z), Vector3(_w - 0.02, y, z), 0.015, STEEL, 5)
		var n := 5 if _sport() != "football" else 4
		for q in n:
			if rng.randf() < 0.88:
				_game_ball(Vector3(0.18 + q * (_w - 0.36) / (n - 1), y + 0.10, _dp * 0.5))
	box(0, _w, _h - 0.05, _h, _dp - 0.05, _dp - 0.02, _back())


func _st_sticks() -> void:
	box(0, _w, 0, 0.12, 0, _dp, RINK_WOOD)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.12, 1.15, 0.08, 0.13, RINK_WOOD, SIDES)
	box(0, _w, 1.10, 1.17, 0.06, 0.15, RINK_WOOD)
	var bats: bool = _sport() in ["baseball", "softball"]
	for q in 9:
		var x := 0.12 + q * (_w - 0.24) / 8.0
		var tape := _tone(_l.get("ink", Color.WHITE), K.CLOTH)
		if bats:
			thing("baseball_bat")
			rod(Vector3(x, 0.14, 0.26), Vector3(x, 0.60, 0.21), 0.033, _tone([Color(0.76, 0.56, 0.34), Color(0.14, 0.14, 0.15), Color(0.50, 0.24, 0.14)][q % 3], K.MAPLE), 7)
			rod(Vector3(x, 0.60, 0.21), Vector3(x, 1.02, 0.17), 0.017, RINK_WOOD, 6)
			turned(x, 0.165, [Vector2(0.028, 1.02), Vector2(0.028, 1.045), Vector2(0.0, 1.05)], 7, RINK_WOOD)
			done()
		else:
			var c := _tone([Color(0.12, 0.12, 0.13), Color(0.74, 0.58, 0.38), Color(0.72, 0.12, 0.12)][q % 3], K.ENAMEL)
			thing("hockey_stick")
			box(x - 0.015, x + 0.015, 0.14, _h - 0.02, 0.17, 0.19, c, SIDES)
			box(x - 0.017, x + 0.017, _h - 0.18, _h, 0.168, 0.192, tape)
			quad(Vector3(x, 0.13, 0.18), Vector3(x + 0.02, 0.13, 0.42), Vector3(x + 0.02, 0.20, 0.42), Vector3(x, 0.24, 0.18), Vector3.RIGHT, tape if q % 2 else c, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
			quad(Vector3(x - 0.01, 0.13, 0.18), Vector3(x + 0.01, 0.13, 0.42), Vector3(x + 0.01, 0.20, 0.42), Vector3(x - 0.01, 0.24, 0.18), Vector3.LEFT, tape if q % 2 else c, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
			done()


func _st_skates() -> void:
	_cabinet(0, _w, 0.86, _dp, _tone(Color(0.62, 0.12, 0.12), K.HAMMERED), 2)
	box(0, _w, 0.86, 0.90, 0, _dp, STEEL)
	soft(0.12, 0.62, 0.90, 1.20, 0.10, 0.44, 0.03, _tone(Color(0.62, 0.12, 0.12), K.HAMMERED))
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.37, 1.02, 0.47)), func(): turned(0, 0, [Vector2(0.0, -0.02), Vector2(0.11, -0.02), Vector2(0.11, 0.02), Vector2(0.0, 0.021)], 14, _tone(Color(0.55, 0.52, 0.50), K.PEBBLED)))
	for x: float in [0.80, 1.02]:
		thing("ice_skates")
		soft(x - 0.05, x + 0.05, 0.96, 1.04, 0.16, 0.44, 0.03, _tone(Color(0.13, 0.13, 0.14), K.LEATHER))
		soft(x - 0.05, x + 0.05, 1.00, 1.22, 0.16, 0.28, 0.03, _tone(Color(0.13, 0.13, 0.14), K.LEATHER))
		box(x - 0.006, x + 0.006, 0.90, 0.95, 0.15, 0.46, STEEL)
		done()


func _st_gear() -> void:
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, STEEL, SIDES)
	var team: Color = _l.get("back", Color.NAVY_BLUE)
	var ink: Color = _l.get("ink", Color.WHITE)
	for q in 4:
		var y := 0.10 + q * 0.50
		box(0.0, _w, y, y + 0.025, 0, _dp, STEEL)
		if q == 3:
			for k in 4:
				thing("gear_bag")
				soft(0.08 + k * 0.42, 0.44 + k * 0.42, y + 0.025, y + 0.30, 0.08, _dp - 0.08, 0.06, _tone(team.lerp(Color(0.2, 0.2, 0.2), 0.3 * (k % 2)), K.CLOTH))
				done()
			continue
		var n := 5
		for k in n:
			if rng.randf() < 0.12:
				continue
			var x := 0.20 + k * (_w - 0.40) / (n - 1)
			match (q + int(_sport() in ["basketball", "soccer", "volleyball"]) * 3) % 5:
				0, 3:
					thing("sports_shoes")
					for s: float in [-0.05, 0.05]:      # shoes in pairs
						soft(x + s - 0.045, x + s + 0.045, y + 0.03, y + 0.13, 0.10, 0.40, 0.03, _tone(ink if k % 2 else team, K.LEATHER))
					done()
				1:
					_headgear(Vector3(x, y + 0.03, _dp * 0.5), team, ink, not _sport() in ["baseball", "softball"])
				2:
					thing("shoulder_pads")
					soft(x - 0.16, x + 0.16, y + 0.03, y + 0.24, 0.10, _dp - 0.08, 0.08, _tone(Color(0.90, 0.90, 0.88), K.PLASTIC))
					soft(x - 0.18, x - 0.04, y + 0.14, y + 0.28, 0.14, _dp - 0.12, 0.05, _tone(team, K.PLASTIC))
					soft(x + 0.04, x + 0.18, y + 0.14, y + 0.28, 0.14, _dp - 0.12, 0.05, _tone(team, K.PLASTIC))
					done()
				_:
					_game_ball(Vector3(x, y + 0.15, _dp * 0.5))


func _st_zamboni() -> void:
	var c := _back()
	var i := _ink()
	var w0 := 0.18
	var w1 := _w - 0.18
	# The tank for the snow in front, the driver high up behind it.
	for x: float in [w0 + 0.02, w1 - 0.30]:
		for z: float in [0.95, 3.05]:
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.14, 0.34, z)), func():
				turned(0, 0, [Vector2(0.0, -0.14), Vector2(0.34, -0.14), Vector2(0.34, 0.14), Vector2(0.0, 0.141)], 14, RUBBER_)
				turned(0, 0, [Vector2(0.0, -0.15), Vector2(0.17, -0.15), Vector2(0.17, 0.15), Vector2(0.0, 0.151)], 10, _tone(Color(0.90, 0.90, 0.89), K.ENAMEL)))
	soft(w0 + 0.05, w1 - 0.05, 0.42, 1.55, 1.70, _dp - 0.10, 0.07, c)
	quad(Vector3(w0 + 0.05, 1.50, 1.72), Vector3(w1 - 0.05, 1.50, 1.72), Vector3(w1 - 0.05, 1.98, 2.30), Vector3(w0 + 0.05, 1.98, 2.30), Vector3(0, 0.7, -0.7), c, Vector2.ZERO, Vector2(1.6, 0), Vector2(1.6, 0.7), Vector2(0, 0.7))
	box(w0 + 0.05, w1 - 0.05, 1.50, 1.98, 2.30, _dp - 0.35, c, FRONT | LEFT | RIGHT | TOP)
	soft(w0, w1, 0.40, 1.05, 0.62, 1.72, 0.06, i)
	box(w0 + 0.05, w1 - 0.05, 0.80, 0.94, _dp - 0.10, _dp - 0.085, i, FRONT)
	box(w0 + 0.045, w1 - 0.045, 1.18, 1.32, 1.80, _dp - 0.25, i, LEFT | RIGHT)
	# The seat, the wheel.
	soft(_w * 0.5 - 0.28, _w * 0.5 + 0.28, 1.05, 1.22, 0.72, 1.18, 0.05, BLACK)
	soft(_w * 0.5 - 0.28, _w * 0.5 + 0.28, 1.20, 1.75, 0.66, 0.78, 0.05, BLACK)
	rod(Vector3(_w * 0.5, 1.05, 1.62), Vector3(_w * 0.5, 1.52, 1.40), 0.025, DARK_STEEL, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(_w * 0.5, 1.53, 1.39)), func(): turned(0, 0, [Vector2(0.20, 0.0), Vector2(0.23, 0.02), Vector2(0.20, 0.04), Vector2(0.17, 0.02), Vector2(0.20, 0.0)], 14, BLACK))
	# What it is all about: the part that makes ice out of ice.
	box(0.0, _w, 0.12, 0.50, 0.10, 0.60, c)
	box(0.0, _w, 0.02, 0.12, 0.0, 0.62, RUBBER_, SIDES)
	box(0.02, _w - 0.02, 0.50, 0.53, 0.14, 0.56, STEEL)
	for x: float in [w0 + 0.12, w1 - 0.20]:
		rod(Vector3(x + 0.04, 0.55, 0.35), Vector3(x + 0.04, 0.85, 0.80), 0.04, STEEL, 6)
	for x: float in [w0 + 0.22, w1 - 0.38]:
		box(x, x + 0.16, 1.0, 1.12, _dp - 0.105, _dp - 0.08, YELLOW, FRONT | TOP | LEFT | RIGHT)
	detail(true)
	_digits(1, w1 - 0.35, 1.65, _dp - 0.345, 0.22, i)
	detail(false)
	bump(0, _w, 0, 0.6, 0.0, 0.66)
	bump(w0, w1, 0, 1.1, 0.6, 1.72)
	bump(w0, w1, 0, 1.98, 1.72, _dp - 0.1)


# ------------------------------------------------------------------ the mascot

## The big head of a costume: some animal, more or less.
func _mascot_head(p: Vector3, s: float, fur: Color, kind: int) -> void:
	inside(Transform3D(Basis().scaled(Vector3.ONE * s), p), func():
		var c := _tone(fur, K.KNIT)
		var pale := _tone(fur.lerp(Color(0.95, 0.92, 0.84), 0.65), K.KNIT)
		soft(-0.27, 0.27, 0.0, 0.50, -0.24, 0.22, 0.17, c)
		soft(-0.15, 0.15, 0.04, 0.22, 0.12, 0.34, 0.08, pale)
		soft(-0.05, 0.05, 0.17, 0.25, 0.29, 0.37, 0.03, BLACK)
		for x: float in [-1.0, 1.0]:
			match kind % 4:
				0:       # round ears
					soft(x * 0.22 - 0.09, x * 0.22 + 0.09, 0.42, 0.60, -0.06, 0.02, 0.06, c)
				1:       # pointed
					post(Vector3(x * 0.18, 0.44, -0.02), Vector2(0.09, 0.04), Vector3(x * 0.22, 0.68, -0.02), Vector2(0.01, 0.01), c)
				2:       # long
					soft(x * 0.13 - 0.05, x * 0.13 + 0.05, 0.44, 0.86, -0.05, 0.01, 0.04, c)
				3:       # horns
					bar([Vector3(x * 0.20, 0.42, 0), Vector3(x * 0.38, 0.50, 0.02), Vector3(x * 0.44, 0.66, 0.06)], 0.035, _tone(Color(0.90, 0.86, 0.74), K.PLASTIC), 6)
			soft(x * 0.11 - 0.07, x * 0.11 + 0.07, 0.27, 0.42, 0.17, 0.25, 0.05, _tone(Color(0.97, 0.97, 0.95), K.PLASTIC))
			box(x * 0.10 - 0.025, x * 0.10 + 0.025, 0.31, 0.38, 0.25, 0.257, BLACK, FRONT)
		box(-0.10, 0.10, 0.075, 0.09, 0.335, 0.345, _tone(Color(0.45, 0.10, 0.10), K.PLASTIC), FRONT)
		for x: float in [-0.03, 0.03]:
			box(x - 0.022, x + 0.022, 0.03, 0.075, 0.33, 0.345, _tone(Color(0.97, 0.97, 0.95), K.PLASTIC), FRONT | LEFT | RIGHT))


func _st_costume() -> void:
	var fur: Color = FURS[int(_l.get("fur", rng.randi())) % FURS.size()]
	var c := _tone(fur, K.KNIT)
	var x := _w * 0.5
	var z := _dp * 0.45
	turned(x, z, [Vector2(0.30, 0.0), Vector2(0.30, 0.03), Vector2(0.03, 0.05), Vector2(0.025, 1.4)], 10, DARK_STEEL)
	soft(x - 0.31, x + 0.31, 0.55, 1.42, z - 0.22, z + 0.24, 0.17, c)
	soft(x - 0.32, x + 0.32, 0.86, 1.40, z - 0.23, z + 0.25, 0.14, _back(K.CLOTH))
	detail(true)
	_digits(0, x, 1.12, z + 0.252, 0.26, _ink(K.CLOTH))
	detail(false)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(x + s * 0.30, 1.28, z), Vector3(x + s * 0.40, 0.98, z + 0.04), Vector3(x + s * 0.38, 0.72, z + 0.08)], 0.09, c, 7)
		_ball(Vector3(x + s * 0.38, 0.66, z + 0.09), 0.11, c)
		soft(x + s * 0.17 - 0.12, x + s * 0.17 + 0.12, 0.12, 0.62, z - 0.12, z + 0.12, 0.09, c)
		soft(x + s * 0.18 - 0.14, x + s * 0.18 + 0.14, 0.0, 0.16, z - 0.14, z + 0.34, 0.07, _tone(fur.darkened(0.25), K.KNIT))
	_mascot_head(Vector3(x, 1.36, z), 0.98, fur, int(_l.get("fur", rng.randi())))


func _st_heads() -> void:
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h, 0, _dp, RINK_WOOD, SIDES)
	for y: float in [0.12, 0.78, 1.44]:
		box(0.04, _w - 0.04, y, y + 0.03, 0, _dp, RINK_WOOD)
	for q in 5:
		_mascot_head(Vector3(0.38 + (q % 3) * 0.57 if q < 3 else 0.55 + (q - 3) * 0.8, 0.81 if q < 3 else 0.15, _dp * 0.42), 0.82, FURS[(q + rng.randi() % 3) % FURS.size()], q + rng.randi() % 2)
	box(0.10, 0.62, 1.47, 1.78, 0.06, 0.46, _tone(Color(0.72, 0.56, 0.38), K.CARDBOARD))
	soft(0.80, 1.30, 1.47, 1.66, 0.08, 0.44, 0.08, _back(K.KNIT))


# ------------------------------------------------------------------ glory

func _trophy(x: float, y: float, z: float, h: float, col: Color, handles := true) -> void:
	thing("trophy_cup")
	var r := h * 0.24
	box(x - r * 0.9, x + r * 0.9, y, y + h * 0.16, z - r * 0.9, z + r * 0.9, _tone(Color(0.26, 0.16, 0.10), K.WALNUT))
	turned(x, z, [Vector2(r * 0.6, y + h * 0.16), Vector2(r * 0.16, y + h * 0.26), Vector2(r * 0.16, y + h * 0.42), Vector2(r * 0.7, y + h * 0.56), Vector2(r, y + h * 0.80), Vector2(r * 1.05, y + h), Vector2(r * 0.8, y + h * 0.92)], 10, col)
	if handles:
		for s: float in [-1.0, 1.0]:
			bar([Vector3(x + s * r * 0.8, y + h * 0.62, z), Vector3(x + s * r * 1.7, y + h * 0.74, z), Vector3(x + s * r * 1.5, y + h * 0.92, z), Vector3(x + s * r, y + h * 0.92, z)], h * 0.022, col, 5)
	done()


func _st_trophies() -> void:
	var wood := _tone(Color(0.44, 0.29, 0.18), K.WALNUT)
	box(0, _w, 0, 0.42, 0, _dp, wood, ALL & ~BACK)
	box(0, _w, 0.42, _h, 0, 0.03, _back(K.VELVET), FRONT)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.42, _h - 0.10, 0, _dp, wood, SIDES)
	box(0, _w, _h - 0.10, _h, 0, _dp, wood)
	for y: float in [0.98, 1.50]:
		box(0.05, _w - 0.05, y, y + 0.015, 0.03, _dp - 0.03, CLEAR)
	for row in 3:
		var y: float = [0.42, 0.995, 1.515][row]
		for q in 4:
			var x := 0.25 + q * (_w - 0.50) / 3.0
			var h := 0.26 + 0.16 * rng.randf()
			match rng.randi() % 5:
				0, 1:
					_trophy(x, y, _dp * 0.5, h, TROPHY_GOLD if rng.randf() < 0.6 else TROPHY_SILVER)
				2:
					box(x - 0.06, x + 0.06, y, y + 0.08, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, wood)
					_game_ball(Vector3(x, y + 0.20, _dp * 0.5))
				3:
					box(x - 0.13, x + 0.13, y, y + 0.30, 0.06, 0.09, wood)
					front(x - 0.10, x + 0.10, y + 0.04, y + 0.26, 0.092, TROPHY_GOLD)
				_:
					pass                    # that year they lost
	detail(true)
	for x: float in [0.05, _w * 0.5 - 0.01]:
		box(x, x + 0.02, 0.44, _h - 0.10, _dp - 0.02, _dp, STEEL, SIDES)
	detail(false)


## One cup, and what hockey drinks out of it.
func _st_mug() -> void:
	var c := Vector2(_w, _dp) * 0.5
	box(0.06, _w - 0.06, 0, 0.72, 0.06, _dp - 0.06, _back(K.VELVET), ALL & ~BOTTOM)
	box(0.0, _w, 0.72, 0.76, 0.0, _dp, BLACK)
	turned(c.x, c.y, [Vector2(0.33, 0.76), Vector2(0.33, 0.96), Vector2(0.30, 0.98), Vector2(0.30, 1.12), Vector2(0.27, 1.14), Vector2(0.27, 1.26), Vector2(0.20, 1.29), Vector2(0.19, 1.42), Vector2(0.24, 1.46), Vector2(0.27, 1.72), Vector2(0.285, _h - 0.08), Vector2(0.25, _h - 0.08)], 18, TROPHY_SILVER)
	turned(c.x, c.y, [Vector2(0.27, _h - 0.10), Vector2(0.0, _h - 0.07)], 14, _tone(Color(0.97, 0.94, 0.84), K.KNIT))
	bar([Vector3(c.x + 0.26, 1.82, c.y), Vector3(c.x + 0.42, 1.76, c.y), Vector3(c.x + 0.42, 1.54, c.y), Vector3(c.x + 0.23, 1.48, c.y)], 0.03, TROPHY_SILVER, 7)
	detail(true)
	for y: float in [0.80, 0.86, 0.92, 1.02, 1.07, 1.18]:
		turned(c.x, c.y, [Vector2(0.335 if y < 0.97 else (0.305 if y < 1.13 else 0.275), y), Vector2(0.335 if y < 0.97 else (0.305 if y < 1.13 else 0.275), y + 0.012)], 18, DARK_STEEL)
	detail(false)


# ------------------------------------------------------------------ those who watch

func _st_jerseys() -> void:
	box(0, _w, 0, _h, 0, 0.03, _tone(Color(0.30, 0.31, 0.33), K.SLATS), ALL & ~BACK)
	var a: Color = _l.get("back", Color.NAVY_BLUE)
	var b: Color = _l.get("ink", Color.WHITE)
	for row in 2:
		for q in 3:
			var x := 0.42 + q * (_w - 0.84) / 2.0
			var y := _h - 0.12 - row * 0.86
			rod(Vector3(x, y + 0.03, 0.03), Vector3(x, y + 0.05, 0.16), 0.01, STEEL, 5)
			var turn := (q + row) % 2 == 0
			_jersey(x, y, 0.13, [69, 13, 88, 7, 99, 42, 1, 0][rng.randi() % 8], a if turn else b, b if turn else a)
	for q in 5:
		var x := 0.24 + q * (_w - 0.48) / 4.0
		thing("folded_clothes")
		soft(x - 0.13, x + 0.13, 0.08, 0.17, 0.05, 0.25, 0.04, _tone(a if q % 2 else b, K.CLOTH))
		soft(x - 0.13, x + 0.13, 0.18, 0.27, 0.05, 0.25, 0.04, _tone(b if q % 2 else a, K.CLOTH))
		done()


## A hand with one finger up. Which one is a question of the season.
func _finger(p: Vector3, turn: float, tilt: float, col: Color, ink: Color) -> void:
	thing("foam_finger")
	inside(Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, tilt), p), func():
		var c := _tone(col, K.PLASTIC)
		soft(-0.13, 0.13, 0.0, 0.26, -0.03, 0.03, 0.03, c)
		soft(-0.12, -0.03, 0.22, 0.56, -0.03, 0.03, 0.03, c)
		soft(0.10, 0.19, 0.06, 0.24, -0.03, 0.03, 0.03, c)
		detail(true)
		_digits(1, 0.0, 0.12, 0.032, 0.14, _tone(ink, K.PLASTIC))
		detail(false))
	done()


func _st_fingers() -> void:
	for x: float in [0.0, _w - 0.03]:
		for z: float in [0.0, _dp - 0.03]:
			box(x, x + 0.03, 0, 0.82, z, z + 0.03, STEEL, SIDES)
	box(0.0, _w, 0.12, 0.80, 0.0, _dp, WIRE, SIDES)
	box(0.02, _w - 0.02, 0.68, 0.70, 0.02, _dp - 0.02, _back(K.CLOTH), TOP)
	box(0.0, _w, 0.78, 0.82, 0.0, _dp, STEEL, SIDES)
	var a: Color = _l.get("back", Color.NAVY_BLUE)
	var b: Color = _l.get("ink", Color.WHITE)
	for q in 9:
		_finger(Vector3(0.18 + (q % 3) * (_w - 0.36) * 0.5, 0.70 + rng.randf() * 0.12, 0.15 + (q / 3) * (_dp - 0.30) * 0.5), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.35, 0.35), a if q % 3 != 1 else b, b if q % 3 != 1 else a)


func _st_popcorn() -> void:
	var red := _tone(Color(0.76, 0.10, 0.10), K.ENAMEL)
	box(0, _w, 0.12, 0.86, 0, _dp, red)
	for x: float in [0.10, _w - 0.10]:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.12, _dp - 0.12)), func(): turned(0, 0, [Vector2(0.0, -0.02), Vector2(0.12, -0.02), Vector2(0.12, 0.02), Vector2(0.0, 0.021)], 12, YELLOW))
	box(0.02, _w - 0.02, 0.86, 1.62, 0.02, 0.04, STEEL, FRONT)
	heap(0.05, _w - 0.05, 0.86, 1.22, 0.05, _dp - 0.05, K.CB_POPCORN)
	for x: float in [0.02, _w - 0.05]:
		for z: float in [0.02, _dp - 0.05]:
			box(x, x + 0.03, 0.86, 1.62, z, z + 0.03, YELLOW, SIDES)
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.10, 1.28), Vector2(0.15, 1.32), Vector2(0.15, 1.46), Vector2(0.0, 1.47)], 12, STEEL)
	soft(-0.02, _w + 0.02, 1.62, _h - 0.05, -0.0, _dp + 0.02, 0.05, red)
	box(0.10, _w - 0.10, 1.68, 1.80, _dp + 0.02, _dp + 0.03, YELLOW, FRONT)
	detail(true)
	for q in 6:
		_ball(Vector3(0.08 + q * (_w - 0.16) / 5.0, 1.63, _dp + 0.03), 0.018, LAMPS)
	detail(false)


func _st_counter() -> void:
	box(0, _w, 0, 0.10, 0.06, _dp - 0.06, BLACK, SIDES)
	box(0, _w, 0.10, _h - 0.05, 0.03, _dp - 0.03, _back(), SIDES)
	box(0, _w, 0.66, 0.78, _dp - 0.03, _dp - 0.02, _ink(), FRONT)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, STEEL)
	match int(_l.get("what", 0)) % 4:
		0:            # hot dogs on their rollers
			box(0.15, _w - 0.75, _h, _h + 0.10, 0.10, 0.55, STEEL)
			print_top(0.18, _w - 0.78, 0.12, 0.53, _h + 0.102, print_of(K.SB_ROLLER))
			row_of(_w - 0.65, _w - 0.10, _h, _h + 0.22, 0.30, K.SNACKS)
		1:            # nachos and pretzels behind glass
			box(0.10, _w - 0.10, _h, _h + 0.03, 0.08, 0.50, STEEL)
			print_top(0.12, _w * 0.5, 0.10, 0.48, _h + 0.032, print_of(K.SB_HOTCASE))
			heap(_w * 0.5 + 0.02, _w - 0.12, _h + 0.03, _h + 0.24, 0.10, 0.48, K.G_CHIPS)
			box(0.10, _w - 0.10, _h + 0.38, _h + 0.40, 0.08, 0.50, STEEL)
			for x: float in [0.10, _w - 0.12]:
				box(x, x + 0.02, _h, _h + 0.38, 0.08, 0.50, CLEAR, LEFT | RIGHT)
		2:            # the till
			inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.35, _h, 0.25)), func():
				soft(-0.20, 0.20, 0.0, 0.10, -0.18, 0.18, 0.015, BLACK)
				_panel(-0.18, 0.18, 0.14, 0.40, -0.03, 0.01, K.AM_TILL, BLACK))
			row_of(_w * 0.35 + 0.40, _w - 0.10, _h, _h + 0.24, 0.32, K.G_CANDY)
		_:            # cups, taller than a child
			for q in 6:
				turned(0.22 + q * (_w - 0.44) / 5.0, 0.30, [Vector2(0.05, _h), Vector2(0.075, _h + 0.34), Vector2(0.06, _h + 0.34)], 9, _back() if q % 2 else _ink())


func _st_menu() -> void:
	box(0, _w, 0, _h, 0, 0.06, BLACK)
	var names := [K.MF_MENU_B, K.CB_MENU_C, K.TS_MENU_B, K.BQ_MENU_C]
	print_front(0.03, _w * 0.5 - 0.015, 0.03, _h - 0.03, 0.062, print_of(names[int(_l.get("what", 0)) % 4]))
	front(_w * 0.5 + 0.015, _w - 0.03, 0.03, _h - 0.03, 0.062, _back())
	detail(true)
	for q in 4:
		var y := _h - 0.12 - q * 0.125
		front(_w * 0.5 + 0.07, _w * 0.5 + 0.45 + 0.1 * float(q % 2), y - 0.018, y + 0.018, 0.064, _ink())
		_digits([19, 24, 32, 58][q], _w - 0.16, y, 0.064, 0.07, _tone(Color(0.98, 0.84, 0.25), K.ENAMEL))
	detail(false)


func _st_taps() -> void:
	box(0, _w, 0, 0.10, 0.06, _dp - 0.06, BLACK, SIDES)
	box(0, _w, 0.10, _h - 0.05, 0.03, _dp - 0.03, _tone(Color(0.46, 0.31, 0.20), K.PLANKS), SIDES)
	soft(-0.01, _w + 0.01, _h - 0.05, _h, 0, _dp + 0.02, 0.015, _tone(Color(0.34, 0.22, 0.14), K.WALNUT))
	rod(Vector3(0.1, 0.18, _dp + 0.04), Vector3(_w - 0.1, 0.18, _dp + 0.04), 0.02, TROPHY_GOLD, 6)
	rod(Vector3(_w * 0.5 - 0.42, _h, 0.26), Vector3(_w * 0.5 - 0.42, _h + 0.30, 0.26), 0.03, STEEL, 7)
	rod(Vector3(_w * 0.5 + 0.42, _h, 0.26), Vector3(_w * 0.5 + 0.42, _h + 0.30, 0.26), 0.03, STEEL, 7)
	rod(Vector3(_w * 0.5 - 0.50, _h + 0.30, 0.26), Vector3(_w * 0.5 + 0.50, _h + 0.30, 0.26), 0.045, STEEL, 8)
	for q in 5:
		var x := _w * 0.5 - 0.38 + q * 0.19
		rod(Vector3(x, _h + 0.28, 0.26), Vector3(x, _h + 0.18, 0.18), 0.012, STEEL, 5)
		post(Vector3(x, _h + 0.33, 0.24), Vector2(0.014, 0.012), Vector3(x, _h + 0.50, 0.24), Vector2(0.024, 0.016), _tone(TOYS[q % TOYS.size()], K.ENAMEL))
	box(_w * 0.5 - 0.45, _w * 0.5 + 0.45, _h, _h + 0.02, 0.10, 0.24, DARK_STEEL)
	for q in 4:
		var x := (0.14 + q * 0.12) if q < 2 else (_w - 0.38 + (q - 2) * 0.13)
		turned(x, 0.42, [Vector2(0.0, _h), Vector2(0.032, _h), Vector2(0.042, _h + 0.15)], 8, _tone(Color(0.90, 0.66, 0.20), K.ENAMEL))
		turned(x, 0.42, [Vector2(0.042, _h + 0.15), Vector2(0.040, _h + 0.18), Vector2(0.0, _h + 0.185)], 8, _tone(Color(0.97, 0.95, 0.88), K.KNIT))


func _st_tickets() -> void:
	box(0, _w, 0, 1.02, 0.05, _dp - 0.03, _back(), SIDES)
	soft(0, _w, 1.02, 1.06, 0, _dp, 0.012, STEEL)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 1.06, _h, _dp - 0.10, _dp - 0.06, STEEL, SIDES)
	box(0, _w, _h - 0.04, _h, _dp - 0.10, _dp - 0.06, STEEL)
	# Thick glass with a hole to shout through, and bars.
	for y: float in [1.24, 1.86]:
		box(0.04, _w - 0.04, y, y + 0.02, _dp - 0.09, _dp - 0.07, STEEL)
	for q in 7:
		var x := 0.10 + q * (_w - 0.20) / 6.0
		rod(Vector3(x, 1.24, _dp - 0.08), Vector3(x, _h - 0.04, _dp - 0.08), 0.007, STEEL, 4)
	soft(0.18, 0.56, 1.06, 1.18, 0.12, 0.42, 0.02, BLACK)
	quad(Vector3(0.24, 1.18, 0.40), Vector3(0.50, 1.18, 0.40), Vector3(0.50, 1.44, 0.46), Vector3(0.24, 1.44, 0.46), Vector3(0, 0.2, -1.0), _tone(Color(0.35, 0.55, 0.75), K.ENAMEL), Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.3))
	box(0.24, 0.50, 1.18, 1.44, 0.44, 0.46, BLACK, FRONT)
	soft(0.86, 1.10, 1.06, 1.22, 0.14, 0.36, 0.02, _tone(Color(0.72, 0.72, 0.70), K.PLASTIC))
	box(0.93, 1.03, 1.22, 1.34, 0.24, 0.25, _tone(Color(0.96, 0.90, 0.62), K.PAPERS))


func _st_detector() -> void:
	var c := _tone(Color(0.80, 0.81, 0.80), K.PLASTIC)
	for x: float in [0.0, _w - 0.12]:
		soft(x, x + 0.12, 0.0, _h - 0.14, 0, _dp, 0.03, c)
		box(x - 0.03, x + 0.15, 0, 0.03, -0.04, _dp + 0.04, BLACK)
		bump(x, x + 0.12, 0, _h, 0, _dp)
	soft(0, _w, _h - 0.20, _h, 0.04, _dp - 0.04, 0.03, c)
	box(_w * 0.5 - 0.14, _w * 0.5 + 0.14, _h - 0.15, _h - 0.05, _dp - 0.045, _dp - 0.035, BLACK, FRONT)
	detail(true)
	for q in 5:
		box(0.045, 0.075, 0.35 + q * 0.32, 0.42 + q * 0.32, _dp - 0.002, _dp + 0.004, _tone(Color(0.90, 0.16, 0.10) if q == 3 else Color(0.20, 0.70, 0.28), K.ENAMEL), FRONT)
	detail(false)


func _st_bagcheck() -> void:
	box(0, _w, _h - 0.04, _h, 0, _dp, _tone(Color(0.80, 0.79, 0.75), K.PLASTIC))
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x, 0, 0.08), Vector3(x, _h - 0.04, 0.08), 0.018, DARK_STEEL, 6)
		rod(Vector3(x, 0, _dp - 0.08), Vector3(x, _h - 0.04, _dp - 0.08), 0.018, DARK_STEEL, 6)
	for x: float in [0.10, 0.66]:
		box(x, x + 0.46, _h, _h + 0.02, 0.14, 0.52, _tone(Color(0.40, 0.42, 0.45), K.PLASTIC))
		box(x, x + 0.46, _h + 0.02, _h + 0.11, 0.14, 0.16, _tone(Color(0.40, 0.42, 0.45), K.PLASTIC))
		box(x, x + 0.46, _h + 0.02, _h + 0.11, 0.50, 0.52, _tone(Color(0.40, 0.42, 0.45), K.PLASTIC))
	if rng.randf() < 0.7:
		soft(0.20, 0.48, _h + 0.02, _h + 0.24, 0.20, 0.44, 0.06, _tone(_color(), K.LEATHER))
	rod(Vector3(1.24, _h + 0.02, 0.30), Vector3(1.50, _h + 0.02, 0.44), 0.02, BLACK, 6)


func _st_barrier() -> void:
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.03, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.02, STEEL, 6)
	for x: float in [0.18, _w - 0.18]:
		box(x - 0.02, x + 0.02, 0, 0.03, 0, _dp, STEEL)
	for y: float in [0.16, _h - 0.02]:
		rod(Vector3(0.03, y, _dp * 0.5), Vector3(_w - 0.03, y, _dp * 0.5), 0.02, STEEL, 6)
	for q in 11:
		var x := 0.12 + q * (_w - 0.24) / 10.0
		rod(Vector3(x, 0.16, _dp * 0.5), Vector3(x, _h - 0.02, _dp * 0.5), 0.007, STEEL, 4)


# ------------------------------------------------------------------ those who talk about it

func _st_podium() -> void:
	box(0, _w, 0.02, _h - 0.02, 0.02, _dp, _back(K.CLOTH), SIDES)
	box(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp + 0.01, _back(K.CLOTH))
	box(0.0, _w, _h - 0.16, _h - 0.10, _dp, _dp + 0.004, _ink(K.CLOTH), FRONT)
	for q in 3:
		var x := _w * (q + 0.5) / 3.0
		rod(Vector3(x, _h, _dp - 0.18), Vector3(x, _h + 0.24, _dp - 0.30), 0.008, BLACK, 5)
		soft(x - 0.022, x + 0.022, _h + 0.22, _h + 0.30, _dp - 0.36, _dp - 0.29, 0.02, _tone(TOYS[(q + rng.randi()) % TOYS.size()], K.KNIT))
		turned(x + 0.18, 0.22, [Vector2(0.03, _h), Vector2(0.03, _h + 0.16), Vector2(0.012, _h + 0.20), Vector2(0.0, _h + 0.22)], 7, CLEAR)
	front(_w * 0.5 - 0.2, _w * 0.5 + 0.2, _h - 0.02, _h + 0.10, _dp - 0.06, _tone(Color(0.96, 0.95, 0.92), K.PAPERS))


func _st_backdrop() -> void:
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, _h, 0, 0.05, STEEL, SIDES)
		box(x - 0.02, x + 0.07, 0, 0.03, -0.0, _dp + 0.2, STEEL)
	box(0.02, _w - 0.02, 0.10, _h, 0.05, 0.07, _tone(Color(0.94, 0.94, 0.93), K.CLOTH))
	for row in 5:
		for q in 6:
			var x := 0.26 + q * (_w - 0.52) / 5.0
			var y := 0.34 + row * 0.42
			if (row + q) % 2 == 0:
				front(x - 0.15, x + 0.15, y - 0.09, y + 0.09, 0.072, _back(K.CLOTH))
				front(x - 0.09, x + 0.09, y - 0.022, y + 0.022, 0.074, _ink(K.CLOTH))
			else:
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0.072)), func(): turned(0, 0, [Vector2(0.09, 0.0), Vector2(0.0, 0.001)], 10, _ink(K.CLOTH) if (_l.get("ink", Color.WHITE) as Color).v < 0.85 else _tone(Color(0.25, 0.26, 0.28), K.CLOTH)))


func _st_camera() -> void:
	var c := Vector3(_w * 0.5, 0, _dp * 0.42)
	for q in 3:
		var a := TAU * q / 3.0 + PI * 0.5
		rod(Vector3(c.x + cos(a) * 0.38, 0.0, c.z + sin(a) * 0.38), Vector3(c.x + cos(a) * 0.05, 1.16, c.z + sin(a) * 0.05), 0.02, BLACK, 6)
	turned(c.x, c.z, [Vector2(0.07, 1.14), Vector2(0.07, 1.24), Vector2(0.0, 1.25)], 9, DARK_STEEL)
	soft(c.x - 0.09, c.x + 0.09, 1.25, 1.50, c.z - 0.30, c.z + 0.14, 0.02, DEEP)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, 1.38, c.z + 0.14)), func(): turned(0, 0, [Vector2(0.07, 0.0), Vector2(0.075, 0.16), Vector2(0.095, 0.22), Vector2(0.095, 0.30), Vector2(0.07, 0.29), Vector2(0.0, 0.28)], 12, BLACK))
	soft(c.x + 0.09, c.x + 0.17, 1.40, 1.50, c.z - 0.22, c.z - 0.02, 0.02, BLACK)
	rod(Vector3(c.x - 0.02, 1.26, c.z - 0.10), Vector3(c.x - 0.16, 1.12, c.z - 0.46), 0.012, BLACK, 5)
	box(c.x - 0.03, c.x + 0.03, 1.50, 1.56, c.z - 0.12, c.z - 0.06, _tone(Color(0.90, 0.12, 0.10), K.ENAMEL))


func _st_desk() -> void:
	box(0, _w, _h - 0.04, _h, 0, _dp, _tone(Color(0.66, 0.65, 0.62), K.FORMICA))
	box(0.04, _w - 0.04, 0.10, _h - 0.04, 0.02, 0.05, DARK_STEEL, FRONT | BACK)
	for x: float in [0.04, _w * 0.5, _w - 0.08]:
		box(x, x + 0.04, 0, _h - 0.04, 0.04, _dp - 0.08, DARK_STEEL, SIDES)
	for q in 2:
		var x := _w * (0.25 + 0.5 * q)
		match rng.randi() % 4:
			0, 1:
				soft(x - 0.17, x + 0.17, _h, _h + 0.02, 0.26, 0.50, 0.01, DARK_STEEL)
				quad(Vector3(x - 0.17, _h + 0.02, 0.27), Vector3(x + 0.17, _h + 0.02, 0.27), Vector3(x + 0.17, _h + 0.23, 0.19), Vector3(x - 0.17, _h + 0.23, 0.19), Vector3(0, 0.3, 0.95), _tone(Color(0.20, 0.32, 0.46), K.ENAMEL), Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.2), Vector2(0, 0.2))
				quad(Vector3(x - 0.17, _h + 0.02, 0.265), Vector3(x + 0.17, _h + 0.02, 0.265), Vector3(x + 0.17, _h + 0.23, 0.185), Vector3(x - 0.17, _h + 0.23, 0.185), Vector3(0, -0.3, -0.95), DARK_STEEL, Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.2), Vector2(0, 0.2))
			2:
				box(x - 0.24, x + 0.24, _h + 0.06, _h + 0.36, 0.14, 0.17, BLACK)
				front(x - 0.225, x + 0.225, _h + 0.075, _h + 0.345, 0.172, _tone(Color(0.16, 0.38, 0.20), K.ENAMEL))
				box(x - 0.03, x + 0.03, _h, _h + 0.06, 0.13, 0.17, BLACK, SIDES)
			_:
				soft(x - 0.12, x + 0.12, _h, _h + 0.07, 0.20, 0.42, 0.02, BLACK)
		detail(true)
		box(x + 0.26, x + 0.47, _h, _h + 0.01, 0.24, 0.52, _tone(Color(0.95, 0.94, 0.90), K.PAPERS))
		bar([Vector3(x - 0.40, _h + 0.02, 0.36), Vector3(x - 0.40, _h + 0.14, 0.33), Vector3(x - 0.26, _h + 0.14, 0.33), Vector3(x - 0.26, _h + 0.02, 0.36)], 0.012, BLACK, 5)
		turned(x + 0.52, 0.20, [Vector2(0.03, _h), Vector2(0.04, _h + 0.10), Vector2(0.03, _h + 0.10)], 8, _back())
		detail(false)


func _st_mixer() -> void:
	box(0.05, _w - 0.05, 0, 0.72, 0.10, _dp - 0.12, DARK_STEEL, SIDES)
	box(0, _w, 0.72, 0.76, 0, _dp, _tone(Color(0.46, 0.33, 0.22), K.OAK))
	quad(Vector3(0.08, 0.80, _dp - 0.10), Vector3(_w - 0.08, 0.80, _dp - 0.10), Vector3(_w - 0.08, _h, 0.20), Vector3(0.08, _h, 0.20), Vector3(0, 0.95, 0.3), DEEP, Vector2.ZERO, Vector2(1.6, 0), Vector2(1.6, 0.6), Vector2(0, 0.6))
	box(0.08, _w - 0.08, 0.76, 0.80, 0.20, _dp - 0.10, DEEP, SIDES)
	box(0.08, _w - 0.08, 0.76, _h, 0.18, 0.20, DEEP)
	detail(true)
	for q in 14:
		var x := 0.16 + q * (_w - 0.32) / 13.0
		var t := rng.randf()
		var y := lerpf(0.81, 0.87, t)
		var z := lerpf(_dp - 0.14, _dp - 0.36, t)
		box(x - 0.012, x + 0.012, y, y + 0.025, z - 0.02, z + 0.02, _tone(Color(0.90, 0.90, 0.88), K.PLASTIC))
		for k in 2:
			box(x - 0.012, x + 0.012, _h - 0.03 - k * 0.018, _h - 0.005 - k * 0.018, 0.24 + k * 0.05, 0.264 + k * 0.05, _tone(TOYS[(q + k) % TOYS.size()], K.ENAMEL))
	detail(false)
	for x: float in [0.35, _w - 0.35]:
		box(x - 0.22, x + 0.22, _h + 0.04, _h + 0.32, 0.06, 0.09, BLACK)
		front(x - 0.205, x + 0.205, _h + 0.055, _h + 0.305, 0.092, _tone(Color(0.18, 0.34, 0.50), K.ENAMEL))
		box(x - 0.03, x + 0.03, 0.76, _h + 0.04, 0.05, 0.08, BLACK, SIDES)
