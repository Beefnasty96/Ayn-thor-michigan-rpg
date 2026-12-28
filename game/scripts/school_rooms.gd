class_name SchoolRooms
extends RefCounted
## What is where inside a school's wing (see Schools): the lobby at the main door, classrooms along the corridors, the
## youngest nearest to it, and between them the rooms each school has once or twice. The ways to the other wings are
## HospitalRooms'.

## Rooms from the data, by their name there: [role, best size in square meters, smallest, shorter side at least].
const ROOMS := {
	"office": ["sc_office", 34.0, 12.0, 2.9], "principal": ["office", 20.0, 7.0, 2.3], "nurse": ["sc_nurse", 28.0, 9.0, 2.6], "boys": ["sc_boys", 26.0, 7.0, 2.4], "girls": ["sc_girls", 26.0, 7.0, 2.4],
	"cafe": ["sc_cafe", 190.0, 40.0, 5.0], "kitchen": ["sc_kitchen", 64.0, 18.0, 3.4], "library": ["sc_library", 128.0, 30.0, 4.4], "lockers": ["sc_lockers", 60.0, 18.0, 3.2], "art": ["sc_art", 64.0, 22.0, 3.8],
	"music": ["sc_music", 64.0, 22.0, 3.8], "band": ["sc_band", 128.0, 34.0, 4.8], "computer": ["sc_computer", 60.0, 18.0, 3.4], "lounge": ["sc_lounge", 40.0, 11.0, 2.8], "science": ["sc_science", 64.0, 26.0, 4.2],
	"shop": ["sc_shop", 128.0, 32.0, 4.6], "homeec": ["sc_homeec", 64.0, 24.0, 4.0], "weights": ["sc_weights", 64.0, 22.0, 3.8], "auto": ["sc_auto", 128.0, 40.0, 5.6], "salon": ["sc_salon", 64.0, 18.0, 3.4],
	"nursing": ["sc_nursing", 64.0, 22.0, 3.6], "weld": ["sc_weld", 64.0, 22.0, 3.6], "kinder": ["sc_kinder", 64.0, 22.0, 3.8], "therapy": ["sc_therapy", 60.0, 18.0, 3.4], "sensory": ["sc_sensory", 28.0, 9.0, 2.6],
	"store": ["sc_store", 28.0, 5.0, 1.8], "janitor": ["sc_janitor", 20.0, 4.0, 1.6],
}
## Those that take several rooms of a row, on the lowest floor.
const WIDE := {"cafe": 3, "library": 2, "band": 2, "shop": 2, "auto": 2}
## Those that only want half of one.
const HALF := ["office", "nurse", "store", "sensory", "lounge"]
const THROUGH := ["sc_lobby", "sc_cafe", "sc_library", "sc_gym", "sc_lounge", "sc_hall"]
const LOBBY_REACH := 5.2


## Cells of a corridor layout on floor k (1: every floor above the first).
static func cells(layout: Dictionary, k: int, b: Dictionary, planner: FloorPlanner) -> Array:
	var out := []
	for c: Dictionary in layout.cells:
		c = c.duplicate()
		if int(c.get("n", -1)) >= 0:
			c.role = "classroom"
		out.append(c)
	var corridors: Array = out.filter(func(c): return c.fixed and not c.has("cross")).map(func(c): return c.rect)
	var more := []
	var here := Schools.rooms_on(b.hosp.w, k)
	if k == 0:
		for d: Dictionary in planner.doors:
			if d.get("use", "") == "main":
				var hall := HospitalRooms._hall_at(out, d, layout.stair, LOBBY_REACH)
				if hall.size != Vector2.ZERO:
					more.append(FloorPlanner.cell(hall, "sc_lobby", FloorPlanner.side_of(d.in), {"hub": true, "big": true}))
		for what: String in WIDE:
			if what in here:
				HospitalRooms._widen(out, ROOMS[what][0], WIDE[what], more)
	_halve(out, here, planner)
	for d: Dictionary in planner.doors:
		if d.has("link") and (d.low == 0 if k == 0 else d.high > 0):
			var way := HospitalRooms._way_from(d, corridors)
			if way.size != Vector2.ZERO and not more.any(func(c): return (c.rect as Rect2).encloses(way)):
				out.append(FloorPlanner.cell(way, HospitalRooms.corridor_role(out), 0, {"hub": true, "as": 0, "fixed": true, "cross": true}))
	return out + more


