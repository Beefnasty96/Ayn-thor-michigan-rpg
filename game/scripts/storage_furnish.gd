class_name StorageFurnish
extends HomeFurnish
## Decides what stands where in a storage unit, from every design there is and those of FurnitureStorage: STUFF says what belongs to
## a theme of SelfStorage. Things are packed the way people do it: along the back wall first, then down both sides, with a lane from
## the door that gets shorter the more they own. Also fills the store of a U-Howl, offices, the halls and where people load.

## What a theme is made of (groups of designs, or designs by name).
##   show: stands in the middle of the back wall    fill: round the walls, as many as "full" of the wall allows    first: these before "fill"
##   free: [what, how many] in the middle of the floor    hang: [what, chance]    on: what lies on top of lower things
const STUFF := {
	"boxes": {"fill": ["su_boxes", "su_boxes", "su_boxes", "su_boxes_one", "su_boxes_one", "su_wardrobe", "tote", "box", "su_frames", "su_boxrack"], "full": [0.35, 1.0], "on": ["box", "tote"]},
	"home": {"first": ["su_mattress", "sofa"], "fill": ["dresser", "su_boxes", "su_boxes_one", "bookcase", "armchair", "su_tabletop", "su_chairs", "washer", "fridge", "su_rugs", "su_frames", "endtable", "tv", "su_wardrobe", "su_oldtv", "clock", "loveseat", "su_bags"],
		"full": [0.6, 1.0], "on": ["box", "tote", "su_smallbeast"]},
	"junk": {"fill": ["su_junk", "su_junk", "su_junkrack", "su_bags", "su_oldtv", "su_boxes_one", "su_chairs", "v_tirestack", "su_papers", "garagefloor", "su_tabletop", "toilet", "su_rugs"], "full": [0.35, 1.0], "free": ["su_junk", 1], "on": ["box", "garagefloor"]},
	"clothes": {"first": ["su_clothes", "a_rail"], "fill": ["su_bags", "su_clothes", "su_wardrobe", "garment_rack", "wardrobe_open", "su_bags", "su_boxes_one", "shoe_rack", "dresser", "a_roundrack"], "full": [0.5, 1.0], "free": ["su_clothes", 2], "on": ["box_small", "suitcase"]},
	"vehicle": {"fill": ["su_toolrack", "su_boxes_one", "garagefloor", "toolchest", "v_tirestack", "su_boxrack", "su_dollies"], "full": [0.4, 0.9]},
	"prepper": {"first": ["su_preprack", "su_buckets", "bk_water"], "fill": ["su_preprack", "su_buckets", "bk_rations", "bk_ammo", "bk_fuel", "bk_wall_locker", "bk_radio", "su_boxes_one", "bk_generator", "bk_guns"], "full": [0.8, 1.0],
		"hang": [["su_doomsign", 0.8], ["su_board", 0.15]], "free": ["sc_cot", 1], "on": ["ammo_can"]},
	"tools": {"first": ["workbench", "su_toolrack"], "fill": ["su_toolrack", "toolchest", "garagecab", "shelving", "garagefloor", "workbench", "su_boxes_one", "v_tirestack"], "full": [0.5, 1.0], "on": ["toolbox"]},
	"office": {"first": ["o_desk_tanker"], "fill": ["files", "lateral", "files", "o_chair_task", "su_boxes_one", "wdesk", "su_boxrack", "su_papers", "files"], "full": [0.5, 1.0], "on": ["file_box"]},
	"sports": {"first": ["gp_bikes"], "fill": ["cl_treadmill", "cl_weights", "sports_bin", "a_kayaks", "su_canoe", "su_boxes_one", "garagefloor", "su_rack", "m_arcade"], "full": [0.4, 0.9], "on": ["cooler"]},
	"kids": {"first": ["su_horse"], "fill": ["kidfloor", "kidshelf", "su_boxes_one", "kidfloor", "su_junkrack", "tote", "su_bags", "su_dolls"], "full": [0.5, 1.0], "free": ["kidfloor", 2], "on": ["box_small"]},
	"holiday": {"first": ["su_tree"], "fill": ["su_blowmold", "su_blowmold", "su_boxes_one", "tote", "su_blowmold", "su_boxes", "su_tree"], "full": [0.6, 1.0], "free": ["su_blowmold", 3], "hang": [["su_lights", 0.8]], "on": ["box", "tote"]},
	"books": {"fill": ["bookcase", "su_papers", "bookcase", "su_boxes_one", "bookcase_wide", "barrister"], "full": [0.7, 1.0], "free": ["armchair", 1]},
	"band": {"show": "ml_drums", "first": ["su_amp", "su_amp"], "fill": ["su_amp", "stereo_console", "su_boxes_one", "media", "su_rugs", "su_chairs"], "full": [0.4, 0.8], "hang": [["su_lights", 0.6], ["su_homesign", 0.3]]},
	"antiques": {"first": ["clock", "piano"], "fill": ["curio", "attic", "clock", "armoire", "su_frames", "su_sheet_chair", "chifforobe", "dresser_mirror", "su_rugs", "stereo_console", "barrister", "su_junkrack"], "full": [0.6, 1.0], "on": ["hat_box", "suitcase_old"]},
	"stock": {"first": ["su_pallet"], "fill": ["su_pallet"], "full": [0.8, 1.0], "free": ["su_pallet", 6]},
	"hoard": {"first": ["su_papers"], "fill": ["su_papers", "su_bags", "su_junk", "su_boxes", "su_clothes", "su_junkrack", "su_oldtv", "su_boxes_one", "su_chairs"], "full": [1.0, 1.0], "free": ["su_junk", 9], "on": ["box", "tote", "su_smallbeast"]},
	"lived": {"first": ["su_hotplate", "su_nest"], "fill": ["su_boxes_one", "bookcase_low", "chair", "tote", "su_papers", "su_bags", "tv_stand"], "full": [0.4, 0.7], "hang": [["su_lights", 1.0], ["su_homesign", 1.0]]},
	"sheets": {"show": "su_sheet_ghost", "fill": ["su_sheet"], "full": [0.8, 1.0], "free": ["su_sheet", 2]},
	"mannequins": {"fill": ["su_dummy"], "full": [0.5, 0.7], "free": ["su_dummy", 22]},
	"taxidermy": {"show": "su_bear", "fill": ["su_smallbeast", "su_jars", "su_smallbeast", "attic", "su_smallbeast", "su_boxes_one"], "full": [0.5, 0.9], "hang": [["gp_trophy", 1.0], ["gp_trophy", 0.7]], "free": ["su_smallbeast", 2]},
	"gnomes": {"show": "su_gnomes", "free": ["su_gnomes", 9], "fill": [], "full": [0.0, 0.0]},
	"clown": {"show": "c_cannon", "first": ["c_costumes", "c_wigs"], "fill": ["c_unicycles", "c_trunk", "su_boxes_one", "c_wigs", "c_costumes"], "full": [0.6, 0.9], "hang": [["c_mirror", 0.8]], "free": ["su_ghost", 1]},
	"shrine": {"show": "su_shrine", "fill": ["su_boxes_one"], "full": [0.0, 0.1], "hang": [["su_lights", 0.5]], "free": ["su_cushion", 9]},
	"coffins": {"first": ["su_coffinup"], "fill": ["su_coffinup", "su_coffin", "su_coffin"], "full": [0.8, 1.0], "free": ["su_coffin", 3]},
	"still": {"show": "su_still", "fill": ["su_barrels", "su_barrels", "su_jars", "su_boxes_one", "bk_fuel"], "full": [0.5, 0.9]},
	"ducks": {"show": "su_bigduck", "fill": ["su_ducks", "su_boxes_one"], "full": [0.5, 0.9], "free": ["su_ducks", 7]},
	"dolls": {"first": ["su_dolls", "su_dolls"], "fill": ["su_dolls"], "full": [0.8, 1.0], "free": ["chair", 1]},
	"statue": {"show": ["su_bigthing", "su_bigthing", "su_bigthing", "bq_statue", "c_statue", "ts_statue", "wd_mascot"], "fill": ["su_boxes_one", "su_junk"], "full": [0.1, 0.4]},
	"toilets": {"fill": ["toilet"], "full": [0.9, 1.0], "free": ["toilet", 8]},
	"cage": {"show": "su_cage", "fill": ["su_boxes_one", "su_bags"], "full": [0.1, 0.4], "hang": [["su_doomsign", 0.3]]},
	"wall": {"desk": "su_board", "fill": ["files", "su_papers", "su_boxes_one", "files", "su_oldtv"], "full": [0.4, 0.8], "hang": [["su_board", 0.7]]},
	"machine": {"show": "su_machine", "fill": ["su_console", "su_toolrack", "su_boxes_one", "bk_generator"], "full": [0.3, 0.7], "hang": [["su_board", 0.4]]},
	"alien": {"show": "su_tank", "first": ["su_console"], "fill": ["su_console", "files", "su_boxes_one", "su_jars"], "full": [0.4, 0.8], "hang": [["su_board", 0.5]]},
	"wax": {"fill": ["su_wax", "su_wax", "su_boxes_one"], "full": [0.8, 1.0], "free": ["su_wax", 2]},
	"grow": {"first": ["wd_pot", "wd_pot"], "fill": ["wd_pot"], "full": [0.9, 1.0], "hang": [["su_growlamp", 1.0], ["su_growlamp", 1.0], ["su_growlamp", 1.0]]},
	"money": {"show": "su_money", "fill": ["su_duffels", "su_duffels", "su_boxes_one"], "full": [0.3, 0.6], "free": ["chair", 1]},
	"pigeons": {"first": ["su_coops"], "fill": ["su_coops", "su_coops", "su_bags"], "full": [0.7, 1.0], "hang": [["su_homesign", 0.3]]},
}
## The only thing in an "empty" unit, if anything.
const LEFT_BEHIND := ["", "", "", "su_broom", "su_broom", "su_boxes_one", "chair", "toilet", "su_smallbeast", "su_dummy", "su_bags", "su_homesign", "su_oldtv", "su_cushion", "su_ghost"]
## Units one can hardly walk into, and those that need no way in.
const CRAMMED := ["boxes", "home", "junk", "clothes", "holiday", "books", "antiques", "stock", "hoard", "kids", "tools", "sheets"]
const NO_LANE := ["gnomes", "shrine", "ducks", "mannequins"]
const LANE := 0.86                 ## how wide it is
const GAP := 0.03

