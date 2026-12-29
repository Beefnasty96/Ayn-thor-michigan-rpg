class_name FireExterior
extends JusticeExterior
## The outside of the fire stations on a tile (Firehouse): the name on the walls and on the sign by the road with what the crew wants
## the town to know, the badge beside the door, numbers over the big doors, flags, and at volunteer stations the siren on its pole and
## the board with today's fire danger. What is before the big doors is JusticeExterior's: some police stations have them too.

const MESSAGES := ["TEST YOUR SMOKE ALARMS", "PANCAKE BREAKFAST SAT 7 AM", "VOLUNTEERS NEEDED", "THANK YOU FOR YOUR SUPPORT", "OPEN BURNING IS PROHIBITED", "CHILI COOK-OFF FRIDAY", "CHANGE CLOCK CHANGE BATTERY", "CLOSE YOUR DOOR AT NIGHT",
	"CLEAR SNOW FROM HYDRANTS", "BOTTLE DRIVE SUNDAY", "STAY INSIDE - LOCK DOORS", "DO NOT FEED THE CREW", "NO WE CAN NOT GET YOUR CAT"]
const SIGNPOST := Color(0.40, 0.28, 0.18, K.PAINT / 255.0)
const SIREN := Color(0.80, 0.66, 0.16, K.STEEL / 255.0)
const DANGER := [Color(0.20, 0.50, 0.24), Color(0.20, 0.40, 0.70), Color(0.92, 0.78, 0.16), Color(0.90, 0.46, 0.12), Color(0.76, 0.12, 0.10)]


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	return _build_set(t, plans, occ, Hospital.near(Vector2i(t.i, t.j), 420.0, Firehouse.SET), FireExterior.new(), FireExterior.new())


## What to write large and what under it: ["Station 5", "Grand Rapids"].
static func lettering(h: Dictionary) -> Array:
	var name := String(h.get("n", "Fire Department"))
	var cut := name.to_lower().find(" station ")
	if cut > 0:
		name = name.left(cut)
	for word: String in ["Volunteer Fire Department", "Fire Department", "Fire and Rescue", "Fire & Rescue", "Fire Rescue", "Fire Protection District", "Fire District", "Fire Authority", "Fire Station", "Fire Hall", "Fire Dept", "Volunteer"]:
		var q := name.to_lower().find(word.to_lower())
		if q >= 0:
			name = (name.left(q) + name.substr(q + word.length())).strip_edges()
	name = name.trim_suffix("-").strip_edges()
	return ["Station %d" % int(h.num) if int(h.get("num", 0)) > 0 else "Fire Department", name if name != "" else "Michigan"]


func _is_shut(_h: Dictionary) -> bool:
	return false


func _paint_of(h: Dictionary) -> Color:
	return [Color(0.58, 0.09, 0.07), Color(0.52, 0.08, 0.07), Color(0.64, 0.12, 0.09), Color(0.12, 0.13, 0.16)][Firehouse.luck(h, "sign") % 4]


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	super(h, wings, plans)
	if not h.main is Array and h.bays is Array and not wings.is_empty():
		_flags_at(h)
	_badge_by_door(h, wings, plans)


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	_find_lanes(wings, plans)
	_wall_names(h, wings, plans)
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if not b.has("g"):
			_roof(h, b)
	_road_sign(h)
	if h.k == "t" and Firehouse.luck(h, "siren") % 100 < 45:
		_siren(h)


## (The way the flags stand by a main door, for a station that has none but the big ones.)
func _flags_at(h: Dictionary) -> void:
	var other := h.duplicate()
	other.main = h.bays
	_flags(other)


func _name_walls() -> int:
	return 2


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.085, 0.34, 0.75)


func _over_door_text(h: Dictionary) -> String:
	return String(lettering(h)[0]).to_upper()


# ------------------------------------------------------------------ the badge

