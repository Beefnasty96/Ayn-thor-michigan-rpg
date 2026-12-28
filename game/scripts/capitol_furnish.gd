class_name CapitolFurnish
extends MallFurnish
## Sets out what stands in the rooms of the State Capitol when somebody comes near (see entries(), which makes the list of
## them from CapitolBuilder's rooms). Big rooms come in squares ("cell"): each lays out the whole room and keeps its own part.
##
## A room's frame: x to the east, y to the south, from the middle of the rotunda. So north, "n" in CapitolBuilder, is -y.

const SOUTH := 0                  ## facing south, see RoomSurvey.inward()
const WEST := 1
const NORTH := 2
const EAST := 3
const CELL_SIZE := 11.0
const PLACES := {"cp_hall": "Capitol hall", "cp_entry": "Capitol entrance", "cp_shop": "Capitol gift shop", "cp_exhibit": "Capitol exhibit", "cp_visitors": "Visitor center", "cp_committee": "Committee room", "cp_office": "Capitol office",
	"cp_parlor": "Executive parlor", "cp_governor": "Governor's office", "cp_lobby": "Capitol lobby", "cp_court": "Old Supreme Court", "cp_library": "State Library", "cp_store": "Capitol storeroom", "cp_break": "Break room",
	"cp_restroom": "Restroom", "cp_lounge": "Members' lounge", "cp_press": "Press room", "cp_stairs": "Grand staircase", "cp_chamber": "Chamber", "cp_dome": "Inside the dome"}
## Rooms one looks into from far away: they get pictures of themselves (FurnitureStreamer).
const CROWDED := ["cp_committee", "cp_office", "cp_press", "cp_parlor", "cp_break", "cp_lounge", "cp_store", "cp_visitors"]
const OPEN := ["cp_chamber", "cp_court", "cp_library", "cp_hall", "cp_entry", "cp_stairs", "cp_lobby"]

var _style := "lawfirm"
var _hide_color := Color(0.42, 0.16, 0.12)
var _seats := {}


# ------------------------------------------------------------------ the list of rooms

static func frame() -> InteriorBuilder.Frame:
	var o := Capitol.to_tile(Vector2.ZERO)
	var ex := Capitol.to_tile(Vector2.RIGHT) - o
	var fr := InteriorBuilder.Frame.new(PackedVector2Array([o, o + ex * 9.0, o + ex * 9.0 + Vector2(-ex.y, ex.x)]))
	fr.o = o
	fr.ex = ex
	fr.ey = Vector2(-ex.y, ex.x)
	return fr


## Entries for InteriorBuilder's homes, see MallBuilder._home(). Besides: "keep": rects that stay free, "low": [rect, height of the
## window sill there], "cell": which part of the room this entry is for.
static func entries(b: CapitolBuilder) -> Array:
	var out := []
	var fr := frame()
	for n in b.rooms.size():
		var r: Dictionary = b.rooms[n]
		var poly := PackedVector2Array()
		for p: Vector2 in r.poly:
			poly.append(Vector2(p.x, -p.y))
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		var free := _doors(b, r)
		var nx := maxi(1, roundi(box.size.x / CELL_SIZE))
		var ny := maxi(1, roundi(box.size.y / CELL_SIZE))
		var size := box.size / Vector2(nx, ny)
		for j in ny:
			for i in nx:
				var cell := Rect2(box.position + size * Vector2(i, j), size)
				var s := RoomSurvey.new()
				s.id = 1000 + out.size()
				s.role = "am_block"
				s.frame = fr
				s.box = box
				var place: String = PLACES[r.use]
				if r.use == "cp_chamber":
					place = "House of Representatives" if float(r.s) > 0.0 else "Senate"
				var e := {"room": s, "k": r.level, "z": Capitol.Z + float(r.z), "c": fr.to_uv(cell.get_center()), "half": size * 0.5, "ex": fr.ex, "of": "capitol", "use": r.use, "home": hash("capitol"), "seed": hash(["capitol", n]),
					"poly": poly, "tier": "m", "keep": free[0], "low": free[1], "cell": cell, "place": place, "afar": r.use in OPEN, "room_n": n}
				for key: String in ["s", "end"]:
					if r.has(key):
						e[key] = r[key]
				out.append(e)
	return out