var _door := 3                     ## the side the door is in; the back wall is across
var _hung := []                    ## [side, t0, t1, y0, y1] of what is on the walls or stands before them
var _keep := []                    ## Rect2: must stay free
var _brand: Array
var _howl := false


func furnish(e: Dictionary) -> Array:
	s = e.room
	rng.seed = e.seed
	home = household(int(e.seed))
	_brand = SelfStorage.BRANDS[e.brand]
	_howl = int(e.brand) == SelfStorage.U_HOWL
	for o: Array in e.open:
		_keep.append(S.strip(_wall_of(o[0]), float(o[1]) - 0.05, float(o[2]) + 0.05, 0.0, 0.95))
	match String(e.use):
		"su_unit": _unit(e)
		"su_store": _store(e)
		"su_office": _office_of()
		"su_load": _loading()
		"su_hall": _corridor(e)
	return pieces


func _look(d: Dictionary, _own := false) -> Dictionary:
	var id := String(d.id)
	if id.begins_with("sc_"):           # from some school
		var some := {"i": rng.randi() % 40, "x": 1, "k": "h", "g": [9, 12], "l": ["red", "old", "new"][rng.randi() % 3], "n": "Lost High School", "t": ["Eagles", "Trojans", "Wildcats", ""][rng.randi() % 4], "tc": 0}
		var c := Schools.colors(some)
		return {"title": "", "hue": c[0], "hue2": c[1], "theme": some.i, "site": some, "room": 6.0, "door": "", "pull": "", "feet": ""}
	if id.begins_with("ho_"):           # or out of a motel
		var hotel := {"i": rng.randi() % 40, "x": rng.randi() % 9999, "y0": 1, "k": "m", "br": -1, "l": ["tan", "log", "brick"][rng.randi() % 3], "y": 0, "n": "Wagon Wheel Motel"}
		var c := Hotels.colors(hotel)
		return {"title": "", "hue": c[0], "ink": c[1], "hue2": c[2], "theme": hotel.i, "site": hotel, "room": 5.0, "taste": HotelMaker.taste(hotel), "door": "", "pull": "", "feet": ""}
	var out := {} if id.begins_with("su_") else Cat.look(rng, d, home.style if rng.randf() < 0.7 else home.second, "", home.app)
	out.merge({"title": "", "hue": _brand[2], "hue2": _brand[3], "theme": rng.randi() % 4, "style": home.style, "emblem": "", "howl": _howl})
	if id.begins_with("wd_"):
		out["theme"] = rng.randi_range(WeedShop.NIGHT, WeedShop.RAILCAR)
	elif id.begins_with("gp_"):
		var group := String(d.g[0])
		out["theme"] = GunPawn.FIRST + (int(group.right(1)) if group.begins_with("gp_special_") else rng.randi() % 8)
	return out


