class_name OfficeFurnish
extends HomeFurnish
## Decides what stands where in offices, and in the office behind a shop, in a clinic or a police
## station. A company has a taste of its own, and its rooms have different uses: somebody's own
## office, cubicles, a meeting room, a break room, a file room and so on. How a room is filled from
## the designs of FurnitureOffice, and checked, is HomeFurnish's.

const OFFICE_ROLES := ["office", "reception", "foyer", "closet"]

## Rooms every company needs, the first ones first: [use, best size in m², from how many rooms on].
const SPECIAL := [["meeting", 24.0, 3], ["boss", 26.0, 4], ["break", 20.0, 4], ["copy", 14.0, 6], ["files", 15.0, 7], ["server", 10.0, 8], ["meeting", 32.0, 9],
	["huddle", 11.0, 10], ["own", 28.0, 11], ["supply", 9.0, 12], ["lounge", 24.0, 13], ["training", 36.0, 14], ["boss", 22.0, 16], ["files", 18.0, 18],
	["break", 18.0, 20], ["copy", 12.0, 22], ["huddle", 12.0, 23], ["meeting", 22.0, 26], ["supply", 10.0, 30], ["training", 34.0, 34]]
## At least this big: [m², shorter side].
const LEAST := {"meeting": [10.5, 2.75], "boss": [12.0, 2.8], "break": [8.0, 2.2], "training": [24.0, 3.9], "cubicles": [15.0, 2.7], "bench": [13.0, 2.6],
	"lounge": [11.0, 2.7], "design": [15.0, 2.9], "law": [12.0, 2.8], "files": [6.0, 2.0], "copy": [6.5, 2.1], "server": [5.0, 1.9], "huddle": [7.0, 2.3],
	"supply": [4.0, 1.7], "shared": [13.0, 2.6]}
const CUBICLES := ["corporate", "government", "nineties", "budget_office"]
const BENCHES := ["startup", "loft", "nordic", "glassy", "disco"]

## What rooms called offices are in other buildings, one after the other.
const ELSEWHERE := {
	"clinic": ["private", "private", "files", "private", "break", "shared", "supply", "private", "copy", "private", "meeting"],
	"police": ["shared", "private", "evidence", "files", "break", "shared", "meeting", "private", "copy"],
	"school": ["shared", "private", "copy", "break", "supply", "private"],
	"hospital": ["private", "files", "break", "private", "supply", "shared"],
	"bank": ["work", "boss", "files", "break", "private", "copy"],
	"church": ["private", "shared", "files", "supply"],
	"library": ["private", "copy", "break"],
	"lobby": ["work", "files", "break"],
}
const SHOP := ["manager", "break", "files", "supply"]
const TASTES := {
	"police": ["government", "tanker", "budget_office", "nineties"], "school": ["schoolhouse", "government", "nineties", "tanker"],
	"clinic": ["budget_office", "nineties", "corporate", "nordic", "government", "glassy"], "hospital": ["budget_office", "nineties", "government"],
	"bank": ["corporate", "executive", "lawfirm", "glassy", "disco"], "church": ["schoolhouse", "budget_office", "lawfirm", "nineties"],
	"library": ["schoolhouse", "government", "nordic"], "fire_station": ["government", "tanker", "budget_office"],
	"store": ["budget_office", "tanker", "government", "nineties"], "grocery": ["budget_office", "government", "nineties"],
	"auto_service": ["tanker", "budget_office", "government", "loft"],
}


# ------------------------------------------------------------------ companies