## What has to stay free in front of a room's doors, and its windows: [rects, [[rect, sill], ...]].
static func _doors(b: CapitolBuilder, r: Dictionary) -> Array:
	var keep := []
	var low := []
	var poly: PackedVector2Array = r.poly
	for q in poly.size():
		var p0 := poly[q]
		var p1 := poly[(q + 1) % poly.size()]
		var e := (p1 - p0).normalized()
		var into := -CapitolKit._right(p0, p1)
		var strip := func(x0: float, x1: float, deep: float) -> Rect2:
			var one := p0 + e * x0
			var two := p0 + e * x1 + into * deep
			return Rect2(Vector2(one.x, -one.y), Vector2.ZERO).expand(Vector2(two.x, -two.y))
		for d: Dictionary in r.ways:
			var c: Vector2 = d.c
			var ns := absf(e.x) < 0.01
			if d.ns != ns or absf(absf(p0.x - c.x if ns else p0.y - c.y) - float(d.t) * 0.5) > 0.06 or absf(float(d.z) - float(r.z)) > 0.1:
				continue
			var x := (c - p0).dot(e)
			if x < 0.0 or x > p0.distance_to(p1):
				continue
			# Where the leaves of the door stand, and room to walk in.
			var here: bool = d.has("leaf") and (Vector2(1, 0) if ns else Vector2(0, 1)).dot(into) * float(d.leaf) > 0.0
			var half: float = float(d.w) * (1.0 if here else 0.5) + 0.12
			keep.append(strip.call(x - half, x + half, 0.75))
			keep.append(strip.call(x - maxf(float(d.w) * 0.5, 0.6), x + maxf(float(d.w) * 0.5, 0.6), 1.6))
		for h: Array in b._windows(p0, p1, r.level):
			if h[6][5]:
				keep.append(strip.call(h[0] - 0.3, h[1] + 0.3, 2.0))
			else:
				low.append([strip.call(h[0] - 0.25, h[1] + 0.25, 0.60), float(h[2]) - float(r.z)])
	return [keep, low]


# ------------------------------------------------------------------ one room

func furnish(e: Dictionary) -> Array:
	s = e.room
	_e = e
	_poly = e.poly
	rng.seed = e.seed
	pieces = []
	_taken = (e.keep as Array).duplicate()
	_seats = {}
	_view = {"theme": 1, "brand": 0, "tier": "u"}
	_style = St.pick(rng, ["lawfirm", "executive", "schoolhouse", "government", "nineties"])
	_hide_color = St.pick(rng, [Color(0.42, 0.16, 0.12), Color(0.36, 0.22, 0.14), Color(0.18, 0.27, 0.20)])
	match String(e.use):
		"cp_chamber": _chamber()
		"cp_hall": _hall()
		"cp_entry": _entry()
		"cp_stairs": _stairs()
		"cp_lobby": _lobby()
		"cp_shop": _shop()
		"cp_exhibit": _exhibit()
		"cp_visitors": _visitors()
		"cp_committee": _committee()
		"cp_office": _office()
		"cp_parlor": _parlor()
		"cp_governor": _governor()
		"cp_court": _court()
		"cp_library": _library()
		"cp_store": _store()
		"cp_break": _break_room()
		"cp_restroom": _restroom_of()
		"cp_lounge": _lounge()
		"cp_press": _press()
		"cp_dome": _dome()
	if e.use in CROWDED:
		_open_up()
	var cell: Rect2 = e.cell
	return pieces.filter(func(p): return _in_cell(cell, (p.at as Rect2).get_center()))


## Chairs that shut off a part of the room are taken out again, and then whatever nobody could get to and search.
func _open_up() -> void:
	var r := RoomReach.new()
	for k in range(1, (_e.keep as Array).size(), 2):
		r.points.append((_e.keep[k] as Rect2).get_center())
	r.setup(_box_of(), false, func(p: Vector2): return Geometry2D.is_point_in_polygon(p, _poly))
	for _round in 3:
		var strips: Array = r.cut_off(pieces.filter(func(p): return float(p.y) < 1.6 and int(p.on) < 0 and p.d.get("bump", true)).map(func(p): return p.at))[1]
		if strips.is_empty():
			break
		pieces = pieces.filter(func(p): return not _loose(p) or not strips.any(func(o): return (o as Rect2).grow(-0.05).intersects(p.at)))
	var gone := {}
	for n in pieces.size():
		var p: Dictionary = pieces[n]
		if gone.has(p.on) or (p.d.has("lb") and int(p.on) < 0 and not r.can_get_to(p.at, 0.65)):
			gone[n] = true
	pieces = range(pieces.size()).filter(func(n): return not gone.has(n)).map(func(n): return pieces[n])


static func _loose(p: Dictionary) -> bool:
	var id := String(p.d.id)
	return id == "cp_seat" or (id.contains("chair") and id != "cp_highchair") or id.contains("stool") or id.contains("guest")


## A cell's own points: on the line between two cells they belong to one of them.
static func _in_cell(cell: Rect2, p: Vector2) -> bool:
	return p.x >= cell.position.x and p.x < cell.end.x and p.y >= cell.position.y and p.y < cell.end.y


func _look_of(d: Dictionary) -> Dictionary:
	if d.id == "cp_seat":
		# All the chairs of a room are of one kind.
		if _seats.is_empty():
			_seats = Cat.look(rng, d, _style)
		return _seats
	if String(d.id).begins_with("cp_"):
		return {"back": _hide_color, "title": ""}
	if String(d.id).begins_with("o_"):
		return Cat.look(rng, d, _style)
	var l := super(d)
	if not String(d.id).begins_with("ml_") and not d.get("plain", false):
		l = Cat.look(rng, d, St.pick(rng, ["victorian", "colonial", "mission"]))
	return l


