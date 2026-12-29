class_name AirportRooms
extends RefCounted
## What is where inside the buildings of an airport (see Airports): halls with small rooms along their walls, rows of hangars side by
## side, and the rooms of offices, flight schools and lounges for pilots, which HospitalRooms divides.

## Uses that are one big room ("u" in the data), and what that is.
const HALLS := {"front": "ap_ticket", "land": "ap_land", "whole": "ap_whole", "claim": "ap_claim", "security": "ap_security", "food": "ap_court", "lounge": "ap_waiting", "gates": "ap_gates",
	"ramp": "ap_bags", "hangar": "ap_hangar", "freight": "ap_cargo", "museum": "ap_museum", "row": "ap_tunit"}
## What stands along the walls of each, the most important first; again from the second list as long as there is room.
const BLOCKS := {
	"front": [["ap_rest", "ap_shop", "ap_ops", "office"], ["office", "ap_store", "ap_ops"]],
	"land": [["ap_rest", "ap_shop", "ap_ops", "office", "ap_food"], ["office", "ap_store"]],
	"whole": [["ap_rest", "ap_ops", "office", "ap_store"], ["office"]],
	"claim": [["ap_rest", "office", "ap_store"], ["office", "ap_rest"]],
	"security": [["ap_rest", "office", "ap_crew"], ["office", "ap_store"]],
	"food": [["ap_food", "ap_rest", "ap_bar", "ap_shop", "ap_food"], ["ap_food", "ap_shop", "ap_bar", "ap_rest"]],
	"lounge": [["ap_rest", "ap_lounge", "ap_shop", "ap_bar"], ["ap_food", "ap_rest", "ap_shop", "ap_lounge"]],
	"gates": [["ap_rest", "ap_shop", "ap_food", "ap_bar"], ["ap_rest", "ap_food", "ap_shop", "ap_crew", "ap_lounge"]],
	"ramp": [["ap_crew", "ap_rest", "ap_store", "office"], ["ap_store", "office"]],
	"hangar": [["office", "ap_rest", "ap_store", "ap_crew"], ["ap_store", "office", "ap_class"]],
	"freight": [["office", "ap_rest", "ap_crew"], ["office", "ap_store"]],
	"museum": [["ap_shop", "ap_rest", "ap_class", "office"], ["ap_store"]],
	"row": [[], []],
}
## How wide such a room is, from - to.
const SIZES := {"ap_rest": [3.2, 5.2], "ap_shop": [6.0, 11.0], "ap_food": [6.0, 9.5], "ap_bar": [7.0, 11.0], "ap_lounge": [8.0, 14.0], "ap_ops": [4.2, 6.5], "office": [3.4, 5.2], "ap_store": [3.0, 5.0],
	"ap_crew": [4.6, 7.0], "ap_class": [6.0, 9.0]}

## The rooms of the others, as HospitalRooms.UNITS.
const UNITS := {
	"ap_front": [["ap_pilots", "ap_plan", "ap_rest"], ["office", "ap_ops"]],
	"pilots": [["ap_pilots", "ap_plan", "ap_rest"], ["office", "ap_class", "ap_store"]],
	"ap_offices": [["ap_rest", "ap_meeting"], ["office", "office", "ap_store"]],
	"school": [["ap_class", "ap_sim", "ap_plan"], ["office", "ap_class"]],
	"ap_store": [["ap_store"], ["ap_store", "ap_store", "office"]],
}
## What a role needs to fit: [area, shorter side].
const LEAST := {"ap_pilots": [11.0, 2.9], "ap_plan": [8.0, 2.5], "ap_class": [14.0, 3.2], "ap_sim": [11.0, 2.9], "ap_meeting": [13.0, 3.0], "ap_ops": [8.0, 2.4], "ap_rest": [4.5, 1.7]}
const SMALL := ["ap_store", "ap_rest", "ap_store"]
const PASSED := ["ap_hall", "ap_plan", "ap_hall", "ap_hall"]
const BOOK := {"units": UNITS, "least": LEAST, "small": SMALL, "passed": PASSED, "wide": {}, "in": {"main": "ap_fbo"}, "start": "ap_hall", "hall": "ap_hall", "else": ["ap_offices", "office"], "reach": 5.0}