# ------------------------------------------------------------------ finding room

func _wall_of(side: int) -> Dictionary:
	var a := 0 if side in [0, 2] else 1
	var at: float = [s.box.position.y, s.box.end.x, s.box.end.y, s.box.position.x][side]
	return {"side": side, "at": at, "t0": s.box.position[a], "t1": s.box.end[a], "windows": []}


func _pick(what: String, most_w := INF) -> Dictionary:
	if Cat.has(what):
		return Cat.design(what)
	return Cat.choose(rng, what, most_w) if Cat._groups.has(what) else {}


func _is_free(r: Rect2, more := 0.0) -> bool:
	if not s.box.grow(0.002).encloses(r):
		return false
	for list: Array in [_solids, _keep]:
		for o: Rect2 in list:
			if o.grow(more).intersects(r):
				return false
	return true


## Is this part of a wall bare, from y0 to y1 above the floor?
func _bare(side: int, t0: float, t1: float, y0: float, y1: float) -> bool:
	return not _hung.any(func(h): return h[0] == side and h[1] < t1 and h[2] > t0 and h[3] < y1 and h[4] > y0)


## Stand something at a wall, as near to one of its ends as it goes. Returns its number, or -1.
func _at_wall(what: String, side: int, from_low: bool, back := 0.02, most := INF, middle := false) -> int:
	var w := _wall_of(side)
	var room := minf(float(w.t1) - float(w.t0), most)
	var d := _pick(what, room)
	if d.is_empty():
		return -1
	var size := Cat.size(rng, d, room)
	if size.x > room or size.y > s.height - 0.05:
		return -1
	var y := float(d.get("hang", 0.0))
	if y + size.y > s.height - 0.04:
		y = s.height - 0.05 - size.y
	var spare: float = float(w.t1) - float(w.t0) - size.x
	var steps := int(spare / 0.07) + 1
	for q in steps:
		var t: float = spare * q / maxf(steps - 1.0, 1.0)
		if middle:                      # from the middle to both ends
			t = spare * 0.5 + (t * 0.5) * (1.0 if q % 2 == 0 else -1.0)
		t = float(w.t0) + (t if from_low or middle else spare - t)
		var r := S.strip(w, t, t + size.x, back, back + size.z)
		if y > 0.3:
			if _bare(side, t, t + size.x, y, y + size.y) and not _keep.any(func(k): return k.intersects(S.strip(w, t, t + size.x, 0.0, 0.05)) and k.size != Vector2.ZERO and _is_door(k)):
				return _hold_wall(d, size, r, side, y, t)
		elif _is_free(r) and _bare(side, t, t + size.x, 0.0, size.y):
			return _hold_wall(d, size, r, side, 0.0, t)
	return -1