## Restrooms, the nurse and store rooms don't need as much as a class: two in the place of one.
static func _halve(out: Array, here: PackedStringArray, planner: FloorPlanner) -> void:
	var rooms: Array = out.filter(func(c): return int(c.get("n", -1)) >= 0 and c.role == "classroom")
	if rooms.size() < 3:
		return
	var small := 3 if rooms.size() > 5 else 2       # both restrooms, the janitor
	for what in here:
		small += 1 if what in HALF else 0
	var pairs := clampi(ceili(small * 0.5), 1, maxi(1, rooms.size() / 3))
	var door: Vector2 = planner.doors[0].c
	var mid := (planner.lo + planner.up) * 0.5
	for n in pairs:
		# The first pair in the middle, the others near the door.
		var to := mid if n == 0 else door
		var best := {}
		var near := INF
		for c: Dictionary in rooms:
			var r: Rect2 = c.rect
			if r.size.x < 6.2 or r.size.y < 2.6 or c.has("half"):
				continue
			var far := r.get_center().distance_to(to)
			if far < near:
				near = far
				best = c
		if best.is_empty():
			return
		var r: Rect2 = best.rect
		best["half"] = n
		best.rect = Rect2(r.position, Vector2(r.size.x * 0.5, r.size.y))
		var other := best.duplicate()
		other.rect = Rect2(r.position + Vector2(r.size.x * 0.5, 0), Vector2(r.size.x * 0.5, r.size.y))
		out.append(other)


## Gives the rooms of a storey just solved their use on floor k: it is in "role".
static func name_rooms(rooms: Dictionary, planner: FloorPlanner, b: Dictionary, k: int) -> void:
	var hosp: Dictionary = b.hosp
	var here := Array(Schools.rooms_on(hosp.w, k))
	var list := []
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if m.has("was"):
			m.role = m.was                     # as solved: the floors share their rooms
		else:
			m["was"] = m.role
		if m.role == "stair":
			continue
		if String(m.role).begins_with("corridor"):
			m.role = "sc_hall"
		elif planner._cells[m.cell].has("big"):
			for what: String in here:
				if ROOMS[what][0] == m.role:
					here.erase(what)
					break
		elif m.start and k == 0 and hosp.use.has("main") and rooms.size() > 3 and float(m.area) < 90.0:
			m.role = "sc_lobby"
		else:
			list.append(m)
	if list.is_empty():
		return
	list.sort_custom(func(m, n): return HospitalRooms._order(m, planner) < HospitalRooms._order(n, planner))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([hosp.id, k])
	var door: Vector2 = planner.doors[0].c
	var given := {}
	for i in list.size():
		if _passed(list[i], planner, k):
			given[i] = "sc_hall" if float(list[i].area) < 34.0 or here.is_empty() else ""
	if "office" in here:
		here.append("principal")
	if list.size() > 2:
		here.append_array(["boys", "girls"])
	if list.size() > 5:
		here.append("janitor")
	here.sort_custom(func(m, n): return float(ROOMS[m][1]) > float(ROOMS[n][1]))
	for what: String in here:
		if given.size() >= list.size() - (1 if list.size() < 4 else 0):
			break
		var want: Array = ROOMS[what]
		var best := -1
		var most := -INF
		for i in list.size():
			var m: Dictionary = list[i]
			var box: Rect2 = m.box
			if given.has(i) and (given[i] != "" or not want[0] in THROUGH) or float(m.area) < float(want[2]) or minf(box.size.x, box.size.y) < float(want[3]):
				continue
			if what == "janitor" and float(m.area) > 34.0:
				continue
			var score := -absf(float(m.area) - float(want[1])) * (0.5 if float(m.area) > float(want[1]) else 0.35)
			if what in ["office", "principal", "nurse"]:
				score -= box.get_center().distance_to(door) * 0.6
			elif what in ["boys", "girls"]:
				score -= box.get_center().distance_to((planner.lo + planner.up) * 0.5) * 0.3
			else:
				score += rng.randf() * 9.0
			if score > most:
				most = score
				best = i
		if best >= 0:
			given[best] = want[0]
	var age := Schools.grades(hosp.w, k)
	for i in list.size():
		var m: Dictionary = list[i]
		var size := minf(m.box.size.x, m.box.size.y)
		if given.get(i, "") != "":
			m.role = given[i]
		elif given.has(i):
			m.role = "sc_hall"
		elif float(m.area) < 7.5 or size < 2.0:
			m.role = "sc_janitor" if i % 3 == 0 else "sc_store"
		elif float(m.area) < 21.0 or size < 3.4:
			m.role = ["office", "sc_store", "sc_group", "sc_group"][rng.randi() % 4]
		else:
			m.role = class_for(roundi(lerpf(age[0], age[1], (i + 0.5) / list.size())))


## The classroom of a grade.
static func class_for(grade: int) -> String:
	if grade <= 0:
		return "sc_kinder"
	return "sc_class1" if grade <= 2 else ("sc_class2" if grade <= 5 else ("sc_class3" if grade <= 8 else "sc_class4"))


## Is an opening to another wing in this room, or the only way to another room?
static func _passed(m: Dictionary, planner: FloorPlanner, k: int) -> bool:
	return HospitalRooms._passed(m, planner, k)
