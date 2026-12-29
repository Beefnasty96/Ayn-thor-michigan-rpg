class_name ApartmentRooms
extends RefCounted
## Lays out the flats on both sides of a corridor (FloorPlanner.corridor_layout), and on the ground floor of a building of
## apartments the rooms everybody uses: mailboxes, laundry, gym, office. A flat is a studio, or has a bedroom or two of its own:
##
##      corridor
##   ┌────────┬───┬──────┬───┐
##   │kitchen │way│ bath │clo│      The way in and the living room are one L-shaped room. Rooms of a flat
##   ├─ ── ───┘   ├─────┴───┤      have the same "flat"; only the one with "entry" has a door to the corridor.
##   │ living     │ bedroom │      Every other flat is the other way round, so that baths are back to back.
##   └── windows ─┴─────────┘
##
## The widths a building aims for depend on its level (Apartments): shabby ones are small, fancy ones have two bedrooms.

const WIDE := [6.7, 8.6, 10.6]
const HALL := [1.6, 1.7, 1.9]
const NARROW_HALL := 1.5           ## in buildings that aren't deep
const ENTRY := 1.5
const DEEP := 4.7                  ## shallower ones are studios
const SHALLOW := 3.95              ## ... but for wide ones: kitchen, bath and living room beside a bedroom that goes all the way through
const ONE := 6.1                   ## from this width a bedroom, from TWO two
const TWO := 9.8


## Tells the planner how wide its flats and corridors are to be.
static func measure(planner: FloorPlanner, apt: Dictionary) -> void:
	planner.apt = apt
	planner.room_w = WIDE[apt.level]
	var deep := planner.up.y - planner.lo.y
	if deep < 2.0 * DEEP + NARROW_HALL and deep >= 2.0 * SHALLOW + NARROW_HALL and apt.level > 0:
		planner.room_w = 9.4
	planner.hall_w = HALL[apt.level] if planner.up.y - planner.lo.y > 13.0 else NARROW_HALL


## The cells of floor k (0, or 1 for all above).
static func cells(layout: Dictionary, k: int, door: Vector2, planner: FloorPlanner) -> Array:
	var out := []
	var shared := _shared(layout, door, planner) if k == 0 else {}
	for c: Dictionary in layout.cells:
		c = c.duplicate()
		if int(c.get("n", -1)) < 0:
			if String(c.role).begins_with("corridor"):
				c.role = "corridor_apartment"
			out.append(c)
		elif shared.has(int(c.n)):
			_split(out, c, shared[int(c.n)], door)
		else:
			_flat(out, c, planner)
	return out