func _is_door(k: Rect2) -> bool:
	return _keep.find(k) < _doors


var _doors := 0                    ## so many of _keep are before doors


func _hold_wall(d: Dictionary, size: Vector3, r: Rect2, side: int, y: float, t: float) -> int:
	var n := _put_here(d, size, r.grow(-0.001) if y < 0.3 else r, side, y)
	_hung.append([side, t, t + size.x, y, y + size.y])
	return n


func _put_here(d: Dictionary, size: Vector3, r: Rect2, side: int, y := 0.0, turn := 0.0) -> int:
	pieces.append({"d": d, "s": size, "l": _look(d), "at": r, "side": side, "y": y, "seed": rng.randi(), "turn": turn, "on": -1})
	if y < 0.3:
		_solids.append(_turned(r, turn).grow(GAP * 0.5))
	return pieces.size() - 1


## Somewhere on the floor, facing the door more or less.
func _somewhere(what: String, most := 1, crooked := 0.12, face := -1) -> void:
	for _n in most:
		var d := _pick(what)
		if d.is_empty():
			return
		var size := Cat.size(rng, d)
		if size.y > s.height - 0.05:
			continue
		for _try in 30:
			var side := face if face >= 0 else (_door + 2) % 4
			var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
			var room := s.box.size - sz
			if room.x < 0.02 or room.y < 0.02:
				break
			var r := Rect2(s.box.position + Vector2(rng.randf() * room.x, rng.randf() * room.y), sz)
			var turn := rng.randf_range(-crooked, crooked)
			if _is_free(_turned(r, turn), 0.02):
				_put_here(d, size, r, side, 0.0, turn)
				break