## Not in front of a window that it would hide.
func _stand(id: String, c: Vector2, side: int, clear := 0.0, size := Vector3.ZERO, more := {}) -> bool:
	var d := _design(id)
	if size == Vector3.ZERO:
		size = Cat.size(rng, d)
	var half := Vector2(size.z, size.x) * 0.5 if side % 2 == 1 else Vector2(size.x, size.z) * 0.5
	var r := Rect2(c - half, half * 2.0)
	for w: Array in _e.low:
		if maxf(size.y, d.get("tall", 0.0)) + float(d.get("hang", 0.0)) > float(w[1]) - 0.02 and (w[0] as Rect2).intersects(r):
			return false
	return super(id, c, side, clear, size, more)


## Anywhere at any angle, `y` above the floor, facing `to`.
func _face(id: String, c: Vector2, to: Vector2, y := 0.0, more := {}) -> void:
	_angled(id, c, atan2(to.x, to.y), Vector3.ZERO, more)
	pieces[-1].y = y


## The same, but only where there is room for it.
func _try(id: String, c: Vector2, to: Vector2, around := 0.28) -> bool:
	var r := Rect2(c, Vector2.ZERO).grow(around)
	if not _inside_(r) or _taken.any(func(o): return (o as Rect2).intersects(r)):
		return false
	_face(id, c, to)
	_taken.append(r)
	return true


## Papers, a screen or a typewriter on the desk that was put down last.
func _things(group: String) -> void:
	var p: Dictionary = pieces[-1]
	if String(p.d.k) != "workdesk" or p.d.has("up"):
		return
	var d := _design(group)
	var r: Rect2 = (p.at as Rect2).grow(-0.05)
	if String(p.d.get("shape", "")) == "bow":
		return
	var size := Vector3(r.size.x, 0.05, r.size.y) if int(p.side) % 2 == 0 else Vector3(r.size.y, 0.05, r.size.x)
	var l := Cat.look(rng, d, _style)
	pieces.append({"d": d, "s": size, "l": l, "at": r, "side": p.side, "y": float(p.s.y), "seed": rng.randi(), "turn": 0.0, "on": pieces.size() - 1, "place": p.place})


## All four walls of the room.
func _round_walls(ids: Array, clear := 0.9, gaps := 0.3, sides := [SOUTH, WEST, NORTH, EAST]) -> void:
	var box := _box_of()
	for side: int in sides:
		if side % 2 == 0:
			_along(ids, side, box.position.x + 0.12, box.end.x - 0.12, clear, gaps)
		else:
			_along(ids, side, box.position.y + 0.12, box.end.y - 0.12, clear, gaps)


func _corners(id: String, chance := 0.6) -> void:
	for q in _poly.size():
		var a := _poly[q]
		var b := _poly[(q + 1) % _poly.size()]
		var c := _poly[(q + 2) % _poly.size()]
		var p := b + ((a - b).normalized() + (c - b).normalized()) * 0.42
		if rng.randf() < chance and _inside_(Rect2(p, Vector2.ZERO).grow(0.3)):
			_try(id, p, Vector2(0, 1), 0.3)


## Which way is it from the room's middle to its (first) door?
func _to_door() -> Vector2:
	if (_e.keep as Array).is_empty():
		return Vector2(0, 1)
	var k: Rect2 = _e.keep[0]
	var d := k.get_center() - _box_of().get_center()
	var box := _box_of().size
	d /= box
	return Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))


static func _side_of(d: Vector2) -> int:
	for q in 4:
		if S.inward(q).dot(d) > 0.9:
			return q
	return 0


# ------------------------------------------------------------------ the chambers

## Desks in curved rows round the rostrum, two members to a desk in the House and one in the Senate, with aisles between them.
func _chamber() -> void:
	var up: float = _e.s
	var house := up > 0.0
	_hide_color = Color(0.44, 0.19, 0.13) if house else Color(0.15, 0.22, 0.42)
	var o := Vector2(0, -up * float(_e.end))
	var out := func(a: float) -> Vector2: return Vector2(sin(a), up * cos(a))
	var id := "cp_desk2" if house else "cp_desk1"
	var wide: float = 1.86 if house else 1.10
	var deep: float = float(_e.end) - 20.9 - 1.05
	var r := 6.35 if house else 6.6
	var many := 0
	while r < deep and (house or many < 38):
		for m: float in [1.0, -1.0]:
			var x := 0.62 + wide * 0.5                # along the row, from the middle aisle outwards
			var n := 0
			while true:
				var a: float = x / r
				if a > 1.30:
					break
				var p: Vector2 = o + out.call(a * m) * r
				if absf(p.x) + wide * 0.5 * cos(a) > 8.0 or r * cos(a) < 2.2:
					break
				var dir: Vector2 = out.call(a * m)
				_face(id, p, dir)
				for q in (2 if house else 1):
					var e := Vector2(dir.y, -dir.x) * ((q - 0.5) * wide * 0.5 if house else 0.0)
					_face("cp_chair", p + dir * (0.50 + rng.randf_range(-0.04, 0.10)) + e, -dir.rotated(rng.randf_range(-0.25, 0.25)))
				many += 1
				n += 1
				x += wide + 0.10 + (0.85 if n % (3 if house else 4) == 0 else 0.0)
		r += 1.72 if house else 1.85
	# On the rostrum: the Speaker or the President of the Senate, the clerks before them.
	var ahead: Vector2 = out.call(0.0)
	_face("cp_highchair", o + ahead * 1.18, ahead, 0.56)
	_face("cp_speaker", o + ahead * 2.05, -ahead, 1.80)
	for a: float in [-0.95, -0.36, 0.36, 0.95]:
		_face("cp_chair", o + (out.call(a) as Vector2) * 2.88, out.call(a), 0.56)
	# Under the galleries: where pages wait, and guests.
	for m: float in [1.0, -1.0]:
		for k in 4:
			_stand("cp_page" if k % 2 == 0 else "cp_bench", Vector2(m * 11.28, o.y + up * (2.6 + k * 3.8)), WEST if m > 0.0 else EAST, 0.6)
	for m: float in [-1.0, 1.0]:
		_stand("cp_bench", Vector2(m * 3.65, -up * 17.36), _side_of(Vector2(0, -up)), 0.6)
		_stand("o_pigeon_stand", Vector2(m * 9.9, -up * 17.32), _side_of(Vector2(0, -up)), 0.8)