## The cells of a storey that is one hall.
static func hall(b: Dictionary, planner: FloorPlanner, region: Rect2, front: int, stair: Dictionary, k: int) -> Array:
	var use := Airports.use_of(b, k)
	if use == "row" and b.hosp.w.has("e"):
		return _row(b, planner, region, front)
	var out := [FloorPlanner.cell(region, HALLS[use], front, {"hub": true, "big": true})]
	for e: Array in _blocks(b, planner, use, stair, k):
		out.append(FloorPlanner.cell(e[0], e[1], front, {"big": true}))
	return out


## Hangars side by side, as wide as each other: doors in one wall or, turn by turn, in both.
static func _row(b: Dictionary, planner: FloorPlanner, region: Rect2, front: int) -> Array:
	var out := []
	var q := int(b.hosp.w.e[0][0])
	var n := maxi(int(b.hosp.w.get("nu", 1)), 1)
	var a: Vector2 = planner.ring[q]
	var c: Vector2 = planner.ring[(q + 1) % planner.ring.size()]
	var x := 0 if absf(c.x - a.x) > absf(c.y - a.y) else 1
	for i in n:
		var p := lerpf(a[x], c[x], float(i) / n)
		var r := lerpf(a[x], c[x], float(i + 1) / n)
		var lo := minf(p, r) if i > 0 and i < n - 1 else (region.position[x] if minf(p, r) < minf(a[x], c[x]) + 0.1 else minf(p, r))
		var up := maxf(p, r) if i > 0 and i < n - 1 else (region.end[x] if maxf(p, r) > maxf(a[x], c[x]) - 0.1 else maxf(p, r))
		var rect := region
		rect.position[x] = lo
		rect.size[x] = up - lo
		out.append(FloorPlanner.cell(rect, "ap_tunit", front, {"unit": i, "hub": true, "big": true}))
	return out


## Rooms along the straight walls of a hall: [[rectangle, role], ...]. Not where somebody comes in, not at gates, stairs and planes, and not
## so many that the hall is gone.
static func _blocks(b: Dictionary, planner: FloorPlanner, use: String, stair: Dictionary, k: int) -> Array:
	var h: Dictionary = b.hosp.h
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([h.x, h.y0, b.hosp.id.get_slice("_", 4), b.hosp.id, k])
	var ring := planner.ring
	var area := absf(InteriorBuilder._signed_area(ring))
	var narrow := minf(planner.up.x - planner.lo.x, planner.up.y - planner.lo.y)
	var free: float = {"hangar": 7.5, "freight": 7.0, "museum": 7.0}.get(use, 6.0)
	if area < 130.0 or narrow < 8.0:
		return []
	# What stays as it is.
	var keep: Array[Rect2] = []
	for d: Dictionary in planner.doors:
		if (int(d.low) > 0 if k == 0 else int(d.high) == 0) and (d.has("link") or k > 0):
			continue
		var wide := maxf(float(d.get("bay", 0.0)) * 0.5 + 0.5, 1.7)
		var into: Vector2 = d.in
		var side := Vector2(-into.y, into.x)
		var deep := 7.0 if d.has("link") or not d.get("use", "") in ["bays", "back"] else 4.0
		var r := Rect2(d.c - side * wide, Vector2.ZERO)
		for p: Vector2 in [d.c + side * wide, d.c - side * wide + into * deep, d.c + side * wide + into * deep]:
			r = r.expand(p)
		keep.append(r)
	if k == 0:
		keep.append_array(planner.no_stairs)
	if not stair.is_empty():
		keep.append((stair.room as Rect2).merge(stair.hall if stair.has("hall") and stair.hall is Rect2 and (stair.hall as Rect2).size != Vector2.ZERO else stair.room).grow(1.4))
	var walls := []
	var turn := 1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var e := (c - a).normalized()
		if a.distance_to(c) < 5.0 or absf(e.x) < 0.995 and absf(e.y) < 0.995:
			continue
		walls.append({"a": a, "e": e, "in": Vector2(-e.y, e.x) * turn, "n": a.distance_to(c), "last": []})
	if walls.is_empty():
		return []
	walls.sort_custom(func(p, q): return p.n > q.n)
	var most: float = area * float({"food": 0.36, "gates": 0.30, "lounge": 0.32, "hangar": 0.20, "freight": 0.18, "museum": 0.2, "whole": 0.36}.get(use, 0.27))
	var count := clampi(int(area / 95.0), 2, 14) if not use in ["hangar", "freight", "museum"] else clampi(int(area / 200.0), 1, 5)
	var list: Array = BLOCKS[use][0].duplicate()
	while list.size() < count and not BLOCKS[use][1].is_empty():
		list.append_array(BLOCKS[use][1])
	list.resize(mini(list.size(), count))
	var deep := clampf((narrow - free) * 0.5 if use != "hangar" else narrow * 0.24, 2.6, 6.2)
	deep = minf(deep, clampf(narrow * 0.3, 2.6, 6.2))
	var out := []
	var taken := 0.0
	var at := rng.randi() % maxi(1, mini(walls.size(), 2))
	for n in list.size():
		var role: String = list[n]
		var size: Array = SIZES[role]
		var wide := rng.randf_range(size[0], size[1])
		var far := deep if role in ["ap_shop", "ap_food", "ap_bar", "ap_lounge", "ap_class", "ap_crew"] else minf(deep, 4.4)
		var done := false
		for s: float in [1.0, 0.8, 0.62]:
			var w := maxf(wide * s, float(size[0]))
			if taken + w * far > most:
				continue
			for i in walls.size():
				var wall: Dictionary = walls[(at + i) % walls.size()]
				var r := _place(planner, wall, w, far, keep, out)
				if r.size == Vector2.ZERO:
					continue
				out.append([r, role])
				taken += r.get_area()
				done = true
				break
			if done:
				break
		if n % 2 == 1:
			at += 1
	return out


