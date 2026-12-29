class_name BoatHud
extends CarHud
## The dashboard while the player steers a boat with a motor: speed, gas, how hot the motor is and how deep the water.

var _boat: MotorBoat


func _process(delta: float) -> void:
	_boat = player.vehicle as MotorBoat if player != null else null
	visible = _boat != null
	if _boat == null:
		return
	_needle = lerpf(_needle, absf(_boat.speed) * 2.23694, 1.0 - exp(-delta * 8.0))
	_gas = lerpf(_gas, _boat.state.fuel / _boat.state.tank(), 1.0 - exp(-delta * 4.0))
	_dash.queue_redraw()


func prompt(pad: bool) -> String:
	if _boat == null or menu.is_open() or not menu.busy.is_empty() or absf(_boat.speed) > 3.0 or _boat.cranking > 0.0:
		return ""
	if not _boat.running:
		var s := _boat.state
		if not s.key_in and not s.wired and not menu.carry.key_for(s.id):
			return "%s   Boat menu: hotwire, compartments   %s   Get up" % (["B", "X"] if pad else ["R", "E"])
		return "%s   %s   %s   Boat menu   %s   Get up" % (["Y", _start(), "B", "X"] if pad else ["N", _start(), "R", "E"])
	return ("RT gas   LT back up   Y engine off   R1 light   L1 horn   B menu   X get up" if pad
		else "W gas   S back up   N engine off   L light   Q horn   R menu   E get up")


func _start() -> String:
	return "Pull the starter cord" if _boat.s.get("pull", false) else "Start the engine"


func _draw_dash() -> void:
	if _boat == null:
		return
	var s := _boat.state
	var alive: bool = _boat.running or s.has("battery") and s.charge > 0.0 or _boat.s.get("pull", false)
	var ink := Color(0.93, 0.91, 0.86) if alive else Color(0.55, 0.54, 0.52)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.075, 0.08, 0.78)
	bg.border_color = Color(0.42, 0.40, 0.35)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(16)
	_dash.draw_style_box(bg, Rect2(Vector2.ZERO, _dash.size))
	var top := ceili(float(_boat.s.mph) / 20.0) * 20
	var c := Vector2(136, 138)
	_dial(c, 104.0, _needle / top, ink)
	for k in top / 20 + 1:
		_text(c + Vector2.from_angle(_angle(float(k * 20) / top)) * 74.0 + Vector2(-20, 7), str(k * 20), 17, ink, 40)
	_text(c + Vector2(-60, 62), "%d" % roundi(_needle), 40, ink, 120)
	_text(c + Vector2(-60, 86), "mph", 18, Color(ink, 0.7), 120)
	var g := Vector2(338, 92)
	var red := Color(0.85, 0.30, 0.22)
	_dial(g, 62.0, _gas, ink)
	_text(g + Vector2(-60, 38), "E", 18, red if _gas < 0.12 else ink, 30)
	_text(g + Vector2(30, 38), "F", 18, ink, 30)
	_text(g + Vector2(-60, 60), "%.1f gal" % s.fuel, 19, red if _gas < 0.12 else ink, 120)
	# How hot it is, as a bar, and the depth.
	var hot := clampf(s.heat / 1.2, 0.0, 1.0)
	_text(Vector2(234, 184), "TEMP", 15, red if s.heat > 0.9 else Color(ink, 0.7), 46)
	_dash.draw_rect(Rect2(286, 173, 138, 11), Color(0, 0, 0, 0.5))
	_dash.draw_rect(Rect2(286, 173, 138 * hot, 11), Color(0.36, 0.62, 0.80).lerp(red, smoothstep(0.55, 0.85, hot)))
	_text(Vector2(234, 206), "%d ft deep" % maxi(roundi(_boat.depth / 0.3048), 0) if _boat.depth > 0.0 else "", 18, red if _boat.depth < 1.0 else ink, 196)
	var lamps := [["ENG", s.good("engine") < 35.0 or s.good("plugs") < 20.0, Color(0.90, 0.60, 0.16)], ["OIL", s.good("oil") < 25.0, red], ["BAT", s.parts.has("battery") and s.charge < 0.25, red],
		["WATER", s.bilge > 0.08, Color(0.35, 0.62, 0.90)]]
	var x := 224.0
	for l: Array in lamps:
		var w := 10.0 + 9.0 * String(l[0]).length()
		_text(Vector2(x, 234), l[0], 15, l[2] if l[1] else Color(1, 1, 1, 0.16), w)
		x += w + 8.0