# ------------------------------------------------------------------ halls

## Benches, busts and rope barriers along the walls of a corridor.
func _hall() -> void:
	var box := _box_of()
	var x_long := box.size.x > box.size.y
	var ids := ["cp_bench", "cp_bust", "plant_big", "cp_bench", "ml_trash", "cp_bust"]
	if int(_e.k) == 0:
		ids = ["cp_bench", "o_book_cart", "ml_trash", "o_file_box_2", "cp_bench", "o_wet_floor", "cp_case"]
	var from := box.position.x if x_long else box.position.y
	var to := box.end.x if x_long else box.end.y
	var n := rng.randi()
	var t := from + 1.1
	while t < to - 0.9:
		for m: int in [0, 1]:
			n += 1
			if rng.randf() < 0.42:
				continue
			var side: int = [[SOUTH, NORTH], [EAST, WEST]][0 if x_long else 1][m]
			var id: String = ids[n % ids.size()]
			var size := Cat.size(rng, _design(id))
			var c := box.get_center()
			c[0 if x_long else 1] = t
			c[1 if x_long else 0] = (box.position[1 if x_long else 0] + 0.03 + size.z * 0.5) if m == 0 else (box.end[1 if x_long else 0] - 0.03 - size.z * 0.5)
			# Red columns stand out of the walls up there.
			_stand(id, c, side, 0.5, size)
		t += 2.9


func _entry() -> void:
	var box := _box_of()
	var c := box.get_center()
	# (the way in: straight away from the rotunda)
	var d := Vector2(signf(c.x), 0) if absf(c.x) > absf(c.y) else Vector2(0, signf(c.y))
	var ground := int(_e.k) == 0
	# Whoever comes in walks through a gate, and past the guards' table.
	var x_long := absf(d.x) > 0.5
	var across := Vector2(0, 1) if x_long else Vector2(1, 0)
	var side := _side_of(d)
	_stand("cp_scanner", c + across * 0.1, side)
	_stand("cp_guard", c + across * 1.95, _side_of(across), 0.8)
	_stand("cp_rope", c - across * 1.45, side)
	_try("o_stool_high", c + across * 2.75 + d * 0.3, -across)
	_corners("plant_big", 0.4)
	_round_walls(["cp_bench", "o_lit_floor", "cp_bust", "ml_trash"] if not ground else ["cp_bench", "o_lit_floor", "o_umbrella", "ml_trash"], 0.5, 0.6)


func _stairs() -> void:
	var up := -signf(_box_of().get_center().y)
	# West of here are the flights, and the drop beside them.
	_taken.append(Rect2(-10.2, -up * 13.1 - 3.3, 9.1, 6.6))
	_stand("cp_bench", Vector2(4.4, -up * 15.85), _side_of(Vector2(0, up)), 0.6)
	_stand("cp_bust", Vector2(2.2, -up * 15.85), _side_of(Vector2(0, up)), 0.4)
	_stand("cp_bust", Vector2(8.9, -up * 15.85), _side_of(Vector2(0, up)), 0.4)
	_stand("ml_trash", Vector2(9.5, -up * 10.4), _side_of(Vector2(0, -up)), 0.4)
	_stand("plant_big", Vector2(6.6, -up * 10.5), _side_of(Vector2(0, -up)), 0.2)
	if int(_e.k) == 0:
		_stand("o_lit_floor", Vector2(3.2, -up * 10.4), _side_of(Vector2(0, -up)), 0.4)
		_stand("cp_rope", Vector2(0.4, -up * 13.0), EAST)


func _lobby() -> void:
	var box := _box_of()
	var c := box.get_center()
	_style = "executive"
	if box.size.y > 10.0:
		# The hall before the court: people waited here for a verdict.
		_round_walls(["cp_bench", "cp_bust", "cp_bench", "plant_big"], 0.7, 0.35, [WEST, EAST])
		_stand("cp_case", c + Vector2(0, 4.4), EAST)
		_stand("cp_case", c - Vector2(0, 4.4), EAST)
		return
	_stand("o_wait_table", c, SOUTH)
	_try("o_club_chair", c + Vector2(-1.3, 0.3), Vector2(1, 0), 0.42)
	_try("o_club_chair", c + Vector2(1.3, -0.3), Vector2(-1, 0), 0.42)
	_round_walls(["o_sofa_office", "cp_bench", "plant_big", "o_coat_tree"], 0.6, 0.45)