## A free place for one: beside the last on the wall, or a good way off.
static func _place(planner: FloorPlanner, wall: Dictionary, wide: float, deep: float, keep: Array[Rect2], others: Array) -> Rect2:
	if wide > float(wall.n) + 0.05:
		return Rect2()
	var best := Rect2()
	var best_score := -INF
	var e: Vector2 = wall.e
	var steps := int((float(wall.n) - wide) / 0.5) + 1
	for i in steps + 1:
		var s := minf(i * 0.5, float(wall.n) - wide)
		var p: Vector2 = wall.a + e * s
		var r := Rect2(p, Vector2.ZERO).expand(p + e * wide).expand(p + (wall.in as Vector2) * deep).expand(p + e * wide + (wall.in as Vector2) * deep)
		if keep.any(func(o): return o.intersects(r)):
			continue
		var score := 0.0
		var ok := true
		for o: Array in others:
			var other: Rect2 = o[0]
			if other.grow(-0.02).intersects(r):
				ok = false
				break
			if other.grow(0.03).intersects(r):
				score += 3.0
			elif other.grow(2.6).intersects(r):
				ok = false
				break
		if not ok or not planner.rect_inside(r.grow(-0.06)):
			continue
		# In a corner nobody misses the room.
		if s < 0.3 or s > float(wall.n) - wide - 0.3:
			score += 2.0
		# The hall goes on in front of it.
		var front := Rect2(p + (wall.in as Vector2) * (deep + 0.05), Vector2.ZERO).expand(p + e * wide + (wall.in as Vector2) * (deep + 3.1))
		front = front.grow(-0.02)
		if not planner.rect_inside(front) or others.any(func(o): return (o[0] as Rect2).intersects(front)):
			continue
		if score > best_score:
			best_score = score
			best = r
	return best


## Gives the rooms of floor k their use: those of a hall have it already.
static func name_rooms(rooms: Dictionary, planner: FloorPlanner, b: Dictionary, k: int) -> void:
	HospitalRooms.name_rooms(rooms, planner, b, k, BOOK)
	if k < 2:
		return
	# (Every floor above the first has the rooms of the first.)
	var use := Airports.use_of(b, k)
	var was := Airports.use_of(b, 1)
	if use == was or not HALLS.has(was):
		return
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if m.role == HALLS[was]:
			m.role = HALLS.get(use, "ap_waiting")