func _somewhere_of(list: Array, most: int, crooked: float) -> void:
	for _n in most:
		_somewhere(St.pick(rng, list), 1, crooked)


## Something in the middle of the room, and others around it that look at it.
func _ring(ring: Dictionary) -> void:
	var c := s.box.get_center() + S.inward(_door) * 0.25
	var far := 0.45
	var d := _pick(ring.mid)
	if not d.is_empty():
		var size := Cat.size(rng, d)
		var side := (_door + 2) % 4
		var half := (Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)) * 0.5
		var r := Rect2(c - half, half * 2.0)
		if size.y > s.height - 0.05 or not _is_free(r):
			return
		_put_here(d, size, r, side)
		if size.y < 0.1:                # (they stand on it)
			_solids.pop_back()
			far = maxf(half.x, half.y) * 0.62 - 0.4
		else:
			far = maxf(half.x, half.y)
	var n := rng.randi_range(ring.n[0], ring.n[1])
	var from := rng.randf() * TAU
	for q in n:
		var who := _pick(St.pick(rng, ring.of))
		if who.is_empty():
			continue
		var size := Cat.size(rng, who)
		if size.y > s.height - 0.05:
			continue
		var out := Vector2.from_angle(from + TAU * q / n)
		for more: float in [0.12, 0.35, 0.02]:
			var at := c + out * (far + size.z * 0.5 + more)
			if _facing(who, size, at, -out):
				break


## Stands it at `at`, looking to `to`, if there is room. Is there?
func _facing(d: Dictionary, size: Vector3, at: Vector2, to: Vector2) -> bool:
	var side := 0
	for q in 4:
		if S.inward(q).dot(to) > S.inward(side).dot(to):
			side = q
	var into := S.inward(side)
	var turn := atan2(to.dot(Vector2(into.y, -into.x)), to.dot(into))
	var half := (Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)) * 0.5
	var r := Rect2(at - half, half * 2.0)
	if not _is_free(_turned(r, turn)):
		return false
	_put_here(d, size, r, side, 0.0, turn)
	return true


## Rows of them that look at the back wall, or at the door if "face".
func _rows(rows: Dictionary, show: bool) -> void:
	var w := _wall_of(_door)
	var wide: float = float(w.t1) - float(w.t0)
	var deep := s.box.size[1] if _door in [0, 2] else s.box.size[0]
	var to: float = deep - (float(pieces[0].s.z) + 0.75 if show else 0.05)
	var face: bool = rows.get("face", false)
	for _r in int(rows.n):
		if pieces.size() > 34:
			return
		var line := 0.0
		var first := _pick(St.pick(rng, rows.of), wide)
		if first.is_empty():
			return
		var n := maxi(1, int(wide / (Cat.size(rng, first, wide).x + 0.10)))
		for q in n:
			var d := first if rows.of.size() == 1 else _pick(St.pick(rng, rows.of), wide / n)
			if d.is_empty():
				continue
			var size := Cat.size(rng, d, wide / n - 0.04)
			if size.x > wide / n or size.y > s.height - 0.05:
				continue
			var mid: float = float(w.t0) + wide * (q + 0.5) / n
			var r := S.strip(w, mid - size.x * 0.5, mid + size.x * 0.5, to - size.z, to)
			if to - size.z > 0.95 and _is_free(r):
				_put_here(d, size, r, (_door + 2) % 4 if face else _door)
				line = maxf(line, size.z)
		if line == 0.0:
			return
		to -= line + (0.10 if face else 0.32)