## The taste of a company: like HomeFurnish.household(), and the designs it bought many of.
static func company(seed_: int, kind: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var style: String = St.pick(r, TASTES.get(kind, St.OFFICES))
	var taste: Dictionary = St.STYLES[style]
	var second: String = St.pick(r, taste.near)
	var kitchen := Cat.look(r, Cat.design("base_2"), St.pick(r, [style, second, "budget_office", "corporate"]))
	var top: Array = St.pick(r, WORKTOPS)
	kitchen.top = Color(top[1], top[0] / 255.0)
	kitchen.crown = 0.0
	kitchen.ov = 0.0
	var same := {}
	for group: String in ["taskchair", "confchair", "guest", "stackchair", "confplain", "otrash", "cubicle", "overhead", "pedestal", "benchdesk", "wdesk", "wdeskwall", "smalldesk",
			"vfile", "lateral", "filerow", "traintable", "breaktable", "panel", "panelhigh", "panellow", "beam", "obook", "server"]:
		same[group] = Cat.choose(r, group, INF, [style, second]).id
	var cloth := Color(St.pick(r, taste.seat), int(St.pick(r, taste.seat_skin)) / 255.0)
	return {"style": style, "second": second, "finish": St.pick(r, taste.body), "steel": St.pick(r, taste.steel), "kitchen": kitchen, "same": same,
		"panel": Color(St.pick(r, taste.panel), int(St.pick(r, taste.panel_skin)) / 255.0), "cloth": cloth,
		"frame": St.colour(St.pick(r, ["grey_steel", "charcoal_steel", "beige_steel", "silver_steel", "black_steel"])),
		"app": St.pick(r, ["app_white", "app_white", "app_black", "stainless", "almond"]), "full": r.randf_range(0.65, 1.0), "kids": false, "seed": seed_,
		"cell": r.randf_range(1.66, 1.98), "tall": r.randf_range(0.0, 1.0), "bins": r.randf() < 0.7, "low": r.randf() < 0.25}


## What every room is used for. rooms: as for HomeFurnish.assign(), with "of": the kind of building
## (or of the shop in it).
static func assign_offices(rooms: Array, seed_: int) -> void:
	var on_floor := {}
	for e: Dictionary in rooms:
		on_floor[e.k] = int(on_floor.get(e.k, 0)) + 1
	var firms := {}
	for e: Dictionary in rooms:
		# A company to a floor, unless the floors are small.
		var key := hash([seed_, e.of, e.k if int(on_floor[e.k]) > 5 else 0])
		e["home"] = key
		e["seed"] = hash([key, e.k, e.room.id, e.room.role])
		if not firms.has(key):
			firms[key] = []
		firms[key].append(e)
	for key: int in firms:
		_assign_firm(firms[key], key)


static func _assign_firm(rooms: Array, key: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = key
	var kind: String = rooms[0].of
	var style: String = company(key, kind).style
	var left := []
	for e: Dictionary in rooms:
		if Hospital.own_room(String(e.get("use", ""))) or String(e.get("use", "")).begins_with("ax_"):
			continue                             # see HospitalFurnish and those of the other sets
		if e.get("use", "") == "office":
			left.append(e)                       # one in a hospital: the same room may be something else upstairs
			continue
		if String(e.room.role).left(3) in ["vv_", "dl_"]:
			e["use"] = e.room.role               # see VulvaleanFurnish, DealerFurnish
			continue
		match String(e.room.role):
			"mf_dining", "mf_kitchen", "mf_cooler", "mf_stock", "mf_crew", "mf_office", "mf_restroom": e["use"] = e.room.role     # see McFatFurnish
			"wd_sales", "wd_lounge", "wd_back", "wd_vault", "wd_grow", "wd_dry", "wd_stock", "wd_crew", "wd_office", "wd_restroom": e["use"] = e.room.role     # see WeedFurnish
			"gp_sales", "gp_hall", "gp_smith", "gp_armory", "gp_ammo", "gp_range", "gp_class", "gp_bench", "gp_pledges", "gp_odd", "gp_loans", "gp_crew", "gp_office", "gp_restroom":
				e["use"] = e.room.role           # see GunPawnFurnish
			"am_back", "am_cooler", "am_crew", "am_office", "am_restroom": e["use"] = e.room.role     # see AllMartFurnish
			"library": e["use"] = "lb_hall"      # see LibraryFurnish
			"reception": e["use"] = "reception"
			"foyer": e["use"] = "entry"
			"closet": e["use"] = St.pick(r, ["janitor", "coats", "storage", "janitor"])
			_: left.append(e)
	if not kind in ["office", "commercial"]:
		var list: Array = ELSEWHERE.get(kind, SHOP)
		left.sort_custom(func(a, b): return a.room.area > b.room.area)
		for n in left.size():
			var use: String = list[n % list.size()] if n < list.size() * 2 else "private"
			left[n]["use"] = use if use != "work" and _fits(left[n].room, use) else _work(r, left[n].room, style)
		return
	var count := left.size()
	for e: Array in SPECIAL:
		if count < int(e[2]):
			break
		var use: String = e[0]
		if use == "own":
			use = {"lawfirm": "law", "executive": "law", "schoolhouse": "law", "tanker": "design", "startup": "design", "loft": "design", "nordic": "design",
				"disco": "design"}.get(style, "lounge")
		var best := -1
		var best_score := -INF
		for n in left.size():
			if _fits(left[n].room, use):
				var score := -absf(log(float(left[n].room.area) / float(e[1]))) + r.randf() * 0.35
				if score > best_score:
					best_score = score
					best = n
		if best >= 0:
			left.pop_at(best)["use"] = use
	for e: Dictionary in left:
		e["use"] = _work(r, e.room, style)


static func _fits(room: RoomSurvey, use: String) -> bool:
	var least: Array = LEAST.get(use, [0.0, 0.0])
	return room.area >= float(least[0]) and minf(room.box.size.x, room.box.size.y) >= float(least[1])


## A room people work in.
static func _work(r: RandomNumberGenerator, room: RoomSurvey, style: String) -> String:
	var roll := r.randf()
	var use := "private"
	if room.area < 18.0:
		use = "private" if roll < 0.6 else ("shared" if not style in BENCHES else "bench")
	elif style in CUBICLES:
		use = "cubicles" if roll < 0.62 else ("shared" if roll < 0.82 else "private")
	elif style in BENCHES:
		use = "bench" if roll < 0.62 else ("shared" if roll < 0.80 else "private")
	else:
		use = "shared" if roll < 0.55 else ("private" if roll < 0.88 else "cubicles")
	if use == "private" and room.area > 38.0:
		use = "cubicles"
	return use if _fits(room, use) else "private"


# ------------------------------------------------------------------ what HomeFurnish asks

func _taste(e: Dictionary) -> Dictionary:
	return company(e.home, e.of)


func _fixed(group: String) -> bool:
	return super(group) or group in ["cubicle", "benchdesk", "overhead", "frontdesk", "return", "traintable", "conf"]


func _choose(group: String, most_w := INF) -> Dictionary:
	if home.same.has(group) and rng.randf() < 0.88:
		var d := Cat.design(home.same[group])
		if float(d.w[0]) <= most_w:
			return d
	return Cat.choose(rng, group, most_w, [home.style, home.second])


func _look(d: Dictionary, own := false) -> Dictionary:
	var x := rng.randf()
	var main := own or x < 0.76
	var style: String = home.style if main else (home.second if x < 0.95 else String(St.pick(rng, St.OFFICES)))
	var finish := ""
	if d.get("steel", false):
		finish = home.steel if main or rng.randf() < 0.5 else ""
	elif main and rng.randf() < 0.85:
		finish = home.finish
	var l := Cat.look(rng, d, style, finish, home.app)
	l["panel"] = home.panel
	l["frame"] = home.frame
	if rng.randf() < 0.85 and not d.get("cushions", false):
		l["cloth"] = home.cloth if String(d.k) == "swivel" or int(roundf(home.cloth.a * 255.0)) != K.CHAIR_MESH else Color(home.cloth, K.CLOTH / 255.0)
	if l.has("cloth") and int(roundf(l.cloth.a * 255.0)) == K.FLOWERS:
		l.cloth.a = K.TWEED / 255.0           # that is for homes
	return l


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"private": _private(false)
		"boss": _private(true)
		"shared": _shared()
		"cubicles": _cubicles()
		"bench": _open_office()
		"meeting": _meeting()
		"huddle": _huddle()
		"break": _break_room()
		"copy": _copy_room()
		"files": _file_room()
		"server": _server_room()
		"supply": _supply_room()
		"training": _training()
		"lounge": _lounge()
		"design": _design_studio()
		"law": _law_library()
		"evidence": _evidence()
		"manager": _manager()
		"reception": _reception()
		"entry": _entry()
		_: _cupboard(e.use)


# ------------------------------------------------------------------ helpers

## How far a wall is from the nearest door.
func _from_door(w: Dictionary) -> float:
	var out := 9.0
	for p: Vector2 in s.reach.points:
		out = minf(out, S.seen_from(w, Rect2(p, Vector2.ZERO))[2])
	return out


func _short() -> float:
	return minf(s.box.size.x, s.box.size.y)


## Middle of the space for one's knees, along a desk.
static func _knee(d: Dictionary, w: float) -> float:
	var left := String(d.get("left", "")) != ""
	var right := String(d.get("right", "")) != ""
	if left == right:
		return w * 0.5
	var ped := minf(float(d.get("ped", 0.40)), w * 0.44)
	return (ped + w) * 0.5 if left else (w - ped) * 0.5


## A chair at the side of piece n where one sits. tuck: how far it is pushed under.
func _seat_at(n: int, group: String, tuck := 0.16, spin := 0.45) -> int:
	if n < 0:
		return -1
	var p: Dictionary = pieces[n]
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	var side := (int(p.side) + 2) % 4
	var look := _look(d)
	for back: float in [0.0, -0.10, 0.12]:
		var c: Vector2 = (p.at as Rect2).get_center() + right * (float(p.get("knee", _knee(p.d, p.s.x))) - float(p.s.x) * 0.5) + f * (float(p.s.z) * 0.5 + size.z * 0.5 - tuck + back)
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var turn := rng.randf_range(-spin, spin)
		if _seat(d, size, look, Rect2(c - sz * 0.5, sz), side, turn, p.at) >= 0:
			return pieces.size() - 1
	return -1


## Put down a chair if nothing but `under` (its table) is there and people still get past.
func _seat(d: Dictionary, size: Vector3, look: Dictionary, r: Rect2, side: int, turn: float, under := Rect2()) -> int:
	var t := _turned(r, turn)
	if not s.holds(t) or _blocked.any(func(b): return b.intersects(r)) or _solids.any(func(b): return b != under and b.intersects(r)) or not _way_past(t):
		return -1
	return _put(d, size, look, r, side, 0.0, -1, turn)


## What lies on a desk: papers, a screen and so on, and perhaps something to look through.
func _things_on(n: int, group := "deskset", trays := 0.45) -> void:
	if n < 0:
		return
	var p: Dictionary = pieces[n]
	if String(p.d.k) != "workdesk" or p.d.get("carrel", false):
		return
	var x0 := 0.05
	var x1 := float(p.s.x) - 0.05
	var z0 := 0.03 if String(p.d.get("shape", "")) != "bow" else float(p.s.z) * 0.20
	var knee: float = p.get("knee", _knee(p.d, p.s.x))
	var on_left := knee > float(p.s.x) * 0.5 or (knee == float(p.s.x) * 0.5 and rng.randf() < 0.5)
	for e: Array in [["desktop", trays], ["deskprinter", 0.14 if float(p.s.x) > 1.45 else 0.0]]:
		if rng.randf() > float(e[1]) or x1 - x0 < 1.0 or p.d.has("up"):
			continue
		var d := _choose(e[0], 0.46)
		var size := Cat.size(rng, d, 0.46)
		if size.z > float(p.s.z) - z0 - 0.02 or size.x > absf((x0 if on_left else x1) - knee) - 0.10:
			continue
		_on_top_at(n, d, size, _look(d), x0 if on_left else x1 - size.x, z0 + rng.randf_range(0.0, 0.08))
		if on_left:
			x0 += size.x + 0.05
		else:
			x1 -= size.x + 0.05
		on_left = not on_left
	if x1 - x0 > 0.45 and rng.randf() < 0.94:
		var d := _choose(group)
		var l := _look(d)
		l["knee"] = knee - x0
		_on_top_at(n, d, Vector3(x1 - x0, 0.05, float(p.s.z) - z0 - 0.03), l, x0, z0)


## Something small on the floor right beside a desk.
func _beside(n: int, group: String, chance := 1.0) -> int:
	if n < 0 or rng.randf() > chance:
		return -1
	var p: Dictionary = pieces[n]
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	for e: float in ([-1.0, 1.0] if rng.randf() < 0.5 else [1.0, -1.0]):
		var c: Vector2 = (p.at as Rect2).get_center() + right * e * (float(p.s.x) * 0.5 + size.x * 0.5 + 0.05) + f * (float(p.s.z) * 0.5 - size.z * 0.5 - rng.randf_range(0.0, 0.12))
		var sz := Vector2(size.x, size.z) if int(p.side) in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b.intersects(r)) and _way_past(r, d.has("lb")):
			return _put(d, size, _look(d), r, p.side)
	return -1


## A desk standing free in the room with its back to a wall far from the door, `behind` meters
## from it, so that whoever sits there sees who comes in. Returns its number, or -1.
func _floating(group: String, behind: float, before := 0.7) -> int:
	var list := []
	for w: Dictionary in s.walls:
		if float(w.t1) - float(w.t0) > 1.9:
			list.append([minf(_from_door(w), 6.0) * 0.5 + rng.randf() * 0.8 + (0.4 if not w.windows.is_empty() else 0.0), w])
	list.sort_custom(func(a, b): return a[0] > b[0])
	for _try in 3:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		for e: Array in list:
			var w: Dictionary = e[1]
			for o: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5]:
				var t := (float(w.t0) + float(w.t1) - size.x) * 0.5 + o
				if t < float(w.t0) + 0.02 or t + size.x > float(w.t1) - 0.02:
					continue
				var r := S.strip(w, t, t + size.x, behind, behind + size.z)
				var zone := S.strip(w, t + 0.02, t + size.x - 0.02, 0.02, behind)
				if not s.holds(S.strip(w, t, t + size.x, 0.02, behind + size.z + before)) or not _clear(r) or not _clear(zone) or not _way_past(r, d.has("lb")):
					continue
				var n := _put(d, size, _look(d, true), r, (int(w.side) + 2) % 4)
				pieces[n]["behind"] = w
				pieces[n]["bt"] = t + size.x * 0.5
				return n
	return -1