## Where the wall by the main door is free, else high on the front of the hall between two doors.
func _badge_by_door(h: Dictionary, wings: Array, plans: Array) -> void:
	for bi: int in wings:
		var plan: Dictionary = plans[bi]
		if plan.is_empty():
			continue
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			if d.get("use", "") != "main":
				continue
			var ring := InteriorBuilder._ring(_land.vec.buildings[bi])
			var a := ring[d.q]
			var seg := a.distance_to(ring[(int(d.q) + 1) % ring.size()])
			var out: Vector2 = -(d["in"] as Vector2)
			var taken := _taken_plain(plan, d.q)
			for off: float in [2.0, -2.0, 2.8, -2.8, 3.8, -3.8]:
				var x: float = float(d.s) + InteriorBuilder.door_w(d) * 0.5 + off
				var place := Rect2(x - 0.6, 1.2, 1.2, 1.2)
				if x < 0.7 or x > seg - 0.7 or taken.any(func(r): return r.intersects(place)):
					continue
				var e: Vector2 = d.e
				_face(d.c + e * off, _land.vec.buildings[bi].hosp.z, out)
				inside(Transform3D(Basis.IDENTITY, Vector3(-0.55, 1.25, 0.0)), func(): _shield(1.10))
				return


## Only windows and doors, not the roof over the entrance.
func _taken_plain(plan: Dictionary, q: int) -> Array:
	var out := []
	var look: Dictionary = plan.get("facade", {})
	if not look.is_empty():
		for r: Rect2 in Facade.openings(look, look.walls[q]):
			out.append(r.grow(0.08))
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if int(d.q) == q:
			out.append(Rect2(float(d.s) - 0.2, 0.0, InteriorBuilder.door_w(d) + 0.4, InteriorBuilder.door_h(d) + 0.2))
	return out