## Something light on top of the lower pieces.
func _pile(list: Array, chance: float) -> void:
	for n in pieces.size():
		var p: Dictionary = pieces[n]
		if p.y > 0.05 or rng.randf() > chance or float(p.s.y) < 0.6 or float(p.s.y) > 1.12 or float(p.s.x) < 0.7 or not String(p.d.k) in ["case", "desk", "washer", "workbench", "su_boxes", "su_tabletop"] and not p.d.g[0] in ["dresser", "washer", "wdesk", "workbench", "files", "lateral"]:
			continue
		if String(p.d.k).begins_with("su_"):
			continue
		var d := _pick(St.pick(rng, list), float(p.s.x) - 0.1)
		if d.is_empty() or d.has("hang"):
			continue
		var size := Cat.size(rng, d, float(p.s.x) - 0.1)
		if size.x < float(p.s.x) and size.z < float(p.s.z) and float(p.s.y) + size.y < s.height - 0.1:
			_on_top_at(n, d, size, _look(d), rng.randf_range(0.0, float(p.s.x) - size.x), (float(p.s.z) - size.z) * 0.5)


# ------------------------------------------------------------------ a unit

func _unit(e: Dictionary) -> void:
	_door = e.ways[0][0]
	_doors = _keep.size()
	var back := (_door + 2) % 4
	var a := 0 if _door in [0, 2] else 1            # along the wall with the door
	var wide := s.box.size[a]
	var deep := s.box.size[1 - a]
	var through: bool = (e.ways as Array).size() > 1
	var from_low := _door in [1, 2]                 # the back end of the side walls
	if e.theme == "empty":
		var what: String = St.pick(rng, LEFT_BEHIND)
		if what == "su_broom" or what == "su_homesign":
			_at_wall(what, (_door + 1) % 4, rng.randf() < 0.5)
		elif what != "":
			_somewhere(what, 1, 0.5)
		return
	var list: Dictionary = STUFF[e.theme] if STUFF.has(e.theme) else StorageOddities.list_of(e.theme, rng)
	var full := lerpf(list.full[0], list.full[1], rng.randf())
	var walls := [(_door + 1) % 4, (_door + 3) % 4]
	if rng.randf() < 0.5:
		walls.reverse()
	# The car first (Cars puts it there), else the lane.
	var mid: float = float(e.ways[0][1])
	if e.has("car"):
		_keep.append(_from_door(a, mid - float(e.car.wide) * 0.5 - 0.12, mid + float(e.car.wide) * 0.5 + 0.12, 0.0, float(e.car.gap) + float(e.car.long) + 0.12))
	# What it is all about stands in the middle at the back.
	if list.has("show") and not through:
		_at_wall(list.show if list.show is String else String(St.pick(rng, list.show)), back, true, 0.04, INF, true)
	if list.has("desk") and not through:
		_at_wall(list.desk, back, true, 0.0, INF, true)
		_at_wall("o_desk_tanker", back, true, 0.03, INF, true)
	# Among anybody's boxes there may be something nobody would expect.
	if STUFF.has(e.theme) and not e.theme in SelfStorage.NOBODY_WANTS and not e.has("car") and rng.randf() < 0.10 or e.theme == "mix" and rng.randf() < 0.25:
		_at_wall(St.pick(rng, StorageOddities.STRAYS), back if not through else walls[0], rng.randf() < 0.5, 0.03)
	if list.has("ring"):
		_ring(list.ring)
	if list.has("rows"):
		_rows(list.rows, list.has("show") and not pieces.is_empty())
	var crammed: bool = (e.theme in CRAMMED or list.has("cram")) and not through
	var long := deep if through else (deep - 1.2) * (rng.randf_range(0.25, 1.0) if crammed else clampf(1.35 - full * 0.55, 0.3, 1.0))
	if not e.has("car") and not e.theme in NO_LANE and not list.get("open", false):
		var c := s.box.position[a] + wide * 0.5
		if wide < 2.45:
			c = s.box.position[a] + LANE * 0.5 if walls[0] == (2 if a == 1 else 1) else s.box.end[a] - LANE * 0.5
		_keep.append(_from_door(a, c - LANE * 0.5, c + LANE * 0.5, 0.0, long))
	# Down the walls, the back one first.
	var order := ([] if through else [back]) + walls
	var todo: Array = (list.get("first", []) as Array).duplicate()
	var length := 0.0
	for side: int in order:
		var w := _wall_of(side)
		length += float(w.t1) - float(w.t0)
	var used := 0.0
	var misses := 0
	while (list.fill as Array).size() + todo.size() > 0 and misses < 7 and used < length * full and pieces.size() < int(list.get("most", 46)):
		var what: String = todo.pop_front() if not todo.is_empty() else String(St.pick(rng, list.fill))
		var n := -1
		for side: int in order:
			n = _at_wall(what, side, from_low if side != back else rng.randf() < 0.5, rng.randf_range(0.01, 0.07))
			if n >= 0:
				break
		if n < 0:
			misses += 1
			continue
		if pieces[n].d.id in ["su_ducks"]:
			misses += 2
		used += float(pieces[n].s.x)
		if rng.randf() < 0.5 and wide > 2.5:
			walls.reverse()
			order = ([] if through else [back]) + walls
	# Behind the end of the lane they went on until it was full.
	if crammed and not e.has("car"):
		_somewhere_of(list.fill, int((deep - long) * wide * 0.8 * full), 0.08)
	# Wide units have more rows, with a way past them.
	if wide > 4.4 and not e.has("car") and not (list.fill as Array).is_empty():
		for _n in int((wide - 2.4) * deep * 0.28 * full):
			_somewhere(St.pick(rng, list.fill), 1, 0.05)
	for q in range(0, (list.get("free", []) as Array).size(), 2):
		_somewhere(list.free[q], maxi(1, roundi(int(list.free[q + 1]) * minf(1.6, s.area / 16.0))), 0.12 if STUFF.has(e.theme) and e.theme != "junk" else 0.6)
	for h: Array in list.get("hang", []):
		if rng.randf() < float(h[1]):
			for side: int in (order if h[0] != "su_growlamp" else _shuffled(order)):
				if _at_wall(h[0], side, true, 0.0, INF, true) >= 0:
					break
	if list.has("on"):
		_pile(list.on, 0.55)
	if pieces.is_empty():
		_somewhere("su_boxes_one", 2)