## A second, narrower desk at a right angle to a desk that stands free, on the side without drawers.
func _return(n: int) -> void:
	var p: Dictionary = pieces[n]
	var left := String(p.d.get("left", "")) != ""
	var right := String(p.d.get("right", "")) != ""
	if left and right or float(p.s.x) < 1.45 or String(p.d.get("shape", "")) != "":
		return
	var e := 1.0 if left or (not right and rng.randf() < 0.5) else -1.0
	var d := _choose("return")
	var size := Cat.size(rng, d)
	size.x = minf(size.x, float(S.seen_from(p.behind, p.at)[2]) - 0.02)
	size.y = p.s.y
	if size.x < 0.85:
		return
	if e < 0.0:
		# Its drawers belong at the far end.
		d = d.duplicate()
		d["left"] = d.right
		d.erase("right")
	var f := S.inward(p.side)
	var along := Vector2(f.y, -f.x)
	var c: Vector2 = (p.at as Rect2).get_center() + along * e * (float(p.s.x) - size.z) * 0.5 + f * (float(p.s.z) + size.x) * 0.5
	var sz := Vector2(size.z, size.x) if int(p.side) in [0, 2] else Vector2(size.x, size.z)
	var r := Rect2(c - sz * 0.5, sz)
	var side := 0
	while S.inward(side).distance_to(along * -e) > 0.1:
		side += 1
	if s.holds(r) and _clear(_shrunk(r)) and _way_past(r, true):
		_put(d, size, p.l, r, side)
		var knee := size.z + maxf(0.38, (float(p.s.x) - size.z - (0.40 if left or right else 0.0)) * 0.5)
		p["knee"] = knee if e < 0.0 else float(p.s.x) - knee


static func _shrunk(r: Rect2) -> Rect2:
	return r.grow(-0.01)


## Chairs in front of a desk, for whoever comes to see somebody.
func _guests(n: int, count: int, group := "guest") -> void:
	var p: Dictionary = pieces[n]
	var d := _choose(group)
	var look := _look(d)
	var size := Cat.size(rng, d)
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	for q in count:
		var x := (float(q) - (count - 1) * 0.5) * (size.x + 0.22) + rng.randf_range(-0.06, 0.06)
		var c: Vector2 = (p.at as Rect2).get_center() + right * x - f * (float(p.s.z) * 0.5 + size.z * 0.5 + rng.randf_range(0.18, 0.32))
		var sz := Vector2(size.x, size.z) if int(p.side) in [0, 2] else Vector2(size.z, size.x)
		_seat(d, size, look, Rect2(c - sz * 0.5, sz), p.side, rng.randf_range(-0.25, 0.25))


## A table with chairs round it, as near the middle as it goes. Returns its number, or -1.
##   near: spots to try; without: the middle of the room, then round it
func _table(groups: Array, chair: String, room := 0.38, things := "tableset", near: Array = [], look := {}) -> int:
	var long_x := s.box.size.x >= s.box.size.y
	if near.is_empty():
		for o: Vector2 in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7),
				Vector2(-0.7, -0.7), Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
			near.append(s.box.get_center() + o)
	for group: String in groups:
		for _try in 3:
			var d := _choose(group)
			var size := Cat.size(rng, d)
			var turned_ := long_x if rng.randf() < 0.92 else not long_x
			var sz := Vector2(size.x, size.z) if turned_ else Vector2(size.z, size.x)
			if sz.x > s.box.size.x - 1.5 or sz.y > s.box.size.y - 1.5:
				continue
			for c: Vector2 in near:
				var r := Rect2(c - sz * 0.5, sz)
				if not _clear(r.grow(room)) or not _way_past(r):
					continue
				var n := _put(d, size, look if not look.is_empty() else _look(d), r, 0 if turned_ else 3)
				var set_ := _choose(things)
				_on_top_at(n, set_, Vector3(size.x, 0.05, size.z), _look(set_), 0.0, 0.0)
				_chairs_at(n, chair)
				return n
	return -1