## The cross of the fire service, wide meters, its lower left corner here.
func _shield(wide: float) -> void:
	var m := wide * 0.5
	var pic := print_of(K.FD_BADGE)
	const N := 20
	var keep := shift
	shift = Vector2.ZERO
	for q in N:
		var a := TAU * q / N
		var b := TAU * (q + 1) / N
		var c := Vector3(m, m, 0.06)
		var pa := Vector3(cos(a), sin(a), 0) * m
		var pb := Vector3(cos(b), sin(b), 0) * m
		quad(c, c + pa, c + pb, c, Vector3.BACK, pic, Vector2(0.5, 0.5), Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5), Vector2(0.5 + cos(b) * 0.5, 0.5 + sin(b) * 0.5), Vector2(0.5, 0.5))
		quad(c + pa - Vector3(0, 0, 0.05), c + pb - Vector3(0, 0, 0.05), c + pb, c + pa, (pa + pb).normalized(), Color(0.80, 0.64, 0.26, K.STEEL / 255.0), Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
	shift = keep


# ------------------------------------------------------------------ by the road

func _sign_lines(h: Dictionary) -> Array:
	var dark := Color(0.14, 0.16, 0.20)
	return [[MESSAGES[Firehouse.luck(h, "says") % MESSAGES.size()], dark, CREAMY], ["IN AN EMERGENCY DIAL 911", dark, CREAMY]]


func _sign_print(_h: Dictionary) -> int:
	return K.FD_BADGE


## Built of stone at the larger ones, a board on two posts elsewhere.
func _road_sign(h: Dictionary) -> void:
	if not h.sign is Array:
		return
	if int(h.sign[3]) == 1:
		super(h)
	else:
		_board_sign(h)
	if h.k == "t" and Firehouse.luck(h, "danger") % 100 < 40:
		_danger_board(h)


func _board_sign(h: Dictionary) -> void:
	var p := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	if not _inside_tile(p, 2.0) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	_face(p, _low(_land, p, 1.2), Hospital._way(h.sign[2]))
	for x: float in [-1.45, 1.45]:
		box(x - 0.08, x + 0.08, -0.6, 2.25, -0.08, 0.08, SIGNPOST, ALL & ~BOTTOM)
		bump(x - 0.08, x + 0.08, -0.3, 2.25, -0.08, 0.08)
	box(-1.37, 1.37, 0.85, 2.10, -0.05, 0.05, _of(_paint_, K.PAINT), ALL)
	bump(-1.37, 1.37, 0.85, 2.10, -0.05, 0.05)
	var words := lettering(h)
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		inside(Transform3D(Basis.IDENTITY, Vector3(-1.27, 1.08, 0.0)), func(): _shield(0.80))
		var ink := Color(0.97, 0.95, 0.88)
		_letters(String(words[1]).to_upper(), 0.42, 1.76, 0.06, minf(0.22, 1.66 / (LETTER * String(words[1]).length())), ink, 1.72, 160.0)
		_letters(String(words[0]).to_upper(), 0.42, 1.44, 0.06, minf(0.22, 1.66 / (LETTER * String(words[0]).length())), Color(0.96, 0.80, 0.40), 1.72, 160.0)
		_letters("DIAL 911", 0.42, 1.10, 0.06, 0.13, ink, 1.6, 90.0)
		at = keep


## Half a clock with a hand on "extreme". It was right about something, just not about fire.
func _danger_board(h: Dictionary) -> void:
	var c := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	var out := Hospital._way(h.sign[2])
	var right := Vector2(out.y, -out.x)
	for off: float in [5.0, -5.0, 7.5, -7.5]:
		var p := c + right * off
		if not _is_free(p, 1.6):
			continue
		_face(p, _low(_land, p, 1.0), out)
		for x: float in [-1.0, 1.0]:
			box(x - 0.07, x + 0.07, -0.6, 2.2, -0.07, 0.07, SIGNPOST, ALL & ~BOTTOM)
			bump(x - 0.07, x + 0.07, -0.3, 2.2, -0.07, 0.07)
		box(-1.12, 1.12, 0.75, 2.25, 0.07, 0.12, SIGNPOST.lightened(0.12), ALL)
		for q in 5:
			for s in 3:
				var a := PI - PI * (q * 3 + s) / 15.0
				var b := PI - PI * (q * 3 + s + 1) / 15.0
				var m := Vector3(0, 0.98, 0.125)
				quad(m, m + Vector3(cos(b), sin(b), 0) * 0.86, m + Vector3(cos(a), sin(a), 0) * 0.86, m, Vector3.BACK, Color(DANGER[q], K.PAINT / 255.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO)
		var hand := PI * (0.06 + 0.02 * (Firehouse.luck(h, "hand") % 4))
		rod(Vector3(0, 0.98, 0.15), Vector3(cos(hand) * 0.74, 0.98 + sin(hand) * 0.74, 0.15), 0.022, DARK_STEEL, 5)
		_letters("FIRE DANGER TODAY", 0.0, 2.05, 0.135, 0.13, Color(0.97, 0.95, 0.88), 2.0, 110.0)
		_letters("LOW", -0.62, 0.86, 0.135, 0.08, Color(0.97, 0.95, 0.88), 0.5, 50.0)
		_letters("EXTREME", 0.66, 0.86, 0.135, 0.08, Color(0.97, 0.95, 0.88), 0.7, 50.0)
		return


# ------------------------------------------------------------------ the siren

## On a pole behind the station: it calls the volunteers, and everything else that hears it.
func _siren(h: Dictionary) -> void:
	var box_: Rect2 = h.box
	var from := Hospital._local(_land, h, box_.get_center() - Vector2(h.x, h.y0))
	var spots := []
	for q in 12:
		var way := Vector2.from_angle(TAU * (q + Firehouse.luck(h, "pole") % 12) / 12.0)
		spots.append(from + way * (box_.size.length() * 0.5 + 2.5))
	for p: Vector2 in spots:
		if not _is_free(p, 2.5) or not _is_free(p + Vector2(1.2, 0), 1.0) or not _is_free(p - Vector2(1.2, 0), 1.0):
			continue
		_face(p, _low(_land, p, 0.4), Vector2(0, 1))
		turned(0, 0, [Vector2(0.17, -0.5), Vector2(0.11, 11.6), Vector2(0.0, 11.6)], 8, SIGNPOST)
		bump(-0.17, 0.17, -0.3, 4.0, -0.17, 0.17)
		box(-0.42, 0.42, 11.5, 11.58, -0.42, 0.42, GREY_METAL)
		turned(0, 0, [Vector2(0.40, 11.70), Vector2(0.40, 11.86), Vector2(0.20, 11.92), Vector2(0.20, 12.30), Vector2(0.40, 12.36), Vector2(0.40, 12.52), Vector2(0.52, 12.60), Vector2(0.0, 12.95)], 12, SIREN)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			rod(Vector3(cos(a) * 0.36, 11.55, sin(a) * 0.36), Vector3(cos(a) * 0.36, 12.6, sin(a) * 0.36), 0.02, GREY_METAL, 4)
		box(-0.16, 0.16, 1.2, 1.75, 0.13, 0.30, GREY_METAL)
		rod(Vector3(0.0, 1.7, 0.16), Vector3(0.0, 11.5, 0.13), 0.02, GREY_METAL, 4)
		return