## A strip of the floor before the door, from t0 to t1 along the front wall.
func _from_door(a: int, t0: float, t1: float, d0: float, d1: float) -> Rect2:
	var w := _wall_of(_door)
	return S.strip(w, maxf(t0, s.box.position[a]), minf(t1, s.box.end[a]), d0, d1)


# ------------------------------------------------------------------ the store, the office, corridors

## The front is side 3, with the windows and the door; people wait behind the counter at the back.
func _store(e: Dictionary) -> void:
	_door = 3
	_doors = _keep.size()
	var size := s.box.size                     # x: from the front to the back
	var d := Cat.design("su_counter")
	var c := Cat.size(rng, d, size.y - 1.6)
	var x := s.box.end.x - 1.5 - c.z
	if x > s.box.position.x + 1.3:
		var before := s.box.get_center().y
		for o: Array in e.open:
			if int(o[0]) == 3:
				before = (float(o[1]) + float(o[2])) * 0.5
		for q in 12:
			var y := clampf(before - c.x * 0.5 + q * 0.4 * (1.0 if q % 2 == 0 else -1.0), s.box.position.y + 0.8, s.box.end.y - c.x - 0.8)
			var r := Rect2(x, y, c.z, c.x)
			if _is_free(r):
				_put_here(d, c, r, 1)
				_keep.append(Rect2(r.position + Vector2(-1.1, 0), Vector2(1.1, c.x)))
				_keep.append(Rect2(r.position + Vector2(c.z, 0), Vector2(1.0, c.x)))
				break
	for what: String in ["su_moon", "gp_cams", "su_plan"]:
		_at_wall(what, 1, true, 0.0, INF, what == "su_moon")
	_keep.append(Rect2(s.box.position, Vector2(1.0, size.y)))
	# From the door one sees the counter.
	for o: Array in e.open:
		if int(o[0]) == 3:
			_keep.append(Rect2(s.box.position.x, (float(o[1]) + float(o[2])) * 0.5 - 1.3, size.x - 1.0, 2.6))
	for list: Array in [["su_boxwall", "su_packrack", "su_locks", "su_joke", "su_packrack"], ["su_hitches", "su_dollies", "su_boxwall", "su_packrack", "su_joke"]]:
		var side := 0 if list[0] == "su_boxwall" else 2
		for what: String in list:
			_at_wall(what, side, true)
	_at_wall("files", 1, rng.randf() < 0.5)
	_at_wall("plant", 1, rng.randf() < 0.5)
	# Shelves on the floor, one behind the other, where there is room for them.
	var y := s.box.position.y + 2.0
	while y < s.box.end.y - 2.3:
		var x1 := s.box.position.x + 1.3
		while x1 < s.box.end.x - 4.0:
			var what := _pick(["su_packrack", "su_packrack", "su_pallet"][rng.randi() % 3])
			var z := Cat.size(rng, what)
			for back: int in ([0, 2] if what.id == "su_packrack" else [0]):
				var r := Rect2(x1, y if back == 2 else y + z.z + 0.02, z.x, z.z)
				if what.id != "su_packrack":
					r.position.y = y
				if _is_free(r, 0.3 if back == 0 and what.id != "su_packrack" else 0.0):
					_put_here(what, z, r, back)
			x1 += z.x + 0.05 + (1.0 if rng.randf() < 0.3 else 0.0)
		y += 2.4