func _chairs_at(n: int, group: String) -> void:
	var p: Dictionary = pieces[n]
	var table: Rect2 = p.at
	var d := _choose(group)
	var look := _look(d)
	var size := Cat.size(rng, d)
	var round_: bool = String(p.d.get("shape", "")) == "round"
	for side in 4:
		var a := 0 if side in [0, 2] else 1
		var length := table.size[a]
		var many := maxi(1, int((length - 0.12) / (size.x + 0.08))) if not round_ else 1
		if not round_ and a == (1 if int(p.side) in [0, 2] else 0):
			many = mini(many, 1)          # one at the head of a table
		for q in many:
			var t := table.position[a] + length * (q + 0.5) / many - size.x * 0.5
			var out := size.z * rng.randf_range(0.52, 0.66) if rng.randf() < 0.8 else size.z + rng.randf_range(0.0, 0.2)
			var w := {"side": side, "at": (table.position[1 - a] - out if side in [0, 3] else table.end[1 - a] + out)}
			if rng.randf() < 0.94:
				_seat(d, size, look, S.strip(w, t, t + size.x, 0.0, size.z), side, rng.randf_range(-0.12, 0.12) if out < size.z else rng.randf_range(-0.5, 0.5), table)


## Spots on a grid all over the room, in any order.
func _anywhere() -> Array:
	var out := []
	var nx := int(s.box.size.x / 0.5)
	var ny := int(s.box.size.y / 0.5)
	for j in range(1, ny):
		for i in range(1, nx):
			out.append(s.box.position + Vector2(i, j) * 0.5)
	return _shuffle(out)


func _shuffle(a: Array) -> Array:
	for n in range(a.size() - 1, 0, -1):
		var q := rng.randi() % (n + 1)
		var x: Variant = a[n]
		a[n] = a[q]
		a[q] = x
	return a


## Chairs side by side along a wall. Returns how many.
func _chair_row(group: String, most: int) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var look := _look(d)
	var best := []
	for w: Dictionary in s.walls:
		for x: Array in _spans(w, size.z + 0.05, 0.0, 0.84, 0.55):
			if best.is_empty() or float(x[1]) - float(x[0]) > float(best[1][1]) - float(best[1][0]):
				best = [w, x]
	if best.is_empty():
		return 0
	var room := float(best[1][1]) - float(best[1][0])
	var n := mini(most, int(room / (size.x + 0.07)))
	var t := float(best[1][0]) + (room - n * (size.x + 0.07)) * rng.randf()
	var done := 0
	for q in n:
		if _seat(d, size, look, S.strip(best[0], t, t + size.x, 0.05, 0.05 + size.z), best[0].side, 0.0) >= 0:
			done += 1
		t += size.x + 0.07
	return done


## A sofa with a low table and chairs across from it.
func _sitting(sofa: String) -> bool:
	var n := _add(sofa, 1.0, "middle", [], {}, 0.4)
	if n < 0:
		return false
	var p: Dictionary = pieces[n]
	var mid := float(p.t) + float(p.s.x) * 0.5
	var d := _choose("ocoffee")
	var size := Cat.size(rng, d)
	var z := float(p.s.z) + rng.randf_range(0.36, 0.46)
	var r := S.strip(p.wall, mid - size.x * 0.5, mid + size.x * 0.5, z, z + size.z)
	if _room_for(r, d.has("lb")):
		_put(d, size, _look(d), r, (int(p.wall.side) + 2) % 4)
		z += size.z
	var c := _choose("loungechair")
	var cs := Cat.size(rng, c)
	var look := _look(c)
	z += rng.randf_range(0.35, 0.5)
	for e: float in [-0.5, 0.5]:
		var t := mid + e * (cs.x + 0.25)
		if rng.randf() < 0.75:
			_seat(c, cs, look, S.strip(p.wall, t - cs.x * 0.5, t + cs.x * 0.5, z, z + cs.z), (int(p.wall.side) + 2) % 4, rng.randf_range(-0.2, 0.2))
	return true


## Hang something in the middle of one wall, if there is room.
func _hang_at(w: Dictionary, group: String) -> int:
	for _try in 3:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var y: float = d.get("hang", 1.1)
		if y + size.y > s.height - 0.06:
			continue
		for x: Array in _spans(w, size.z, y, y + size.y, 0.0):
			if float(x[1]) - float(x[0]) > size.x:
				var t := clampf((float(w.t0) + float(w.t1) - size.x) * 0.5, x[0], float(x[1]) - size.x)
				if not _doorway(w, t, t + size.x):
					return _against(w, t, d, size, _look(d), y)
	return -1


## What offices have on their walls.
func _walls(pictures := 2) -> void:
	_hang("opicture", rng.randi_range(0, pictures))
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0)
	if rng.randf() < 0.25:
		_hang("paperwall", 1, false)


# ------------------------------------------------------------------ rooms to work in

## Somebody's own office.
func _private(boss: bool) -> void:
	var cred := rng.randf() < (0.9 if boss else 0.4)
	var fine: bool = boss or home.style in ["executive", "lawfirm"]
	var n := -1
	if _short() > 2.5 and s.area > 8.5:
		n = _floating("xdesk" if fine else "wdesk", (0.54 if cred else 0.0) + rng.randf_range(0.92, 1.08))
		if n < 0:
			cred = false
			n = _floating("wdesk", 0.95, 0.5)
	if n >= 0:
		var p: Dictionary = pieces[n]
		if not cred and rng.randf() < 0.5:
			_return(n)
		_seat_at(n, "bosschair" if fine else "taskchair")
		_things_on(n, "execset" if fine and rng.randf() < 0.7 else "deskset", 0.35)
		if cred:
			var tall: bool = p.behind.windows.is_empty() and rng.randf() < 0.55
			var d := _choose("credwall" if tall else "cred")
			var size := Cat.size(rng, d)
			var t := clampf(float(p.bt) - size.x * 0.5, float(p.behind.t0), maxf(float(p.behind.t1) - size.x, float(p.behind.t0)))
			if _fits_wall(p.behind, t, size) and _way_past(S.strip(p.behind, t, t + size.x, 0.0, size.z + 0.01), true):
				_against(p.behind, t, d, size, _look(d, true), 0.0, 0.01)
		_guests(n, 2 if boss or rng.randf() < 0.55 else 1)
		_beside(n, "otrash", 0.7)
		_beside(n, "ofloor", 0.12)
		if boss and rng.randf() < 0.45:
			_rug("rug", (p.at as Rect2).get_center(), int(p.side) in [0, 2])
	else:
		for group: String in ["wdeskwall", "smalldesk", "smalldesk"]:
			n = _add(group, 1.0, "middle")
			if n >= 0:
				break
		_seat_at(n, "taskchair")
		_things_on(n)
		_beside(n, "otrash", 0.8)
		if s.area > 9.0:
			_chair_row("guest", 1)
	if boss:
		if s.area > 24.0 and rng.randf() < 0.7:
			_sitting("osofasmall")
		if s.area > 28.0 and rng.randf() < 0.5:
			_table(["huddle"], "guest", 0.35, "tableset", _anywhere())
		_add_all([["obook", 0.9], ["lawbook", 0.7 if fine and home.style != "corporate" else 0.0], ["cred", 0.4], ["osafe", 0.35], ["obook", 0.4], ["minifridge", 0.25]])
		_add("oplant", 0.8, "corner")
		_add("ocoats", 0.5, "corner")
		_hang("certificate", rng.randi_range(1, 3))
	else:
		_add_all([["files", 0.95], ["obook", 0.85], ["files", 0.4], ["ostore", 0.35], ["obook", 0.3], ["archive", 0.35], ["bag", 0.35], ["lateral", 0.3], ["osafe", 0.10],
			["comfort", 0.15], ["shred", 0.12]])
		_add("oplant", 0.5, "corner")
		_add("ocoats", 0.3, "corner")
		_hang("certificate", 2 if rng.randf() < 0.35 else 0)
		_hang("smallboard", 1 if rng.randf() < 0.45 else 0)
		_hang("oshelfwall", 1 if rng.randf() < 0.3 else 0)
		_hang("coathooks", 1 if rng.randf() < 0.2 else 0, false)
	if home.style in ["schoolhouse", "lawfirm"]:
		_seat_at(_add("rolltop", 0.25), "taskchair")
	_add("bag", 0.2)
	_walls(2)