# ------------------------------------------------------------------ for visitors

func _shop() -> void:
	var box := _box_of()
	var d := _to_door()
	_format = {"goods": [K.BOOKS, K.G_CANDY, K.G_SCHOOL, K.PAPERBACKS, K.HP_TOYS], "on": ["bear", "box", "vase"]}
	var door: Rect2 = _e.keep[0]
	var side := _side_of(d)
	var in_ := door.get_center() - d * 2.4
	_taken.append(Rect2(door.get_center(), Vector2.ZERO).expand(in_).grow(0.7))
	_checkout(in_ + Vector2(-d.y, d.x) * 2.6, side)
	_round_walls(["ml_shelfwall", "ml_shelfwall", "ml_wallrack", "a_giftcards", "w_magazines"], 0.95, 0.06)
	_rows(["ml_tiers", "ml_gondola", "ml_tiers", "ml_plinth"], box.grow(-1.0), box.position.y + 1.7, 2.7, 3.0, 0.9)


func _exhibit() -> void:
	var box := _box_of()
	var c := box.get_center()
	_round_walls(["cp_tallcase", "cp_bench", "cp_tallcase", "o_board_cabinet"], 0.95, 0.25)
	if box.size.x > 6.5 and int(_e.k) == 0:
		_stand("cp_model" if c.x < 0.0 else "cp_drum", c, SOUTH, 0.8)
		if pieces.size() > 0:
			_taken.append(Rect2(c, Vector2.ZERO).grow(1.9))
	var nx := maxi(1, floori((box.size.x - 1.6) / 3.0))
	var ny := maxi(1, floori((box.size.y - 1.6) / 2.6))
	for j in ny:
		for i in nx:
			var p := c + Vector2((i - (nx - 1) * 0.5) * 3.0, (j - (ny - 1) * 0.5) * 2.6)
			_stand("cp_case" if (i + j) % 4 != 3 else "cp_drum", p, NORTH if j % 2 == 0 else SOUTH)


func _visitors() -> void:
	var box := _box_of()
	var c := box.get_center()
	var d := _to_door()
	_style = "schoolhouse"
	_stand("cp_info", c - d * (box.size.y * 0.5 - 1.75), _side_of(-d), 1.0)
	_try("o_chair_task", c - d * (box.size.y * 0.5 - 0.75), d, 0.3)
	_stand("cp_model", c + d * 0.6, _side_of(d), 0.0)
	_round_walls(["o_lit_tall", "cp_bench", "o_lit_spin", "cp_bench", "ml_trash"], 0.6, 0.25)
	_corners("plant_big", 0.5)


# ------------------------------------------------------------------ work

## A desk with somebody's chair behind it and two for guests before it. side: from the desk towards whoever sits there.
func _workplace(c: Vector2, side: int, fine: bool) -> bool:
	var d := Cat.choose(rng, "xdesk" if fine else "wdesk", 2.2, [_style])
	var size := Cat.size(rng, d, 2.2)
	if not _stand(d.id, c, side, 1.0, size):
		return false
	var into := S.inward(side)
	var across := Vector2(-into.y, into.x)
	_things("o_set_exec" if fine else "o_set_work")
	_face("o_chair_exec" if fine else St.pick(rng, ["o_chair_task", "o_chair_wood", "o_chair_conf", "o_chair_exec"]), c + into * (size.z * 0.5 + 0.36), -into.rotated(rng.randf_range(-0.4, 0.4)))
	for m: float in ([-0.45, 0.45] if fine or rng.randf() < 0.3 else [0.0]):
		if fine or rng.randf() < 0.7:
			_try("o_guest_arm" if fine else "o_guest_sled", c - into * (size.z * 0.5 + 0.52) + across * m, into.rotated(rng.randf_range(-0.2, 0.2)), 0.26)
	return true


func _office() -> void:
	var box := _box_of()
	var c := box.get_center()
	var d := _to_door()
	var nx := maxi(1, floori((box.size.x - 0.6) / 4.3))
	var ny := maxi(1, floori((box.size.y - 0.6) / 4.0))
	var many := 0
	for j in ny:
		for i in nx:
			var p := c + Vector2((i - (nx - 1) * 0.5) * (box.size.x - 1.2) / nx, (j - (ny - 1) * 0.5) * (box.size.y - 1.2) / ny)
			# The one farthest from the door has the best desk; they all look at the door.
			var fine := (p - c).dot(-d) > 0.5 and many == 0 or nx * ny == 1
			if _workplace(p, _side_of(-d), fine):
				many += 1
	if nx * ny > 2:
		_round_walls(["o_file_4", "o_lateral_3", "o_book_tall", "o_store_wood", "o_copier", "o_file_wood_4", "o_cooler", "o_cred_doors"], 0.85, 0.35)
	else:
		_round_walls(["o_cred_doors", "o_book_glass", "o_sofa_office", "o_book_tall", "o_lateral_wood", "o_file_wood_4", "bookcase_glass"], 0.85, 0.35)
	_corners("plant_big", 0.35)
	_corners("o_coat_tree", 0.3)