func _office_of() -> void:
	_door = 3
	_doors = _keep.size()
	var big := minf(s.box.size.x, s.box.size.y) > 3.4
	if big and s.box.size.y > 4.0:
		var d := Cat.design("su_counter")
		var c := Cat.size(rng, d, s.box.size.y - 1.5)
		var x := s.box.end.x - 1.55 - c.z
		for q in 12:
			var r := Rect2(x, s.box.position.y + (s.box.size.y - c.x) * q / 11.0, c.z, c.x)
			if _is_free(r):
				_put_here(d, c, r, 1)
				_keep.append(Rect2(r.position + Vector2(-0.9, 0), Vector2(0.9, c.x)))
				_keep.append(Rect2(r.position + Vector2(c.z, 0), Vector2(0.9, c.x)))
				break
	else:
		for side: int in [1, 0, 2]:
			if _at_wall("o_desk_tanker", side, true, 0.7) >= 0:
				break
	for what: String in ["su_plan", "su_locks", "su_joke", "gp_cams", "files", "files", "su_boxes_one", "plant", "chair", "chair", "su_joke", "su_boxrack"]:
		for side: int in _shuffled([0, 1, 2]):
			if _at_wall(what, side, rng.randf() < 0.5) >= 0:
				break


func _loading() -> void:
	_doors = _keep.size()
	for what: String in ["su_plan", "su_hallsign", "su_joke"]:
		for side: int in _shuffled([0, 1, 2, 3]):
			if _at_wall(what, side, true, 0.0, INF, true) >= 0:
				break
	for what: String in ["su_cart", "su_cart", "su_dollies", "su_cart", "su_boxes_one"]:
		for side: int in _shuffled([0, 1, 2, 3]):
			if _at_wall(what, side, rng.randf() < 0.5, 0.05) >= 0:
				break


func _corridor(e: Dictionary) -> void:
	_doors = _keep.size()
	var a := 0 if s.box.size.x > s.box.size.y else 1
	var long := s.box.size[a]
	if s.box.size[1 - a] < 1.2:
		return
	for o: Array in e.open:
		_keep.append(S.strip(_wall_of(o[0]), float(o[1]) - 0.2, float(o[2]) + 0.2, 0.0, 0.9))
	# In the middle of a long corridor there are only signs between the doors.
	for _n in clampi(int(long / 16.0), 1, 4):
		_at_wall("su_hallsign", (0 if a == 0 else 1) + 2 * (rng.randi() % 2), rng.randf() < 0.5, 0.0, INF, rng.randf() < 0.4)
	if s.box.size[1 - a] > 1.9:
		for side: int in [0, 1, 2, 3]:
			if rng.randf() < 0.4:
				_at_wall("su_cart", side, rng.randf() < 0.5, 0.05)