## Rows of places to work, back to back in the middle of the room or along its walls. spec:
##   group: of the desks    cell: width of a place   deep: of desk and chair
##   screen: group of the partitions behind the desks, or ""    sides: how far they come out between
##   neighbours, or 0    height: of the partitions, 0..1    bins: cupboards over the desks
## Returns the numbers of the desks.
func _stations(spec: Dictionary) -> Array:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var cross := s.box.size[1 - a]
	var deep: float = spec.deep
	var rows := int((cross - 0.95) / (2.0 * deep + 0.95))
	var out := []
	if rows >= 1 and (cross > 6.2 or rng.randf() < 0.6):
		var aisle := (cross - rows * 2.0 * deep) / (rows + 1)
		for q in rows:
			var c := s.box.position[1 - a] + aisle * (q + 1) + deep * (2 * q + 1)
			var ends := {"t0": s.box.position[a], "t1": s.box.end[a], "windows": [], "line": true}
			var one := ends.merged({"side": 0 if a == 0 else 3, "at": c + 0.03})
			var two := ends.merged({"side": 2 if a == 0 else 1, "at": c - 0.03})
			var starts := _station_row(one, spec, [], out)
			_station_row(two, spec, starts, out)
	else:
		var walls := s.walls.filter(func(w): return (int(w.side) in [0, 2]) == (a == 0) and float(w.t1) - float(w.t0) > float(spec.cell) + 0.1)
		walls.sort_custom(func(x, y): return _from_door(x) > _from_door(y))
		for n in walls.size():
			if n > 0 and cross < 2.0 * deep + 0.95 and s.whole:
				break
			_station_row(walls[n], spec, [], out)
	for n: int in out:
		_seat_at(n, spec.get("chair", "taskchair"))
		_things_on(n, "deskset", spec.get("trays", 0.4))
	return out


## One row. starts: where the places of the row behind it are. Returns where these are.
func _station_row(w: Dictionary, spec: Dictionary, starts: Array, out: Array) -> Array:
	var cell: float = spec.cell
	var had := []
	if not starts.is_empty():
		for t: float in starts:
			if _station(w, t, spec, out):
				had.append(t)
		return had
	# Begin at the end away from the door.
	var middle := (float(w.t0) + float(w.t1)) * 0.5
	var door := middle
	if not s.reach.points.is_empty():
		door = S.seen_from(w, Rect2(s.reach.points[0], Vector2.ZERO))[0]
	var dir := 1.0 if door > middle else -1.0
	var t := float(w.t0) + 0.07 if dir > 0.0 else float(w.t1) - 0.07 - cell
	while t > float(w.t0) + 0.01 and t + cell < float(w.t1) - 0.01:
		if _station(w, t, spec, out):
			had.append(t)
			t += dir * (cell + 0.06)
		else:
			t += dir * 0.16
	return had


func _station(w: Dictionary, t: float, spec: Dictionary, out: Array) -> bool:
	var cell: float = spec.cell
	var place := S.strip(w, t, t + cell, 0.005, spec.deep)
	if not _clear(place):
		return false
	var mark := _mark()
	var d := _choose(spec.group)
	var size := Cat.size(rng, d)
	size.x = clampf(cell - 0.02, float(d.w[0]), float(d.w[1]) + 0.1)
	if size.x > cell:
		return false
	var n := _put(d, size, _look(d, true), S.strip(w, t + (cell - size.x) * 0.5, t + (cell + size.x) * 0.5, 0.005, 0.005 + size.z), w.side)
	var tall := 0.0
	if String(spec.screen) != "":
		var pd := _choose(spec.screen)
		var pl := _look(pd, true)
		tall = lerpf(pd.h[0], pd.h[1], spec.height)
		if w.has("line"):
			_screen(pd, pl, tall, S.strip(w, t - 0.03, t + cell + 0.03, -0.06, 0.0), w.side)
		if float(spec.sides) > 0.0:
			for x: float in [t - 0.06, t + cell]:
				if x > float(w.t0) + 0.05 and x + 0.06 < float(w.t1) - 0.05:
					_screen(pd, pl, tall, S.strip(w, x, x + 0.06, 0.0, spec.sides), (int(w.side) + 1) % 4)
	if not s.reach.is_open(_solids, _must, _open):
		_undo(mark)
		return false
	_zones.append(place)
	pieces[n]["place"] = [w, t]
	out.append(n)
	# A cupboard on the partition, or on a wall without a window.
	if spec.get("bins", false) and rng.randf() < 0.85:
		var free: bool = tall > 1.52 if w.has("line") else not w.windows.any(func(x): return float(x[0]) < t + cell and float(x[1]) > t)
		if free:
			var b := _choose("overhead", size.x)
			var bs := Cat.size(rng, b, size.x)
			_on_top_at(n, b, bs, _look(b, true), (size.x - bs.x) * rng.randf(), 0.0, 1.19)
	return true


func _screen(d: Dictionary, look: Dictionary, h: float, r: Rect2, side: int) -> void:
	if not s.holds(r) or _blocked.any(func(b): return b.intersects(r)) or pieces.any(func(p): return (p.at as Rect2).get_center().distance_to(r.get_center()) < 0.05 and p.d.k == "partition"):
		return
	var long := maxf(r.size.x, r.size.y)
	_put(d, Vector3(long, h, minf(r.size.x, r.size.y)), look, r, side)


## Small things by the chair of a place in a row.
func _by_the_chair(n: int, group: String, chance: float) -> void:
	if rng.randf() > chance:
		return
	var p: Dictionary = pieces[n]
	var w: Dictionary = p.place[0]
	var t: float = p.place[1]
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var cell := float(home.cell)
	for x: float in _shuffle([t + 0.03, t + cell - size.x - 0.03]):
		var r := S.strip(w, x, x + size.x, float(p.s.z) + 0.05, float(p.s.z) + 0.05 + size.z)
		if s.holds(r) and not _solids.any(func(b): return b.intersects(r)) and not _blocked.any(func(b): return b.intersects(r)) and _way_past(r, d.has("lb")):
			_put(d, size, _look(d), r, w.side)
			return


func _cubicles() -> void:
	var group := "panelhigh" if home.bins else ("panellow" if home.low else "panel")
	var desks := _stations({"group": "cubicle", "cell": home.cell, "deep": 1.52, "screen": group, "sides": rng.randf_range(1.25, 1.48) if group != "panellow" else 1.1,
		"height": home.tall, "bins": home.bins})
	if desks.is_empty():
		_shared()
		return
	for n: int in desks:
		_by_the_chair(n, "otrash", 0.6)
		_by_the_chair(n, "bag", 0.12)
		_by_the_chair(n, "ofloor", 0.08)
	_add_all([["lateral", 0.7], ["files", 0.6], ["ostore", 0.4], ["copyside", 0.3], ["orecycle", 0.35], ["archive", 0.4], ["shred", 0.2], ["ocooler", 0.2], ["bigbin", 0.2]])
	_printer(0.35)
	_add("oplant", 0.5, "corner")
	_hang("whiteboard", 1 if rng.randf() < 0.35 else 0, false)
	_walls(2)