## Members on three sides of a table, whoever has to answer them before it, and chairs for everybody else.
func _committee() -> void:
	var box := _box_of()
	var c := box.get_center()
	var d := _to_door()
	# Along the longer side of the room, the members at the end away from the door.
	var axis := Vector2(1, 0) if box.size.x > box.size.y else Vector2(0, 1)
	if absf(d.dot(axis)) > 0.5:
		axis = d
	elif (_e.keep[0] as Rect2).get_center().dot(axis) < c.dot(axis):
		axis = -axis
	var across := Vector2(-axis.y, axis.x)
	var long := absf(box.size.dot(axis.abs()))
	var wide := absf(box.size.dot(across.abs()))
	var head := c - axis * (long * 0.5 - 1.95)
	var n := clampi(floori((wide - 2.4) / 1.6), 1, 5)
	var end := -INF
	for q in n:
		var p := head + across * (q - (n - 1) * 0.5) * 1.6
		if _stand("cp_dais", p, _side_of(-axis)):
			for m: float in [-0.4, 0.4]:
				_face("cp_chair", p - axis * 0.62 + across * m, axis.rotated(rng.randf_range(-0.3, 0.3)))
	_taken.append(Rect2(head - axis * 0.9, Vector2.ZERO).grow(0.4).expand(head - axis * 0.9 + across * n * 0.8).expand(head - axis * 0.9 - across * n * 0.8))
	var wings := long > 9.0 and wide > 6.2
	if wings:
		for m: float in [-1.0, 1.0]:
			var p := head + across * m * (n * 0.8 - 0.37) + axis * 1.42
			if _stand("cp_dais", p, _side_of(across * m)):
				for k: float in [-0.4, 0.4]:
					_face("cp_chair", p + across * m * 0.62 + axis * k, -across * m)
	var t := 3.0 if wings else 2.2
	if _stand("cp_witness", head + axis * t, _side_of(axis), 0.0):
		for m: float in [-0.45, 0.45]:
			_face("cp_chair", head + axis * (t + 0.62) + across * m, -axis)
		_taken.append(Rect2(head + axis * (t + 0.7), Vector2.ZERO).grow(0.7))
	t += 2.45
	var per := floori((wide - 3.0) / 0.62)
	while t < long - 2.9:
		for q in per:
			var x := (q - (per - 1) * 0.5) * 0.62
			if absf(x) > 0.55:
				_try("cp_seat", head + axis * (t + rng.randf_range(-0.05, 0.05)) + across * x, -axis.rotated(rng.randf_range(-0.12, 0.12)), 0.25)
		t += 0.98
	_round_walls(["o_book_law", "o_cooler", "o_coat_tree", "o_cred_long", "o_cred_buffet"], 0.8, 0.55)
	_corners("plant_big", 0.4)


func _parlor() -> void:
	var box := _box_of()
	var c := box.get_center()
	_style = "executive"
	if box.size.y < 9.0:
		# Where the Governor signs bills and meets guests: a long table under the chandelier.
		var size := Vector3(3.4, 0.76, 1.3)
		if _stand("o_conf_boat_l", c + Vector2(0.4, 0), SOUTH, 0.0, size):
			for q in 4:
				for m: float in [-1.0, 1.0]:
					_face("o_chair_exec", c + Vector2(0.4 + (q - 1.5) * 0.82, m * 1.02), Vector2(0, -m).rotated(rng.randf_range(-0.2, 0.2)))
			_taken.append(Rect2(c + Vector2(0.4, 0), Vector2.ZERO).grow_individual(1.9, 1.5, 1.9, 1.5))
		_round_walls(["o_cred_glass", "cp_bust", "tall_clock", "o_guest_tub", "o_cred_doors"], 0.5, 0.35)
	else:
		_seats_by_fire(1.0)
		_workplace(Vector2(c.x + 0.6, c.y + signf(c.y) * 2.0), _side_of(Vector2(0, signf(c.y))), true)
		_round_walls(["o_book_glass", "o_cred_glass", "cp_bust", "tall_clock", "o_cred_doors"], 0.7, 0.3)
	_corners("plant_big", 0.5)


## Sofas before the fireplace in the west wall (CapitolBuilder._fireplace).
func _seats_by_fire(up: float) -> void:
	var y := signf(_box_of().get_center().y) * 8.4
	_taken.append(Rect2(19.6, y - 1.0, 1.0, 2.0))
	_stand("o_wait_table", Vector2(21.9, y), EAST)
	_stand("o_sofa_office", Vector2(23.4, y), WEST)
	for m: float in [-1.0, 1.0]:
		_try("o_club_chair", Vector2(21.8, y + m * 1.45 * up), Vector2(0, -m), 0.42)