static func _flat(out: Array, c: Dictionary, planner: FloorPlanner) -> void:
	var r: Rect2 = c.rect
	var w := r.size.x
	var d := r.size.y
	var id := int(c.n)
	# Where the outside wall has corners in it, the rooms are laid out as if all of it stood as far in as the innermost part;
	# those with windows go on to the wall.
	var full := d
	while d >= SHALLOW and w >= ONE and not planner.rect_inside(Rect2(r.position + Vector2(0.35, 0.35 if int(c.front) == 0 else full - d + 0.35), Vector2(w - 0.7, d - 0.7))):
		d -= 0.5
	var flat_one := d < DEEP and d >= SHALLOW and w >= 8.4
	if w < ONE or d < DEEP and not flat_one:
		# One room, with a bathroom in the corner by the corridor, leaving room for the way in.
		var n := out.size()
		c.role = "apartment"
		out.append(c)
		if w >= 3.9 and full >= 4.6:
			var x := r.position.x if id % 2 == 0 else r.end.x - 2.0
			var y := r.position.y if int(c.front) == 0 else r.end.y - 2.3
			out.append(FloorPlanner.cell(Rect2(x, y, 2.0, 2.3), "bathroom", c.front, {"of": n}))
		return
	var part := func(role: String, u0: float, u1: float, d0: float, d1: float, more := {}) -> void:
		var x := r.position.x + u0 if id % 2 == 0 else r.end.x - u1
		if d1 >= d:
			d1 = full
		var y := r.position.y + d0 if int(c.front) == 0 else r.end.y - d1
		more["flat"] = id
		out.append(FloorPlanner.cell(Rect2(x, y, u1 - u0, d1 - d0), role, c.front, more))
	if flat_one:
		var bed := clampf(w * 0.34, 2.9, 4.0)
		var n := out.size()
		var tub := w - bed
		part.call("living", 0.0, tub, 2.0, d, {"entry": true})
		part.call("living", tub - 3.6, tub - 2.0, 0.0, 2.0, {"entry": true, "as": n})
		part.call("kitchen", 0.0, tub - 3.6, 0.0, 2.0)
		part.call("bathroom", tub - 2.0, tub, 0.0, 2.0)
		part.call("bedroom", tub, w, 0.0, d)
		return
	var band := clampf(d * 0.36, 2.15, 2.7)
	var two := w >= TWO
	var left := clampf(w * 0.29, 2.8, 3.6) if two else 0.0             # the second bedroom's width
	var cook := clampf((w - left) * 0.34, 2.35, 3.1)
	var way := left + cook + ENTRY
	var bath := 2.1
	var rest := w - way - bath
	if rest < 1.35:
		bath += rest
		rest = 0.0
	var right := maxf(way - ENTRY + 1.05, w - clampf(w * 0.28, 2.7, 3.6) if two else clampf(w * 0.55, 3.3, w - 2.7))
	var living := out.size()
	part.call("living", left, right, band, d, {"entry": true})
	part.call("kitchen", left, left + cook, 0.0, band)
	part.call("bathroom", way, way + bath, 0.0, band)
	if rest > 0.0:
		part.call("closet", way + bath, w, 0.0, band)
	part.call("bedroom", right, w, band, d)
	if two:
		part.call("bathroom" if int(planner.apt.get("level", 1)) == Apartments.FANCY else "closet", 0.0, left, 0.0, band)
		part.call("bedroom", 0.0, left, band, d)
	# (A step past the others, so that it still leads into the living room when that wall has to move for a window.)
	part.call("living", left + cook, way, 0.0, band + 1.15, {"entry": true, "as": living})


## Which of the rooms by the corridor on the ground floor are for everybody, the nearest to the door first:
## number -> [[use, width (0: the rest)], ...] from the side of the door on.
static func _shared(layout: Dictionary, door: Vector2, planner: FloorPlanner) -> Dictionary:
	if not planner.apt.get("own", false) or int(planner.look.floors) < 2 and int(layout.count) < 6 or int(layout.count) < 4:
		return {}
	var near := []
	for c: Dictionary in layout.cells:
		if int(c.get("n", -1)) >= 0:
			var r: Rect2 = c.rect
			if r.size.x >= 3.2 and r.size.y >= 3.2 and planner.rect_inside(r.grow(-0.35)):
				near.append([door.distance_to(door.clamp(r.position, r.end)), int(c.n), r.size.x])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var plans: Array = [
		[[["ax_mail", 3.2], ["ax_laundry", 0.0]], [["ax_junk", 0.0]]],
		[[["ax_lobby", 4.4], ["ax_laundry", 0.0]], [["ax_office", 3.8], ["ax_gym", 0.0]]],
		[[["ax_lobby", 6.6], ["ax_office", 0.0]], [["ax_gym", 0.0]], [["ax_club", 0.0]]]][planner.apt.level]
	var most := 1 + int(int(layout.count) >= 9) + int(int(layout.count) >= 14)
	var out := {}
	for n in mini(mini(plans.size(), most), near.size()):
		out[near[n][1]] = plans[n]
	return out


static func _split(out: Array, c: Dictionary, uses: Array, door: Vector2) -> void:
	var r: Rect2 = c.rect
	var from_low := absf(door.x - r.position.x) <= absf(door.x - r.end.x)
	if uses.size() > 1 and r.size.x - float(uses[0][1]) < 3.0:
		uses = [uses[0]]
	var u := 0.0
	for n in uses.size():
		var w: float = uses[n][1] if n < uses.size() - 1 else r.size.x - u
		var one := c.duplicate()
		one.role = uses[n][0]
		one.rect = Rect2(r.position.x + u if from_low else r.end.x - u - w, r.position.y, w, r.size.y)
		out.append(one)
		u += w