## Long tables with a low screen between those who sit across from each other.
func _open_office() -> void:
	home.cell = rng.randf_range(1.38, 1.62)
	var desks := _stations({"group": "benchdesk", "cell": home.cell, "deep": 1.38, "screen": "panellow" if rng.randf() < 0.7 else "", "sides": 0.0, "height": rng.randf(), "trays": 0.2})
	if desks.is_empty():
		_shared()
		return
	for n: int in desks:
		_by_the_chair(n, "pedestal", 0.45)
		_by_the_chair(n, "otrash", 0.25)
		_by_the_chair(n, "bag", 0.2)
	_add_all([["olocker", 0.4], ["obook", 0.6], ["ostore", 0.4], ["cred_low", 0.5], ["orecycle", 0.5], ["booth", 0.35 if s.height > 2.4 else 0.0], ["osofasmall", 0.3], ["easel", 0.4],
		["lateral", 0.3], ["ocooler", 0.15]])
	_printer(0.25)
	_add("oplant", 0.8, "corner")
	_add("oplant", 0.4, "corner")
	_hang("whiteboard", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wallscreen", 1 if rng.randf() < 0.2 else 0, false)
	_walls(2)


## A few desks in one room.
func _shared() -> void:
	var n := 0
	if s.area > 17.0 and rng.randf() < 0.6:
		# Desk to desk in the middle.
		home.cell = rng.randf_range(1.75, 2.05)
		var desks := _stations({"group": "wdesk", "cell": home.cell, "deep": 1.55, "screen": "", "sides": 0.0, "height": 0.0, "trays": 0.5})
		n = desks.size()
		for q: int in desks:
			_beside(q, "otrash", 0.45)
	if n == 0:
		for _n in clampi(int(s.area / 6.5), 1, 6):
			var q := _add("wdeskwall" if s.area > 11.0 else "smalldesk", 1.0, "any")
			if q >= 0:
				n += 1
				_seat_at(q, "taskchair")
				_things_on(q)
				_beside(q, "otrash", 0.6)
	_add_all([["files", 1.0], ["obook", 0.8], ["filerow", 0.6], ["ostore", 0.5], ["lateral", 0.4], ["archive", 0.45], ["osafe", 0.12], ["shred", 0.2], ["sidepiece", 0.3], ["bag", 0.3],
		["comfort", 0.2], ["ocooler", 0.12], ["divider", 0.15]])
	_printer(0.5)
	_chair_row("guest", rng.randi_range(0, 2))
	_add("oplant", 0.5, "corner")
	_add("ocoats", 0.35, "corner")
	_hang("smallboard", 1 if rng.randf() < 0.5 else 0)
	_hang("oshelfwall", 1 if rng.randf() < 0.3 else 0)
	_walls(3)


## A printer on a cabinet of its own.
func _printer(chance: float) -> void:
	var n := _add("printstand", chance)
	if n >= 0:
		_on_top(n, "deskprinter", 0.5)


# ------------------------------------------------------------------ meeting

func _meeting() -> void:
	var fine: bool = home.style in ["executive", "lawfirm"]
	var table := _table(["conf", "conf", "confsmall"], "confchairfine" if fine and rng.randf() < 0.5 else ("confchair" if rng.randf() < 0.75 else "confplain"), 0.62, "meetset")
	if table < 0:
		_huddle()
		return
	# The board or the screen is at the head of the table.
	var across := int(pieces[table].side) in [0, 2]
	var ends := s.walls.filter(func(w): return (int(w.side) in [1, 3]) == across)
	ends.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	for w: Dictionary in ends:
		if _hang_at(w, St.pick(rng, ["wallscreen", "whiteboard", "wallscreen", "projscreen", "whiteboardcab"])) >= 0:
			break
	_add("confside", 0.85, "middle")
	for n in pieces.size():
		if "confside" in pieces[n].d.g and float(pieces[n].s.y) < 0.95:
			_on_top(n, "counter", 0.3, 0.6)
	_add_all([["easel", 0.45], ["avcart", 0.2], ["cred_low", 0.25], ["lectern", 0.12], ["otrash", 0.7], ["obook", 0.15]])
	if s.area > 24.0:
		_chair_row("confplain", rng.randi_range(0, 4))
	_add("oplant", 0.6, "corner")
	_hang("whiteboard", 1 if rng.randf() < 0.5 else 0, false)
	_walls(2)


func _huddle() -> void:
	if _table(["huddle", "confsmall"], "confplain" if rng.randf() < 0.5 else "confchair", 0.34) < 0:
		_table(["breaktable"], "stackchair", 0.28, "tableset", _anywhere())
	_hang("wallscreen", 1 if rng.randf() < 0.5 else 0, false)
	_hang("whiteboard", 1 if rng.randf() < 0.8 else 0, false)
	_add_all([["cred_low", 0.4], ["otrash", 0.7], ["easel", 0.25], ["obook", 0.2]])
	_add("oplant", 0.5, "corner")
	_walls(1)


## Rows of tables, or of chairs with a little table on them, facing a wall.
func _training() -> void:
	var walls := s.walls.filter(func(w): return float(w.t1) - float(w.t0) > 3.0)
	walls.sort_custom(func(a, b): return _from_door(a) - a.windows.size() * 0.7 > _from_door(b) - b.windows.size() * 0.7)
	if walls.is_empty():
		_meeting()
		return
	var w: Dictionary = walls[0]
	_hang_at(w, "projscreen" if rng.randf() < 0.6 else "whiteboard")
	var length := float(w.t1) - float(w.t0)
	var depth := s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
	var back := (int(w.side) + 2) % 4
	# Whoever speaks.
	var l := _choose("lectern")
	var ls := Cat.size(rng, l)
	var lt := float(w.t0) + length * (0.24 if rng.randf() < 0.5 else 0.76) - ls.x * 0.5
	var lr := S.strip(w, lt, lt + ls.x, 0.95, 0.95 + ls.z)
	if _room_for(lr, true):
		_put(l, ls, _look(l), lr, back)
	var tables := rng.randf() < 0.7
	var d := _choose("traintable" if tables else "tabletchair")
	var size := Cat.size(rng, d)
	var look := _look(d)
	var c := _choose("confplain")
	var cs := Cat.size(rng, c)
	var cl := _look(c)
	var step := size.x + (0.02 if tables else 0.10)
	var many := maxi(1, int((length - 1.15) / step))
	# Leave the way free on the side of the door.
	var door := (float(w.t0) + float(w.t1)) * 0.5
	if not s.reach.points.is_empty():
		door = S.seen_from(w, Rect2(s.reach.points[0], Vector2.ZERO))[0]
	var from := float(w.t0) + 0.06 if door > (float(w.t0) + float(w.t1)) * 0.5 else float(w.t1) - 0.06 - many * step
	var z := 2.0
	while z + size.z + (0.55 if tables else 0.1) < depth - 0.6:
		for q in many:
			var t := from + q * step
			var r := S.strip(w, t, t + size.x, z, z + size.z)
			if not tables:
				_seat(d, size, look, r, back, rng.randf_range(-0.12, 0.12))
				continue
			if not _clear(r) or not _way_past(r):
				continue
			_put(d, size, look, r, w.side)
			var seats := 2 if size.x > 1.2 else 1
			for k in seats:
				var x := t + size.x * (k + 0.5) / seats
				_seat(c, cs, cl, S.strip(w, x - cs.x * 0.5, x + cs.x * 0.5, z + size.z - 0.14, z + size.z - 0.14 + cs.z), back, rng.randf_range(-0.15, 0.15), r)
		z += (size.z + 0.95) if tables else size.z + 0.38
	_add_all([["easel", 0.6], ["ostore", 0.5], ["avcart", 0.4], ["otrash", 0.9], ["cred_low", 0.4], ["obook", 0.4], ["divider", 0.25]])
	_hang("chartwall", rng.randi_range(0, 2), false)
	_hang("whiteboard", 1 if rng.randf() < 0.4 else 0, false)
	_walls(1)


# ------------------------------------------------------------------ rooms for everybody

func _break_room() -> void:
	_fitted(clampf(s.area * 0.15, 1.7, 3.6), ["fridge", "sink"] if rng.randf() < 0.9 else ["sink"])
	_add("bigbin", 0.95)
	if s.area > 13.0:
		_add("vending", 0.75)
		_add("vending", 0.35)
	for _n in clampi(int(s.area / 9.0), 1, 4):
		if _table(["breaktable"], "stackchair", 0.42, "tableset", _anywhere()) < 0:
			break
	_add_all([["ocooler", 0.6], ["orecycle", 0.5], ["olocker", 0.35], ["minifridge", 0.2], ["ostore", 0.25], ["osofasmall", 0.25], ["mailsort", 0.15], ["cred_low", 0.15]])
	_add("oplant", 0.4, "corner")
	_hang("breakwall", 1 if rng.randf() < 0.8 else 0, false)
	_hang("pinboard", 1 if rng.randf() < 0.6 else 0, false)
	_hang("firstaid", 1 if rng.randf() < 0.55 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.3 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.7 else 0)
	_hang("opicture", rng.randi_range(0, 1))


func _lounge() -> void:
	_sitting("osofa")
	if s.area > 16.0 and rng.randf() < 0.6:
		_table(["hightable"], "highchair", 0.42, "tableset", _anywhere())
	if s.area > 20.0:
		_sitting("osofasmall")
	_add_all([["booth", 0.55 if s.height > 2.4 else 0.0], ["vending", 0.35], ["obook", 0.7], ["minifridge", 0.5], ["litrack", 0.5], ["sideseat", 0.4], ["loungechair", 0.6], ["oend", 0.6], ["cred_low", 0.5],
		["ocooler", 0.4], ["otrash", 0.7], ["olocker", 0.2]])
	for _n in 2:
		_add("oplant", 0.8, "corner")
	_hang("wallscreen", 1 if rng.randf() < 0.6 else 0, false)
	_walls(3)


func _copy_room() -> void:
	_add("copier", 1.0, "middle")
	if s.area > 13.0:
		_add("copytable", 0.55, "middle")
	_add_all([["supplyshelf", 1.0], ["mailsort", 0.8], ["paperbox", 1.0], ["copyside", 0.7], ["shred", 0.8], ["orecycle", 0.8], ["supplycab", 0.7], ["paperbox", 0.6]])
	_printer(0.6)
	_add_all([["copier", 0.35], ["ocart", 0.4], ["supplyshelf", 0.5], ["bigbin", 0.4], ["archive", 0.4], ["kickstool", 0.3]])
	_hang("supplywall", 1 if rng.randf() < 0.45 else 0)
	_hang("paperwall", rng.randi_range(0, 2), false)
	_hang("firstaid", 1 if rng.randf() < 0.3 else 0, false)
	_hang("litwall", 1 if rng.randf() < 0.3 else 0, false)
	_walls(0)


## Pieces of a group shoulder to shoulder in rows back to back across the middle of a big room.
func _double_rows(group: String, aisle := 1.0) -> int:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var cross := s.box.size[1 - a]
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var rows := int((cross - 2.0 * (size.z + aisle) - aisle * 0.0) / (2.0 * size.z + aisle)) if cross > 4.4 else 0
	var done := 0
	var gap := (cross - rows * 2.0 * size.z) / (rows + 1)
	for q in rows:
		var c := s.box.position[1 - a] + gap * (q + 1) + size.z * (2 * q + 1)
		var look := _look(d)
		for side: int in ([0, 2] if a == 0 else [3, 1]):
			var w := {"side": side, "at": c + (0.005 if side in [0, 3] else -0.005), "t0": s.box.position[a] + 0.95, "t1": s.box.end[a] - 0.95, "windows": []}
			var n := int((float(w.t1) - float(w.t0)) / (size.x + 0.006))
			var t := (float(w.t0) + float(w.t1) - n * (size.x + 0.006)) * 0.5
			for k in n:
				var r := S.strip(w, t, t + size.x, 0.0, size.z)
				if _clear(r) and _way_past(r, true):
					_put(d, size, look if rng.randf() < 0.8 else _look(d), r, side)
					_zones.append(S.strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS))
					done += 1
				t += size.x + 0.006
	return done