func _governor() -> void:
	var box := _box_of()
	var c := box.get_center()
	_style = "executive"
	_hide_color = Color(0.38, 0.14, 0.11)
	if box.size.x > 12.0:
		# The Speaker's and the majority leader's: two rooms' worth, a desk in the middle.
		_workplace(c + Vector2(0, signf(c.y) * 1.2), _side_of(Vector2(0, signf(c.y))), true)
		for m: float in [-1.0, 1.0]:
			_stand("o_sofa_office", c + Vector2(m * 5.2, 0.6), EAST if m < 0.0 else WEST, 0.5)
			_stand("o_wait_table", c + Vector2(m * 3.9, 0.6), EAST)
		_round_walls(["cp_books", "o_cred_glass", "tall_clock", "o_cred_doors", "cp_bust"], 0.7, 0.35)
		_corners("plant_big", 0.6)
		return
	var up := signf(c.y)
	_seats_by_fire(1.0)
	# The desk stands at the far end with the flags behind it.
	var desk := Vector2(c.x, up * 13.4)
	if _stand("o_desk_president", desk, _side_of(Vector2(0, up)), 1.1):
		_things("o_set_exec")
		_face("cp_highchair", desk + Vector2(0, up * 1.05), Vector2(0, -up))
		for m: float in [-0.6, 0.6]:
			_try("o_guest_tub", desk + Vector2(m, -up * 1.25), Vector2(0, up), 0.36)
	_taken.append(Rect2(c.x - 2.0, up * 15.6 - 0.6, 4.0, 1.2))
	_try("cp_globe", Vector2(20.6, up * 14.9), Vector2(1, 0), 0.45)
	_round_walls(["cp_books", "o_cred_doors", "cp_bust", "tall_clock"], 0.7, 0.35)
	_corners("plant_big", 0.4)


# ------------------------------------------------------------------ the great rooms

## Seven judges behind the bench (CapitolBuilder._court), the lawyers before it, and everybody else behind the bar.
func _court() -> void:
	_hide_color = Color(0.42, 0.14, 0.12)
	var c := 20.7
	_taken.append(Rect2(c - 4.4, -7.8, 8.8, 4.4))
	_taken.append(Rect2(14.6, -6.1, 0.8, 1.0))                # the tall clock
	for q in 7:
		_face("cp_highchair", Vector2(c + (q - 3) * 0.86, -6.32), Vector2(0, 1), 0.36)
	for m: float in [-1.0, 1.0]:
		_stand("cp_counsel", Vector2(c + m * 2.6, -1.5), SOUTH, 0.0)
		for k: float in [-0.5, 0.5]:
			_face("cp_chair", Vector2(c + m * 2.6 + k, -0.72), Vector2(0, -1).rotated(rng.randf_range(-0.25, 0.25)))
		_taken.append(Rect2(c + m * 2.6 - 1.1, -2.1, 2.2, 1.9))
	_style = "lawfirm"
	_stand("o_lectern", Vector2(c, -1.9), SOUTH)
	_stand("cp_witness", Vector2(25.6, -4.6), EAST)
	_face("cp_chair", Vector2(26.25, -4.6), Vector2(-1, 0))
	_taken.append(Rect2(c - 0.8, 1.0, 1.6, 6.8))
	_taken.append(Rect2(14.6, 1.2, 1.4, 6.6))
	for q in 4:
		_stand("cp_pew", Vector2(17.9, 3.1 + q * 1.12), NORTH, 0.0, Vector3(3.4, 1.0, 0.6))
		_stand("cp_pew", Vector2(23.4, 3.1 + q * 1.12), NORTH, 0.0, Vector3(3.4, 1.0, 0.6))
	_round_walls(["cp_books", "cp_bench", "cp_bust"], 0.5, 0.45, [WEST, SOUTH, EAST])


## Stacks along the windows, tables in the middle, the librarians' desk at the door.
func _library() -> void:
	_style = "schoolhouse"
	_hide_color = Color(0.37, 0.25, 0.16)
	# The stair up to the gallery, and the way in.
	_taken.append(Rect2(-20.4, -14.6, 3.6, 3.4))
	_taken.append(Rect2(-29.0, -0.9, 12.9, 1.8))
	_stand("cp_info", Vector2(-19.4, 3.2), WEST, 0.0)
	_try("o_chair_wood", Vector2(-20.35, 3.2), Vector2(1, 0), 0.3)
	_stand("o_card_catalog", Vector2(-19.6, -2.0), SOUTH, 0.0)
	_stand("o_card_catalog", Vector2(-20.8, -2.0), SOUTH, 0.0)
	_try("cp_globe", Vector2(-22.6, -2.2), Vector2(0, 1), 0.5)
	for m: float in [-1.0, 1.0]:
		for k in 3:
			var c := Vector2(-21.9, m * (4.9 + k * 3.7) + (0.8 if m > 0.0 else 0.0))
			if _stand("cp_reading", c, SOUTH):
				for q in 4:
					for f: float in [-1.0, 1.0]:
						if rng.randf() < 0.85:
							_face("o_guest_arm" if rng.randf() < 0.2 else "chair", c + Vector2((q - 1.5) * 0.62, f * (0.72 + rng.randf_range(0.0, 0.22))), Vector2(0, -f).rotated(rng.randf_range(-0.25, 0.25)))
				_taken.append(Rect2(c, Vector2.ZERO).grow_individual(1.4, 1.1, 1.4, 1.1))
	# Stacks stand across, their ends to the west windows.
	for q in 12:
		var y := -13.9 + q * 2.42
		if absf(y) > 1.6:
			_stand("cp_stack", Vector2(-26.9, y), SOUTH)
	_round_walls(["cp_books", "cp_books", "o_book_cart"], 0.8, 0.08, [WEST, NORTH, SOUTH])
	_round_walls(["o_flatfile_5", "cp_books"], 0.8, 0.3, [EAST])


