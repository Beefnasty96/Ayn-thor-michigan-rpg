class_name CarHud
extends CanvasLayer
## The dashboard on the screen while the player drives a car: speed, gas, warning lights, and how each tire holds.

var player: Player
var menu: CarMenu
var _dash: Control
var _car: Car
var _needle := 0.0
var _gas := 0.0
var _font: Font


func setup(player_: Player, menu_: CarMenu) -> void:
	player = player_
	menu = menu_
	layer = 3


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_dash = Control.new()
	_dash.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_dash.offset_left = -574
	_dash.offset_top = -270
	_dash.offset_right = -24
	_dash.offset_bottom = -20
	_dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash.draw.connect(_draw_dash)
	add_child(_dash)


func _process(delta: float) -> void:
	_car = player.vehicle as Car if player != null else null
	visible = _car != null
	if _car == null:
		return
	_needle = lerpf(_needle, absf(_car.speed) * 2.23694, 1.0 - exp(-delta * 10.0))
	_gas = lerpf(_gas, _car.state.fuel / _car.state.tank(), 1.0 - exp(-delta * 4.0))
	_dash.queue_redraw()


## The line at the bottom of the screen.
func prompt(pad: bool) -> String:
	if _car == null or menu.is_open() or not menu.busy.is_empty() or absf(_car.speed) > 3.0:
		return ""
	if _car.cranking > 0.0:
		return ""
	if not _car.running:
		var s := _car.state
		if not s.key_in and not s.wired and not menu.carry.key_for(s.id):
			return "%s   Car menu: hotwire, glove box   %s   Get out" % (["B", "X"] if pad else ["R", "E"])
		return "%s   Start the engine   %s   Car menu   %s   Get out" % (["Y", "B", "X"] if pad else ["N", "R", "E"])
	# (In two lines, or it runs into the dashboard.)
	return ("RT gas   LT brake / reverse   A handbrake\nY engine off   R1 lights   L1 horn   B menu   X get out" if pad
		else "W gas   S brake / reverse   Space handbrake\nN engine off   L lights   Q horn   R menu   E get out")


func _draw_dash() -> void:
	if _car == null:
		return
	var s := _car.state
	var alive := _car.running or (s.has("battery") and s.charge > 0.0)
	var ink := Color(0.93, 0.91, 0.86) if alive else Color(0.55, 0.54, 0.52)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.075, 0.08, 0.78)
	bg.border_color = Color(0.42, 0.40, 0.35)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(16)
	_dash.draw_style_box(bg, Rect2(Vector2.ZERO, _dash.size))
	# Speed.
	var top: int = ceili(float(s.info().top) / 20.0) * 20
	var c := Vector2(136, 138)
	_dial(c, 104.0, _needle / top, ink)
	for k in top / 20 + 1:
		var a := _angle(float(k * 20) / top)
		var p := c + Vector2.from_angle(a) * 74.0
		_text(p + Vector2(-20, 7), str(k * 20), 17, ink, 40)
	_text(c + Vector2(-60, 62), "%d" % roundi(_needle), 40, ink, 120)
	_text(c + Vector2(-60, 86), "mph", 18, Color(ink, 0.7), 120)
	# Gas.
	var g := Vector2(338, 112)
	_dial(g, 70.0, _gas, ink)
	_text(g + Vector2(-66, 42), "E", 20, Color(0.85, 0.30, 0.22) if _gas < 0.12 else ink, 30)
	_text(g + Vector2(36, 42), "F", 20, ink, 30)
	_text(g + Vector2(-60, 66), "%.1f gal" % s.fuel, 20, Color(0.85, 0.30, 0.22) if _gas < 0.12 else ink, 120)
	_draw_tires(Vector2(488, 14), ink)
	# Warning lights.
	var lamps := [["ENG", s.good("engine") < 40.0 or not _car.running and alive, Color(0.90, 0.60, 0.16)], ["BAT", alive and s.charge < 0.25 or not s.has("battery"), Color(0.85, 0.25, 0.20)],
		["TIRE", CarState.WHEELS.any(func(w): return s.good("tire_" + w) < 15.0), Color(0.90, 0.60, 0.16)], ["LIGHTS", _car.shining(), Color(0.35, 0.62, 0.90)]]
	var x := 224.0
	for l: Array in lamps:
		var w := 10.0 + 9.0 * String(l[0]).length()
		_text(Vector2(x, 226), l[0], 15, l[2] if l[1] else Color(1, 1, 1, 0.16), w)
		x += w + 8.0


## The four tires from above: which ones the engine turns, how well each holds on what it stands on, and whether it slips.
func _draw_tires(at: Vector2, ink: Color) -> void:
	_text(at + Vector2(-50, 34), Traction.DRIVES[_car.drive].s, 22, ink, 100)
	var frame := Color(ink, 0.45)
	for y: float in [62.0, 132.0]:
		_dash.draw_line(at + Vector2(-24, y), at + Vector2(24, y), frame, 3.0)
	_dash.draw_line(at + Vector2(0, 62), at + Vector2(0, 132), frame, 3.0)
	var ground := ""
	for k in 4:
		var wh := _car.wheels[k]
		var c := at + Vector2(-30.0 if k % 2 == 0 else 30.0, 62.0 if k < 2 else 132.0)
		var box := Rect2(c - Vector2(9, 18), Vector2(18, 36))
		var there := _car.state.has("tire_" + String(CarState.WHEELS[k]))
		if there and wh.grounded and wh.under != "":
			var hold := _car.state.grip(CarState.WHEELS[k], wh.under)
			_dash.draw_rect(box, CarState.color_of(clampf((hold - 0.15) / 0.75, 0.01, 1.0) * 100.0))
			ground = wh.under if ground == "" or not wh.firm else ground
		else:
			_dash.draw_rect(box, Color(0.30, 0.30, 0.31))
		if wh.driven:
			_dash.draw_rect(box.grow(4), ink, false, 2.5)
		if wh.slip > 0.2:
			for side: float in [-1.0, 1.0]:
				_dash.draw_line(c + Vector2(side * 18.0, -14), c + Vector2(side * 18.0, 14), Color(0.95, 0.55, 0.14), 4.0)
	_text(at + Vector2(-50, 176), Traction.CALLED.get(ground, ground), 18, Color(ink, 0.8), 100)


static func _angle(f: float) -> float:
	return deg_to_rad(lerpf(145.0, 395.0, clampf(f, 0.0, 1.03)))


func _dial(c: Vector2, r: float, f: float, ink: Color) -> void:
	_dash.draw_arc(c, r, _angle(0.0), _angle(1.0), 40, Color(ink, 0.55), 3.0, true)
	for k in 11:
		var d := Vector2.from_angle(_angle(k / 10.0))
		_dash.draw_line(c + d * (r - (12.0 if k % 5 == 0 else 7.0)), c + d * r, ink, 2.0, true)
	var n := Vector2.from_angle(_angle(f))
	_dash.draw_line(c - n * 10.0, c + n * (r - 14.0), Color(0.88, 0.38, 0.14), 4.0, true)
	_dash.draw_circle(c, 7.0, Color(0.25, 0.25, 0.26))


func _text(at: Vector2, what: String, size: int, color: Color, wide: float) -> void:
	_dash.draw_string(_font, at, what, HORIZONTAL_ALIGNMENT_CENTER, wide, size, color)