func _file_room() -> void:
	_double_rows("filerow")
	for _n in clampi(int(s.area / 2.2), 2, 12):
		_add("filerow", 0.95)
	_add_all([["archive", 0.9], ["archive", 0.6], ["oshelf", 0.6], ["ocart", 0.5], ["kickstool", 0.7], ["archiverow", 0.4], ["osafe", 0.25], ["shred", 0.3]])
	var n := _add("smalldesk", 0.5)
	_seat_at(n, "taskchair")
	_things_on(n)
	_walls(0)


func _server_room() -> void:
	var n := _double_rows("server", 0.95) if s.area > 15.0 else 0
	var same: String = home.same.server
	for _n in clampi(int(s.area / 4.0), 1, 5) - n / 2:
		_add("server", 1.0, "any")
	home.same.server = same
	var desk := _add("itdesk", 0.7, "middle")
	_seat_at(desk, "lowstool" if rng.randf() < 0.6 else "highchair", 0.1)
	_hang("netwall", 1 if rng.randf() < 0.6 else 0, false)
	_add_all([["itfloor", 0.9], ["itfloor", 0.8], ["comfort", 0.5], ["itfloor", 0.6], ["supplyshelf", 0.5], ["paperbox", 0.3], ["otrash", 0.6], ["ostore", 0.3], ["itfloor", 0.4]])
	_hang("extinguisher", 1 if rng.randf() < 0.75 else 0, false)
	_hang("smallboard", 1 if rng.randf() < 0.4 else 0, false)


func _supply_room() -> void:
	for _n in clampi(int(s.area / 4.0), 1, 5):
		_add("supplyshelf" if rng.randf() < 0.65 else "supplycab", 1.0)
	_add_all([["paperbox", 0.9], ["archive", 0.8], ["janitor", 0.7], ["paperbox", 0.6], ["oshelf", 0.7], ["archiverow", 0.35], ["ocart", 0.3], ["kickstool", 0.6], ["comfort", 0.3], ["janitorsmall", 0.4],
		["archive", 0.6], ["bigbin", 0.3]])
	_hang("supplywall", 1 if rng.randf() < 0.4 else 0, false)