# ------------------------------------------------------------------ behind the scenes

func _store() -> void:
	var box := _box_of()
	_style = "government"
	_round_walls(["o_shelf_archive", "o_shelf_steel", "o_file_4", "o_file_box_wall", "o_store_steel", "o_shelf_archive"], 0.85, 0.12)
	_rows(["o_shelf_archive", "o_file_box_wall", "o_shelf_steel", "o_paper_boxes_4"], box.grow(-1.3), box.position.y + 1.9, 1.75, 2.0, 0.85)


func _break_room() -> void:
	var box := _box_of()
	var c := box.get_center()
	_round_walls(["o_vending_snacks", "o_vending_drinks", "o_vending_coffee"], 0.9, 0.2, [NORTH])
	_round_walls(["fridge_top", "base_2", "base_sink", "base_2", "microwave_cart"], 0.9, 0.0, [SOUTH])
	_round_walls(["o_locker_6", "o_recycle_station", "o_locker_4", "o_notice"], 0.8, 0.3, [EAST, WEST])
	for i in maxi(1, floori((box.size.x - 2.6) / 2.4)):
		for j in maxi(1, floori((box.size.y - 3.0) / 2.4)):
			_cinema_seats(c + Vector2((i - (maxi(1, floori((box.size.x - 2.6) / 2.4)) - 1) * 0.5) * 2.4, (j - (maxi(1, floori((box.size.y - 3.0) / 2.4)) - 1) * 0.5) * 2.4), 4, rng.randf_range(-0.2, 0.2))


func _restroom_of() -> void:
	var d := _to_door()
	var side := _side_of(d)
	# Stalls at the wall across from the door, basins on one side.
	var box := _box_of()
	if box.size.x > box.size.y:
		_along(["m_stall"], SOUTH, box.position.x + 0.4, box.end.x - 0.4, 0.9, 0.0)
		_along(["m_washstand", "m_washstand", "m_urinal", "m_restroom_bin"], NORTH, box.position.x + 0.4, box.end.x - 0.4, 0.9, 0.0)
	else:
		_along(["m_stall"], side, box.position.y + 0.4, box.end.y - 0.4, 0.9, 0.0)
		_along(["m_washstand", "m_restroom_bin"], SOUTH, box.position.x + 0.4, box.end.x - 0.4, 0.9, 0.0)


func _lounge() -> void:
	var box := _box_of()
	var c := box.get_center()
	_style = "executive"
	_hide_color = Color(0.44, 0.19, 0.13) if c.y < 0.0 else Color(0.15, 0.22, 0.42)
	for q in 4:
		var p := c + Vector2((q - 1.5) * 5.0, 0)
		if _stand("o_wait_table", p, SOUTH):
			for m: float in [-1.0, 1.0]:
				_try("o_club_chair", p + Vector2(m * 1.25, 0.1), Vector2(-m, 0), 0.40)
			_stand("o_sofa_office", p + Vector2(0, 1.25), NORTH)
	_round_walls(["cp_phones", "o_locker_wood", "o_pigeon_wall", "o_cooler", "cp_bench", "o_coat_tree", "o_cred_buffet"], 0.8, 0.25)
	_corners("plant_big", 0.5)


func _press() -> void:
	var box := _box_of()
	var c := box.get_center()
	_style = "nineties"
	# Desks back to back, or one row of them where the room is narrow.
	var deep := box.size.y > 6.0
	var d := Vector2(0, -signf(_to_door().y) if absf(_to_door().y) > 0.5 else 1.0)
	var n := floori((box.size.x - 3.0) / 1.34)
	for q in n:
		var x := c.x + (q - (n - 1) * 0.5) * 1.34
		if q % 5 == 4:
			continue
		for m: float in [-1.0, 1.0] if deep else [d.y]:
			if _stand("cp_pressdesk", Vector2(x, c.y + m * 0.34), _side_of(Vector2(0, m))):
				_face("o_chair_task", Vector2(x + 0.1, c.y + m * 1.02), Vector2(0, -m).rotated(rng.randf_range(-0.6, 0.6)))
	_try("cp_camera", c + Vector2(-9.6, 0.9), Vector2(1, 0), 0.4)
	_try("cp_camera", c + Vector2(9.7, -0.8), Vector2(-1, 0), 0.4)
	_round_walls(["cp_phones", "o_file_4", "o_vending_coffee", "o_shelf_steel", "o_copier", "o_board_pin"], 0.8, 0.3)


## Somebody has been living up there, under the lantern.
func _dome() -> void:
	_face("steamer_trunk", Vector2(-2.0, 1.3), Vector2(0.8, -0.5))
	_face("crate_wood", Vector2(-2.5, -0.2), Vector2(1, 0.2))
	_face("footlocker", Vector2(-1.2, -2.2), Vector2(0.3, 1))
	_face("bucket", Vector2(0.3, 2.6), Vector2(0, -1))
	_face("o_fold_chair", Vector2(1.4, -2.1), Vector2(-0.6, 0.8))