## Small rooms without a use of their own.
func _cupboard(use: String) -> void:
	match use:
		"janitor":
			_add("supplyshelf", 0.95)
			_add_all([["janitor", 0.9], ["janitorsmall", 0.9], ["bigbin", 0.5], ["paperbox", 0.4], ["supplycab", 0.4]])
			_hang("coathooks", 1 if rng.randf() < 0.5 else 0, false)
		"coats":
			_add("coatcab", 0.95)
			_add_all([["coatcab", 0.7], ["olocker", 0.5], ["archive", 0.5], ["bag", 0.6], ["comfort", 0.3]])
			_hang("coathooks", 1, false)
		_:
			_add("oshelf", 0.95)
			_add_all([["archive", 1.0], ["archive", 0.8], ["paperbox", 0.8], ["supplycab", 0.5], ["archiverow", 0.5], ["kickstool", 0.4]])


# ------------------------------------------------------------------ special ones

func _design_studio() -> void:
	var n := 0
	for _n in clampi(int(s.area / 8.0), 1, 4):
		var t := _floating("drafting", rng.randf_range(0.9, 1.1), 0.4) if n == 0 else _add("drafting", 1.0, "any")
		if t >= 0:
			n += 1
			_seat_at(t, "highchair", 0.06)
	_add("flatfile", 1.0, "middle")
	_add("plotter", 0.7)
	var desk := _add("smalldesk", 0.8)
	_seat_at(desk, "taskchair")
	_things_on(desk)
	_add_all([["designside", 0.8], ["flatfile", 0.5], ["obook", 0.7], ["otrash", 0.9], ["easel", 0.4], ["files", 0.4], ["orecycle", 0.4]])
	_add("oplant", 0.6, "corner")
	_hang("planwall", rng.randi_range(1, 3))
	_hang("pinboard", 1 if rng.randf() < 0.6 else 0, false)
	_walls(1)


func _law_library() -> void:
	for _n in clampi(int(s.area / 5.0), 2, 7):
		_add("lawbook", 1.0)
	_table(["reading", "confsmall"], "readchair", 0.45)
	_add_all([["lawbook", 0.6], ["lawside", 0.7], ["ocart", 0.5], ["carrel", 0.6], ["kickstool", 0.7], ["loungechair", 0.6], ["files", 0.4], ["otrash", 0.6]])
	for n in pieces.size():
		if "carrel" in pieces[n].d.g:
			_seat_at(n, "readchair", 0.1)
	_add("oplant", 0.5, "corner")
	_hang("certificate", rng.randi_range(0, 2))
	_walls(2)


func _evidence() -> void:
	_double_rows("oshelf")
	for _n in clampi(int(s.area / 4.0), 1, 6):
		_add("oshelf", 0.95)
	_add_all([["olocker", 1.0], ["osafe", 0.9], ["archive", 1.0], ["archive", 0.8], ["ostore", 0.8], ["archiverow", 0.5], ["foldtable", 0.7], ["kickstool", 0.5]])
	_walls(0)


## The office behind a shop: a bit of everything.
func _manager() -> void:
	var n := _add("wdeskwall", 1.0, "middle")
	if n < 0:
		n = _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n, "deskset", 0.6)
	_beside(n, "otrash", 0.9)
	_add("osafe", 0.8, "corner")
	_add_all([["files", 1.0], ["oshelf", 0.85], ["paperbox", 0.7], ["olocker", 0.6], ["archive", 0.7], ["supplycab", 0.5], ["minifridge", 0.35], ["comfort", 0.4], ["files", 0.5], ["janitorsmall", 0.4],
		["obook", 0.35], ["ocoats", 0.3]])
	if s.area > 22.0:
		var m := _add("wdeskwall", 0.7)
		_seat_at(m, "taskchair")
		_things_on(m)
		_table(["breaktable"], "stackchair", 0.4, "tableset", _anywhere())
		_add_all([["oshelf", 0.8], ["archiverow", 0.6], ["ostore", 0.6], ["oshelf", 0.6], ["archive", 0.6]])
	if n >= 0:
		_on_top(n, "cash", 0.92, 0.3)
	_chair_row("stackchair", rng.randi_range(0, 2))
	_hang("timeclock", 1 if rng.randf() < 0.6 else 0, false)
	_hang("owall", 1 if rng.randf() < 0.6 else 0, false)
	_hang("smallboard", 1 if rng.randf() < 0.6 else 0)
	_hang("paperwall", rng.randi_range(0, 2), false)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0)


# ------------------------------------------------------------------ where visitors come in

func _reception() -> void:
	var n := -1
	if s.area > 9.0:
		n = _floating("frontdesk", rng.randf_range(1.0, 1.2), 0.9)
		if n < 0:
			n = _floating("frontsmall", 0.92, 0.7)
	if n >= 0:
		var p: Dictionary = pieces[n]
		_seat_at(n, "taskchair", 0.1)
		var d := _choose("frontset")
		var w := minf(float(p.s.x) - 0.3, 1.4)
		if String(p.d.id) != "o_front_low":
			_on_top_at(n, d, Vector3(w, 0.05, float(p.s.z) - 0.42), _look(d), (float(p.s.x) - w) * 0.5, 0.39, 0.74)
		else:
			_on_top_at(n, d, Vector3(w, 0.05, float(p.s.z) - 0.36), _look(d), (float(p.s.x) - w) * 0.5, 0.33, 0.74)
		_hang_at(p.behind, "opicture")
		_beside(n, "otrash", 0.5)
	else:
		n = _add("smalldesk", 1.0)
		_seat_at(n, "taskchair")
		_things_on(n)
	# Somewhere to wait.
	if s.area > 13.0:
		if rng.randf() < 0.5 or home.style in ["government", "tanker"]:
			if _add("beam", 1.0, "middle", [], {}, 0.6) < 0:
				_chair_row("waitchair", 4)
			_add("beam", 0.5, "any", [], {}, 0.6)
		elif not _sitting("osofa" if s.area > 20.0 else "osofasmall"):
			_chair_row("waitchair", 4)
	else:
		_chair_row("waitchair", 3)
	if s.area > 34.0:
		_sitting("osofasmall")
	_add_all([["litrack", 0.75], ["oend", 0.5], ["lowfile", 0.5], ["ocoats", 0.5], ["ocooler", 0.45], ["foyerside", 0.4], ["cred_low", 0.4], ["files", 0.35], ["otrash", 0.5], ["odropbox", 0.12]])
	if s.area > 40.0:
		_add_all([["vending", 0.6], ["waitchair", 0.6], ["lateral", 0.5], ["litrack", 0.5], ["osofa", 0.6]])
	for _n in 2:
		_add("oplant", 0.75, "corner")
	_hang("litwall", 1 if rng.randf() < 0.35 else 0, false)
	_hang("wallscreen", 1 if rng.randf() < 0.2 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.3 else 0, false)
	_walls(3)


func _entry() -> void:
	_add("foyerside", 0.7, "middle")
	_chair_row("waitchair", rng.randi_range(0, 2))
	_add_all([["litrack", 0.5], ["mailboxes", 0.5], ["ocoats", 0.6], ["foyerside", 0.4]])
	_add("oplant", 0.7, "corner")
	_hang("coathooks", 1 if rng.randf() < 0.3 else 0, false)
	_hang("litwall", 1 if rng.randf() < 0.3 else 0, false)
	_hang("opicture", rng.randi_range(0, 2))
	_rug("mat", s.reach.points[0] if not s.reach.points.is_empty() else s.box.get_center(), rng.randf() < 0.5)
