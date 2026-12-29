class_name HomeFurnish
extends RefCounted
## Decides what stands where in homes, garages and sheds, room by room, from the designs of
## FurnitureCatalog. A household has a taste of its own (FurnitureStyles), so a home belongs
## together but no two are alike. The same room always comes out the same.
##
## furnish() only makes a list of pieces; build() turns lists into meshes. Everything here is
## safe on a worker thread.

const Cat = preload("res://scripts/furniture_catalog.gd")
const St = preload("res://scripts/furniture_styles.gd")
const S = preload("res://scripts/room_survey.gd")
const K = preload("res://scripts/skins.gd")

const KINDS := ["house", "apartment", "garage", "shed"]
const ROLES := ["living", "foyer", "kitchen", "dining", "bedroom", "bathroom", "closet", "office", "apartment", "garage", "shed", "stair"]
const SPARE := ["library", "play", "store", "craft", "den", "office", "hunting", "guest"]
## The households in shabby, normal and fancy apartments (Apartments.LEVELS).
const HOME_TASTES := [["budget", "shabby", "seventies", "budget", "shabby", "fifties", "cottage", "rustic"],
	["budget", "scandinavian", "midcentury", "contemporary", "colonial", "farmhouse", "cottage", "mission", "seventies", "tropical", "modern"],
	["modern", "contemporary", "industrial", "deco", "scandinavian", "midcentury", "modern", "contemporary"]]
const ACCESS := 0.55            ## kept clear in front of what can be searched
const LOW := 0.95               ## lower than this fits under a window
const UPPER_Y := 1.42           ## underside of the wall cabinets in a kitchen
const COUNTER_Y := 0.94

const WORKTOPS := [[K.GRANITE, Color(0.36, 0.34, 0.33)], [K.GRANITE, Color(0.56, 0.52, 0.47)], [K.GRANITE, Color(0.22, 0.22, 0.23)], [K.MARBLE, Color(0.88, 0.87, 0.85)],
	[K.FORMICA, Color(0.80, 0.78, 0.72)], [K.FORMICA, Color(0.52, 0.60, 0.58)], [K.FORMICA, Color(0.62, 0.50, 0.40)], [K.BUTCHER, Color(0.72, 0.54, 0.34)],
	[K.BUTCHER, Color(0.56, 0.38, 0.22)], [K.TERRAZZO, Color(0.80, 0.78, 0.74)], [K.TILES, Color(0.84, 0.83, 0.79)], [K.TILES, Color(0.60, 0.68, 0.66)],
	[K.PLASTIC, Color(0.30, 0.31, 0.32)], [K.PLASTIC, Color(0.86, 0.85, 0.82)]]

var s: RoomSurvey
var rng := RandomNumberGenerator.new()
var pieces: Array = []          ## {"d", "s", "l", "at" (Rect2 in the frame), "side", "y", "seed", "turn", "on"}
var home: Dictionary            ## household()
var removed := 0                ## pieces taken away again because they were in the way
var _solids: Array = []
var _blocked: Array = []        ## doorways and so on
var _open := true               ## you can get everywhere in the empty room
var _must: Array = []           ## what can be searched, and has to stay within reach
var _zones: Array = []          ## kept clear in front of things


# ------------------------------------------------------------------ households

## The taste of a home, and what its rooms are for.
static func household(seed_: int, level := -1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var tastes: Array = St.HOUSEHOLDS if level < 0 else HOME_TASTES[level]
	var style: String = St.pick(r, tastes)
	var second: String = St.pick(r, tastes)
	var fins: Array = St.STYLES[style].body
	var kitchen_style := style if r.randf() < 0.6 else second
	var kitchen := Cat.look(r, Cat.design("base_2"), kitchen_style)
	var top: Array = St.pick(r, WORKTOPS)
	kitchen.top = Color(top[1], top[0] / 255.0)
	kitchen.crown = 0.0
	kitchen.ov = 0.0
	return {"style": style, "second": second, "finish": St.pick(r, fins), "kitchen": kitchen, "app": St.pick(r, Cat.APPLIANCES),
		"bath": St.pick(r, [style, second, "budget", "modern", "contemporary"]), "full": r.randf_range(0.55, 1.0), "kids": r.randf() < 0.45, "seed": seed_}


## What is special about the rooms of a building: which one has the washing machine, which
## bedrooms are children's. rooms: [{"room": RoomSurvey, "k": storey}, ...]; adds to them.
static func assign(rooms: Array, kind: String, seed_: int) -> void:
	var homes := {}
	for e: Dictionary in rooms:
		var r: RoomSurvey = e.room
		# In a house everything belongs together; an apartment is one home each.
		var key := seed_ if kind != "apartment" else hash([seed_, e.k, r.flat])
		if kind == "apartment" and not r.role in ["apartment", "bathroom"] and r.flat < S.OWN_FLAT:
			key = hash([seed_, e.k])       # rooms above a shop
		e["home"] = key
		e["seed"] = hash([key, e.k, r.id, r.role])
		if not homes.has(key):
			homes[key] = []
		homes[key].append(e)
	for key: int in homes:
		var list: Array = homes[key]
		var taste := household(key)
		var best := {}
		var best_score := 0.0
		var spare := []
		var bedrooms := []
		for e: Dictionary in list:
			var r: RoomSurvey = e.room
			var score: float = {"closet": 5.0, "bathroom": 3.0 if r.area > 6.0 else 0.0, "kitchen": 2.0 if r.area > 12.0 else 0.0,
				"garage": 1.0, "office": 1.5}.get(r.role, 0.0)
			if e.get("utility", false):
				score = 6.0 if r.area > 5.0 else 0.0       # next to the furnace
			if r.role == "closet" and r.area < 2.6:
				score = 0.5
			if score > best_score:
				best_score = score
				best = e
			if r.role == "bedroom":
				bedrooms.append(e)
			elif r.role == "office":
				spare.append(e)
		if not best.is_empty() and (kind != "garage" or key % 3 == 0):
			best["laundry"] = true
		bedrooms.sort_custom(func(a, b): return a.room.area + minf(a.k, 0.0) * 100.0 > b.room.area + minf(b.k, 0.0) * 100.0)
		for n in bedrooms.size():
			bedrooms[n]["bedroom"] = "main" if n == 0 else ("kid" if taste.kids and n % 3 != 2 else "guest")
		# Big houses have more spare rooms than anybody needs offices.
		var uses := SPARE.filter(func(u): return taste.kids or u != "play")
		for n in spare.size():
			spare[n]["spare"] = "office" if n == 0 else uses[(hash([key, "spare"]) + n) % uses.size()]


# ------------------------------------------------------------------ building the meshes

## Meshes, collision and containers of some rooms. {} if there is nothing.
## rooms: entries of assign(), each with "z", the height of its floor. gone, less: what was taken from here, see Props.of().
## robbed: other people were here first (Ransack).
static func build(rooms: Array, gone := {}, less := {}, robbed := false) -> Dictionary:
	var maker := StorageMaker.new()
	for e: Dictionary in rooms:
		var h := furnisher(e)
		maker.sack = Ransack.of(e) if robbed else null
		var list := h.furnish(e)
		var fr := h.s.frame
		var first := maker.containers.size()
		for q in list.size():
			var p: Dictionary = list[q]
			var there := place(fr, p, float(e.z))
			if maker.sack != null:
				there = Litter.tipped(h, maker.sack, list, q, there)
			var one := maker.containers.size()
			var ends := [maker.main.v.size(), maker.fine.v.size(), maker.shadow.v.size(), maker.solid.size()]
			var loose := maker.things.size()
			maker.make(p.d, p.s, p.l, there, int(p.seed))
			_push_in(maker, h.s, ends, one, loose)
			for n in range(one, maker.containers.size()):
				maker.containers[n]["room"] = p.place if p.get("place") is String else e.get("use", h.s.role)
				if e.has("bedroom") or e.has("spare"):
					maker.containers[n]["whose"] = e.get("bedroom", e.get("spare", ""))
		for n in range(first, maker.containers.size()):
			maker.containers[n]["key"] = "%d_%d_%d" % [e.k, h.s.id, n - first]    # the same every time the room is built
		if maker.sack != null:
			Litter.strew(maker, maker.sack, e, h.s, list, first)

	if maker.pieces == 0:
		return {}
	var props := Props.of(maker, gone, less)
	var shape: ConcavePolygonShape3D = null
	if not maker.solid.is_empty():
		shape = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(maker.solid)
	props.meshes = [maker.main.mesh(), maker.fine.mesh(), maker.shadow.mesh()]
	props.shape = shape
	return {"main": props.meshes[0], "fine": props.meshes[1], "shadow": props.meshes[2], "shape": shape, "props": props,
		"containers": maker.containers, "pieces": maker.pieces, "vertices": maker.main.v.size() + maker.fine.v.size()}


## Who furnishes this room: offices, basements, McFatface, Clown Bitch, Taco Shell, Burger Queen, All-Mart, malls, hospitals and the State Capitol have arrangers of their own.
static func furnisher(e: Dictionary) -> HomeFurnish:
	if (e.room as RoomSurvey).role.begins_with("bk_"):
		return BunkerFurnish.new()
	if (e.room as RoomSurvey).role in CellarFurnish.ROOMS:
		return CellarFurnish.new()
	if String(e.get("use", "")).begins_with("ax_"):
		return ApartmentFurnish.new()
	if String(e.get("use", "")).begins_with("su_"):
		return StorageFurnish.new()
	if String(e.get("use", "")).begins_with("ml_"):
		return MallFurnish.new()
	if String(e.get("use", "")).begins_with("cp_"):
		return CapitolFurnish.new()
	if String(e.get("use", "")).begins_with("st_"):
		return StadiumFurnish.new()
	if String(e.get("use", "")).begins_with("mf_"):
		match int((e.get("mcf", {}) as Dictionary).get("brand", 0)):
			McFatface.CLOWN: return ClownFurnish.new()
			McFatface.TACO: return TacoFurnish.new()
			McFatface.QUEEN: return QueenFurnish.new()
		return McFatFurnish.new()
	if String(e.get("use", "")).begins_with("wd_"):
		return WeedFurnish.new()
	if String(e.get("use", "")).begins_with("gp_"):
		return GunPawnFurnish.new()
	if String(e.get("use", "")).begins_with("dl_"):
		return DealerFurnish.new()
	if String(e.get("use", "")).begins_with("am_"):
		return AllMartFurnish.new()
	if String(e.get("use", "")).begins_with("vv_"):
		return VulvaleanFurnish.new()
	if String(e.get("use", "")).begins_with("lb_"):
		return LibraryFurnish.new()
	if String(e.get("use", "")).begins_with("mb_") or String(e.get("use", "")) == "office" and e.has("hosp") and e.hosp.set == Military.SET:
		return MilitaryFurnish.new()
	if String(e.get("use", "")).begins_with("fs_") or String(e.get("use", "")) == "office" and e.has("hosp") and e.hosp.set == Firehouse.SET:
		return FireFurnish.new()
	if Hospital.own_room(String(e.get("use", ""))):
		match String(e.hosp.set):
			Airports.SET: return AirportFurnish.new()
			"school": return SchoolFurnish.new()
			Hotels.KIND: return HotelFurnish.new()
			Justice.KIND: return JusticeFurnish.new()
			_: return HospitalFurnish.new()
	return OfficeFurnish.new() if e.has("use") else HomeFurnish.new()


## Moves a piece just made off the outside walls, if any of it is in them.
static func _push_in(maker: FurnitureMaker, s: RoomSurvey, from: Array, first: int, loose: int) -> void:
	if s.outline.is_empty():
		return
	var by := s.push(maker.main.v, from[0])
	var more := s.push(maker.fine.v, from[1])
	by = more if more.length() > by.length() else by
	if by == Vector2.ZERO:
		return
	var by3 := Vector3(by.x, 0.0, by.y)
	for q in range(from[0], maker.main.v.size()):
		maker.main.v[q] += by3
	for q in range(from[1], maker.fine.v.size()):
		maker.fine.v[q] += by3
	for q in range(from[2], maker.shadow.v.size()):
		maker.shadow.v[q] += by3
	for q in range(from[3], maker.solid.size()):
		maker.solid[q] += by3
	for q in range(first, maker.containers.size()):
		maker.containers[q].at.origin += by3
		for g: Dictionary in maker.containers[q].get("goods", []):
			g.at.origin += by3
	for q in range(loose, maker.things.size()):
		maker.things[q].at.origin += by3
	maker.made[-1].at.origin += by3


## Where a piece's left back corner goes, and which way it faces, in the tile.
static func place(fr: InteriorBuilder.Frame, p: Dictionary, z: float) -> Transform3D:
	var into := S.inward(p.side)
	var right := Vector2(into.y, -into.x)
	var r: Rect2 = p.at
	var corner := Vector2(r.position.x if right.x + into.x > 0.0 else r.end.x, r.position.y if right.y + into.y > 0.0 else r.end.y)
	var o := fr.to_uv(corner)
	var x3 := fr.ex * right.x + fr.ey * right.y
	var z3 := fr.ex * into.x + fr.ey * into.y
	var t := Transform3D(Basis(Vector3(x3.x, 0, x3.y), Vector3.UP, Vector3(z3.x, 0, z3.y)), Vector3(o.x, z + float(p.y), o.y))
	var turn: float = p.turn
	if turn != 0.0:
		var c := Vector3(p.s.x * 0.5, 0, p.s.z * 0.5)
		t = t * Transform3D(Basis.IDENTITY, c) * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -c)
	return t


# ------------------------------------------------------------------ one room

## Everything in a room, as a list of pieces.
func furnish(e: Dictionary) -> Array:
	s = e.room
	rng.seed = e.seed
	home = _taste(e)
	s.reach.room = 0.38
	if not s.whole:
		s.reach.tighten(s.has_point)
	_solids = s.solid.duplicate()
	_blocked = s.blocked
	_open = s.reach.is_open(_solids)
	if not _open:
		_blocked = s.blocked + s.ways
		s.reach.is_open(_solids, [], false)
	_fill(e)
	_med_kit(e)
	_all_in_reach()
	return pieces


func _taste(e: Dictionary) -> Dictionary:
	return household(e.home, e.get("apt", -1))


func _fill(e: Dictionary) -> void:
	match s.role:
		"living": _living()
		"foyer": _foyer()
		"kitchen": _kitchen(e.get("laundry", false))
		"dining": _dining()
		"bedroom": _bedroom(e.get("bedroom", "guest"))
		"bathroom": _bathroom(e.get("laundry", false))
		"closet": _closet(e.get("laundry", false))
		"office": _spare_room(e.get("spare", "office"))
		"apartment": _studio()
		"garage": _garage(e.get("laundry", false))
		"shed": _shed()
		"stair": _hall()


## Some rooms have a med kit in plain sight (MedLoot.KITS_IN). With dice of its own, so that all else stays as it was.
func _med_kit(e: Dictionary) -> void:
	var how: Array = MedLoot.kit_in(s.role, e.get("use", ""))
	if how.is_empty():
		return
	var keep := rng
	rng = RandomNumberGenerator.new()
	rng.seed = hash([e.seed, "med kit"])
	if rng.randf() < float(how[0]) * MedLoot.more:
		for group: String in _shuffled(how[1]):
			if (_kit_on_top() if group == "medkit_top" else _add(group)) >= 0:
				break
	rng = keep


## A kit on a vanity, a counter or a workbench, beside what is there already. Returns its number, or -1.
func _kit_on_top() -> int:
	for n in pieces.size():
		var p: Dictionary = pieces[n]
		if p.on >= 0 or p.d.has("up") or p.d.has("pegs") and rng.randf() < 0.3 or float(p.s.z) < 0.4 or float(p.s.y) > 1.0 or float(p.s.y) < 0.6 or not (p.d.g as Array).any(func(g): return g in ["vanity", "workbench", "toolchest"]):
			continue
		# At one end: the sink is in the middle.
		var o := _on_top(n, "medkit_top", 0.0 if rng.randf() < 0.5 else 1.0)
		if o >= 0 and p.d.has("sink") and float(p.s.x) < 0.9 + float(pieces[o].s.x) - 0.26:
			pieces.pop_back()
			continue
		if o >= 0:
			return o
	return -1


## Take away what makes a part of the room impossible to reach.
func _open_up() -> void:
	for _turn in 4:
		var strips: Array = s.reach.cut_off(_solids)[1]
		if strips.is_empty():
			return
		var gone := {}
		for n in pieces.size():
			var p: Dictionary = pieces[n]
			if gone.has(p.on):
				gone[n] = true
			elif p.solid:
				for r: Rect2 in strips:
					if solids_of(p).any(func(o): return o.intersects(r)):
						gone[n] = true
						break
		if gone.is_empty():
			return
		_take_away(gone)


## What a piece takes of the floor: all of its place, unless it says otherwise ("solids": the columns of a hoist).
static func solids_of(p: Dictionary) -> Array:
	return p.solids if p.has("solids") else [_turned(p.at, p.turn)]


## Remove pieces (keys of `gone`), and whatever stands on them.
func _take_away(gone: Dictionary) -> void:
	var kept := []
	var new_index := {-1: -1}
	_solids = s.solid.duplicate()
	_must = []
	for n in pieces.size():
		var p: Dictionary = pieces[n]
		if gone.has(n) or not new_index.has(p.on):
			removed += 1
			continue
		new_index[n] = kept.size()
		p.on = new_index[p.on]
		kept.append(p)
		if p.solid:
			_solids.append_array(solids_of(p))
		if p.on < 0 and p.d.has("lb"):
			_must.append(p.at)
	pieces = kept


# ------------------------------------------------------------------ searching everything

const EYES := 1.65              ## as Player.EYE
const SEE := 2.1                ## a little less than Searcher.FAR
const FITTED := ["base1", "base2", "upper1", "upper2", "uppershort", "hoodcab", "sink", "dishwasher", "stove", "vanity", "toilet"]


## You can get everywhere, and whatever can be searched is within reach. If not, what is in the
## way goes, or else the piece finds another place, or none.
func _all_in_reach() -> void:
	for turn in 40:
		_open_up()
		s.reach.cut_off(_solids)
		var spots := s.reach.spots()
		var n := 0
		while n < pieces.size() and (not pieces[n].d.has("lb") or can_search(n, spots)):
			n += 1
		if n == pieces.size():
			return
		var gone := _in_the_way(n)
		var group: String = pieces[n].d.g[0]
		var again: bool = gone < 0 and turn < 6 and pieces[n].on < 0 and not _fixed(group)
		var hangs := float(pieces[n].y) > 0.3
		_take_away({(n if gone < 0 else gone): true})
		if again and hangs:
			_hang(group, 1, false)
		elif again:
			_add(group)


## Pieces of these groups belong where they are: no use looking for another place.
func _fixed(group: String) -> bool:
	return group in FITTED


## What a room is there for is never what has to go.
func _stays(d: Dictionary) -> bool:
	return String(d.k) in ["bed", "tub", "toilet"]


## Something that holds nothing (a chair, a plant), without which piece n could be searched, or -1.
func _in_the_way(n: int) -> int:
	var near: Rect2 = (pieces[n].at as Rect2).grow(1.3)
	for q in pieces.size():
		var p: Dictionary = pieces[q]
		if not p.solid or p.d.has("lb") or p.has("solids") or _stays(p.d) or not near.intersects(p.at) or pieces[n].on == q:
			continue
		p.solid = false
		var itself := _turned(p.at, p.turn)
		s.reach.cut_off(_solids.filter(func(r): return r != itself))
		var ok := can_search(n, s.reach.spots(), q)
		p.solid = true
		if ok:
			return q
	return -1


## How high a piece is, with the hutch on top of a desk.
static func _height(p: Dictionary) -> float:
	return maxf(p.s.y, p.d.get("tall", 0.0))


## Can somebody standing at one of these spots look at piece n (at every compartment of it) from
## close enough, with nothing in between? As Searcher.find() does it. without: a piece to ignore.
func can_search(n: int, spots: Array, without := -1) -> bool:
	var p: Dictionary = pieces[n]
	var r: Rect2 = p.at
	var y0: float = p.y
	var y1 := y0 + _height(p)
	var into := S.inward(p.side)
	var front := r.get_center() + into * (float(p.s.z) * 0.5 + 0.7)
	var near := []
	for q: Vector2 in spots:
		var far := q.distance_to(q.clamp(r.position, r.end))
		if Vector2(far, EYES - clampf(EYES, y0, y1)).length() < SEE:
			near.append([q.distance_squared_to(front), q])
	if near.is_empty():
		return false
	near.sort_custom(func(a, b): return a[0] < b[0])
	var others := []
	var area := r.grow(SEE)
	for q in pieces.size():
		var o: Dictionary = pieces[q]
		if q != n and q != without and o.on != n and float(o.s.y) > 0.05 and area.intersects(o.at):
			if o.has("solids"):
				for r2: Rect2 in o.solids:
					others.append([AABB(Vector3(r2.position.x, o.y, r2.position.y), Vector3(r2.size.x, _height(o), r2.size.y)).grow(0.12), false])
				if float(o.l.get("up", 0.0)) > 0.0 and not o.l.get("empty", false):     # the car on it
					var c := (o.at as Rect2).get_center()
					var half := (Vector2(1.0, 2.35) if int(o.side) % 2 == 0 else Vector2(2.35, 1.0))
					others.append([AABB(Vector3(c.x - half.x, float(o.l.up) - 0.1, c.y - half.y), Vector3(half.x * 2.0, 1.6, half.y * 2.0)), false])
				continue
			var pad := 0.10 if o.d.has("lb") and p.on != q else 0.0
			others.append([AABB(Vector3(o.at.position.x, o.y, o.at.position.y), Vector3(o.at.size.x, _height(o), o.at.size.y)).grow(pad), pad > 0.0])
	var right := Vector2(into.y, -into.x) * float(p.s.x)
	var face := r.get_center() + into * float(p.s.z) * 0.45
	# Upper and lower, left and right compartments each have to be seen.
	var parts := [[0.0, 0.5]]
	if p.d.has("parts") or p.d.has("up"):
		parts = [[0.0, 0.8], [0.0, 0.2]] if String(p.d.get("type", "")) != "side" else [[-0.3, 0.5], [0.3, 0.5]]
	for part: Array in parts:
		var seen := false
		for e: Array in near:
			var eye := Vector3(e[1].x, EYES, e[1].y)
			for aim: Vector2 in [Vector2.ZERO, Vector2(-0.35, 0.0), Vector2(0.35, 0.0), Vector2(0.0, 0.35)]:
				if parts.size() > 1 and aim != Vector2.ZERO:
					continue
				var a := face + right * (float(part[0]) + aim.x)
				if _sees(eye, Vector3(a.x, lerpf(y0, y1, float(part[1]) + aim.y), a.y), others):
					seen = true
					break
			if seen:
				break
		if not seen:
			return false
	return true


## Is the way from an eye to a point on a piece free of the others and inside the room?
func _sees(eye: Vector3, at: Vector3, others: Array) -> bool:
	var length := eye.distance_to(at)
	if length > SEE + 0.1:
		return false
	for o: Array in others:
		var box: AABB = o[0]
		var hit: Variant = eye if box.has_point(eye) else box.intersects_segment(eye, at)
		# Things right at the piece don't hide it, unless you would search them instead.
		if hit != null and (o[1] or (hit as Vector3).distance_to(at) > 0.28):
			return false
	if not s.whole:
		for q in range(1, int(length / 0.12)):
			var p := eye.lerp(at, q * 0.12 / length)
			if not s.has_point(Vector2(p.x, p.z)):
				return false
	return true


# ------------------------------------------------------------------ finding room

func _clear(r: Rect2, ignore := Rect2()) -> bool:
	if not s.holds(r):
		return false
	for b: Rect2 in _blocked:
		if b.intersects(r):
			return false
	for list: Array in [_solids, _zones]:
		for b: Rect2 in list:
			if b.intersects(r) and b != ignore:
				return false
	return true


## Can you still get everywhere with something standing at r (and to that, if it is to be searched)?
func _way_past(r: Rect2, search := false) -> bool:
	return s.reach.is_open(_solids + [r], _must + [r] if search else _must, _open)


## _clear() and _way_past()
func _room_for(r: Rect2, search := false) -> bool:
	return _clear(r) and _way_past(r, search)


## Take away everything placed since _mark().
func _undo(mark: Array) -> void:
	pieces.resize(mark[0])
	_solids.resize(mark[1])
	_zones.resize(mark[2])
	_must.resize(mark[3])


func _mark() -> Array:
	return [pieces.size(), _solids.size(), _zones.size(), _must.size()]


## Free stretches of a wall for something `depth` deep from y0 to y1 above the floor, with
## `front` meters clear before it: [[t0, t1], ...].
func _spans(w: Dictionary, depth: float, y0: float, y1: float, front: float) -> Array:
	var iv := [[float(w.t0), float(w.t1)]]
	var on_floor := y0 < 0.05
	for q in 3:
		if not on_floor and q > 0:
			break
		var list: Array = [_blocked, _solids, _zones][q]
		if not on_floor:
			list = _blocked.filter(func(b): return S.seen_from(w, b)[2] < 0.12) if y0 < 1.2 else []
			# Nothing over a flight of stairs, and nothing thick where people get on and off.
			if s.flight.has_area():
				list = list + [s.flight.grow(0.05) if depth < 0.1 else s.landings.grow(0.05)]
		for r: Rect2 in list:
			var o := S.seen_from(w, r)
			if o[3] > 0.01 and o[2] < (depth + front if q == 1 else depth) - 0.005:
				iv = InteriorBuilder._cut(iv, float(o[0]) - 0.015, float(o[1]) + 0.015)
	for win: Array in w.windows:
		if y1 > float(win[2]) + 0.12 and y0 < float(win[3]):
			iv = InteriorBuilder._cut(iv, float(win[0]) - 0.03, float(win[1]) + 0.03)
	for p: Dictionary in pieces:
		if p.on < 0 and float(p.s.y) > 0.05 and y0 < float(p.y) + _height(p) and y1 > float(p.y):
			var o := S.seen_from(w, p.at)
			# Paper on the wall is only 1 cm thick.
			if o[3] > minf(0.01, float(p.s.z) * 0.4) and o[2] < maxf(depth - 0.005, 0.002):
				iv = InteriorBuilder._cut(iv, float(o[0]) - 0.02, float(o[1]) + 0.02)
	if not s.whole:
		# The room may be shallower here than its wall is long.
		var out := []
		for x: Array in iv:
			var from := NAN
			var t: float = x[0]
			while t < float(x[1]) - 0.001:
				var t1 := minf(t + 0.1, x[1])
				var ok := s.holds(S.strip(w, t, t1, 0.0, depth))
				if ok and is_nan(from):
					from = t
				if not is_nan(from) and (not ok or t1 >= float(x[1]) - 0.001):
					out.append([from, t1 if ok else t])
					from = NAN
				t = t1
		iv = out
	elif depth > (s.box.size.y if int(w.side) in [0, 2] else s.box.size.x) - 0.1:
		return []
	return iv


## The room a piece takes when it stands at an angle.
static func _turned(r: Rect2, turn: float) -> Rect2:
	if turn == 0.0:
		return r
	var a := absf(cos(turn))
	var b := absf(sin(turn))
	var size := Vector2(r.size.x * a + r.size.y * b, r.size.x * b + r.size.y * a)
	return Rect2(r.get_center() - size * 0.5, size)


func _put(d: Dictionary, size: Vector3, look: Dictionary, r: Rect2, side: int, y := 0.0, on := -1, turn := 0.0) -> int:
	var solid: bool = on < 0 and y < 0.3 and d.get("bump", true)
	pieces.append({"d": d, "s": size, "l": look, "at": r, "side": side, "y": y, "seed": rng.randi(), "turn": turn, "on": on, "solid": solid})
	if solid:
		_solids.append(_turned(r, turn))
	if on < 0 and d.has("lb") and s.reach.can_get_to(r):
		_must.append(r)
	return pieces.size() - 1


## Stand (or hang) a piece at t along a wall. Returns its number.
func _against(w: Dictionary, t: float, d: Dictionary, size: Vector3, look: Dictionary, y := 0.0, back := 0.0) -> int:
	var n := _put(d, size, look, S.strip(w, t, t + size.x, back, back + size.z), w.side, y)
	pieces[n]["wall"] = w
	pieces[n]["t"] = t
	if y < 0.05 and d.has("lb"):
		_zones.append(S.strip(w, t + 0.03, t + size.x - 0.03, back + size.z, back + size.z + ACCESS - 0.05))
	return n


## One of the designs of a group (see Cat.choose()).
func _choose(group: String, most_w := INF) -> Dictionary:
	return Cat.choose(rng, group, most_w)


func _look(d: Dictionary, own := false) -> Dictionary:
	var x := rng.randf()
	if own or x < 0.62:
		return Cat.look(rng, d, home.style, home.finish if rng.randf() < 0.7 else "", home.app)
	return Cat.look(rng, d, home.second if x < 0.86 else String(St.pick(rng, St.HOUSEHOLDS)), "", home.app)


## How much wider than a thing is deep a room has to be.
func _spare() -> float:
	return 0.75


## Find a place against some wall for a piece of a group. Returns its number, or -1.
##   where: "any", "middle" of the longest free stretch, "corner"
##   chance: how likely; walls: only these; y: hang it this high; below: no higher than this
func _add(group: String, chance := 1.0, where := "any", walls: Array = [], look := {}, front := ACCESS) -> int:
	if rng.randf() > chance:
		return -1
	if walls.is_empty():
		walls = s.walls
	var room := minf(s.box.size.x, s.box.size.y)
	for _try in 3:
		var d := _choose(group)
		if d.is_empty():
			return -1
		var size := Cat.size(rng, d)
		var y: float = d.get("hang", 0.0)
		var top := y + maxf(size.y, d.get("tall", 0.0))
		if top > s.height - 0.06 or size.z > room - _spare():
			continue
		var found := []
		var total := 0.0
		for w: Dictionary in walls:
			for x: Array in _spans(w, size.z, y, top, (front if d.has("lb") else 0.3) if y < 0.05 else 0.0):
				var spare := float(x[1]) - float(x[0]) - size.x
				if spare < 0.0:
					continue
				# Fill the small gaps first, and keep long walls for long things.
				var weight := 1.0 / (0.35 + spare) if where != "middle" else pow(spare + 0.4, 2.0)
				found.append([w, x, spare, weight])
				total += weight
		for _spot in mini(found.size(), 3):
			var n := found.size() - 1
			var roll := rng.randf() * total
			for q in found.size():
				roll -= found[q][3]
				if roll <= 0.0:
					n = q
					break
			var pick: Array = found.pop_at(n)
			total -= pick[3]
			var spare: float = pick[2]
			var t: float = pick[1][0]
			if where == "middle":
				t += spare * 0.5
			elif rng.randf() < 0.72:
				t += minf(spare, rng.randf_range(0.0, 0.10)) if rng.randf() < 0.5 else spare - minf(spare, rng.randf_range(0.0, 0.10))
			else:
				t += spare * rng.randf()
			if not s.whole and not s.holds(S.strip(pick[0], t, t + size.x, 0.01, size.z + 0.01)):
				continue
			if y < 0.3 and d.get("bump", true) and not _way_past(S.strip(pick[0], t, t + size.x, 0.0, size.z + 0.01), d.has("lb")):
				continue
			return _against(pick[0], t, d, size, look if not look.is_empty() else _look(d), y, 0.0 if y > 0.0 else 0.01)
	return -1


## Add several of a list of [group, chance] until the room is as full as this household likes it.
func _add_all(list: Array) -> void:
	for e: Array in list:
		_add(e[0], float(e[1]) * (0.55 + 0.6 * float(home.full)))


## Something on top of piece n. at: 0..1 along it (-1: anywhere).
func _on_top(n: int, group: String, at := -1.0, chance := 1.0, y := NAN, most := INF) -> int:
	if n < 0 or rng.randf() > chance:
		return -1
	var p: Dictionary = pieces[n]
	var room := minf(float(p.s.x) - 0.04, most)
	var d := _choose(group, room)
	if d.is_empty():
		return -1
	var size := Cat.size(rng, d, room)
	if size.x > room or size.z > float(p.s.z) + 0.02 and size.z > float(p.s.z) * 1.15:
		return -1
	var x := float(p.s.x) * at - size.x * 0.5 if at >= 0.0 else rng.randf_range(0.03, float(p.s.x) - size.x - 0.03)
	x = clampf(x, 0.0, float(p.s.x) - size.x)
	for o: Dictionary in pieces:
		if o.on == n and absf(float(o.x) + float(o.s.x) * 0.5 - x - size.x * 0.5) < (float(o.s.x) + size.x) * 0.5 + 0.02:
			return -1
	var z := clampf((float(p.s.z) - size.z) * 0.45, 0.0, 0.2)
	return _on_top_at(n, d, size, _look(d), x, z, y)


func _on_top_at(n: int, d: Dictionary, size: Vector3, look: Dictionary, x: float, z: float, y := NAN) -> int:
	var p: Dictionary = pieces[n]
	var into := S.inward(p.side)
	var right := Vector2(into.y, -into.x)
	var r: Rect2 = p.at
	var corner := Vector2(r.position.x if right.x + into.x > 0.0 else r.end.x, r.position.y if right.y + into.y > 0.0 else r.end.y)
	var a := corner + right * x + into * z
	var o := _put(d, size, look, Rect2(a, Vector2.ZERO).expand(a + right * size.x + into * size.z), p.side,
		float(p.y) + (float(p.s.y) if is_nan(y) else y), n)
	pieces[o]["x"] = x
	return o


## Pictures, mirrors and shelves: over low furniture where there is some, else on a bare wall.
func _hang(group: String, count: int, over := true) -> void:
	for _n in count:
		var d := _choose(group)
		if not d.has("hang"):
			continue
		var size := Cat.size(rng, d)
		var spots := []
		if over:
			for p: Dictionary in pieces:
				if p.has("wall") and p.on < 0 and float(p.y) < 0.05 and _height(p) < 1.25 and float(p.s.x) > size.x * 0.8:
					spots.append([p.wall, float(p.t) + float(p.s.x) * 0.5, maxf(float(d.hang), _height(p) + 0.22)])
		for w: Dictionary in s.walls:
			spots.append([w, rng.randf_range(float(w.t0) + size.x * 0.5, maxf(float(w.t1) - size.x * 0.5, float(w.t0) + size.x * 0.5)), float(d.hang)])
		for _try in 5:
			if spots.is_empty():
				break
			var sp: Array = spots.pop_at(rng.randi() % spots.size())
			var y: float = sp[2]
			if y + size.y > s.height - 0.08:
				continue
			var t: float = float(sp[1]) - size.x * 0.5
			if _spans(sp[0], size.z, y, y + size.y, 0.0).any(func(x): return t >= float(x[0]) and t + size.x <= float(x[1])) and not _doorway(sp[0], t, t + size.x):
				_against(sp[0], t, d, size, _look(d), y)
				break


## Is there a doorway in this stretch of a wall?
func _doorway(w: Dictionary, t0: float, t1: float) -> bool:
	for b: Rect2 in _blocked:
		var o := S.seen_from(w, b)
		if float(o[2]) < 0.05 and float(o[3]) > 0.6 and float(o[0]) < t1 and float(o[1]) > t0 and float(o[1]) - float(o[0]) < 3.2:
			return true
	return false


func _rug(group: String, c: Vector2, long_x: bool) -> void:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for f: float in [1.0, 0.8, 0.62]:
		var sz := Vector2(size.x, size.z) * f
		var r := Rect2(c - (sz if long_x else Vector2(sz.y, sz.x)) * 0.5, sz if long_x else Vector2(sz.y, sz.x))
		if s.holds(r) and not s.flight.intersects(r):
			_put(d, Vector3(sz.x, size.y, sz.y), _look(d), r, 0 if long_x else 3)
			return


# ------------------------------------------------------------------ rooms to live in

## Seats round a table: [rect of the table], n per long side.
func _table_and_chairs(group: String) -> bool:
	var long_x := s.box.size.x > s.box.size.y
	if rng.randf() < 0.15:
		long_x = not long_x
	for _try in 3:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var sz := Vector2(size.x, size.z) if long_x else Vector2(size.z, size.x)
		var c := s.box.get_center()
		for o: Vector2 in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7),
				Vector2(-0.7, -0.7), Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
			var r := Rect2(c + o - sz * 0.5, sz)
			if not _clear(r.grow(0.32)) or not _way_past(r):
				continue
			_rug("rug", r.get_center(), long_x)
			var look := _look(d)
			var side := 0 if long_x else 3
			var table := _put(d, size, look, r, side)
			_on_top(table, "tabletop", 0.5, 0.6)
			_chairs(r, look)
			return true
	return false


func _chairs(table: Rect2, look: Dictionary) -> void:
	var d := Cat.design("chair")
	var l := Cat.look(rng, d, look.style, look.finish)
	l.cloth = Color(St.pick(rng, FurnitureMaker.FABRIC_COLOURS), int(St.pick(rng, [K.CLOTH, K.TWEED, K.STRIPED, K.LEATHER, K.PLAID])) / 255.0)
	var size := Cat.size(rng, d)
	for side in 4:
		var a := 0 if side in [0, 2] else 1
		var length := table.size[a]
		var n := maxi(1, int((length - 0.1) / 0.58))
		for q in n:
			var t := table.position[a] + length * (q + 0.5) / n - size.x * 0.5
			var out := rng.randf_range(0.20, 0.30) if rng.randf() < 0.75 else rng.randf_range(0.36, 0.6)
			# Its back is away from the table, on the side it faces from.
			var w := {"side": side, "at": (table.position[1 - a] - out if side in [0, 3] else table.end[1 - a] + out)}
			var r := S.strip(w, t, t + size.x, 0.0, size.z)
			var turn := rng.randf_range(-0.12, 0.12) if out < 0.32 else rng.randf_range(-0.5, 0.5)
			if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b != table and b.intersects(r)) and rng.randf() < 0.93 and _way_past(_turned(r, turn)):
				_put(d, size, l, r, side, 0.0, -1, turn)


func _living() -> void:
	_tv_corner(true)
	_add_all([["bookcase", 0.8], ["curio", 0.35], ["media", 0.4], ["bookcase", 0.35], ["bar", 0.22], ["sideboard", 0.2], ["deskhome", 0.16], ["guns", 0.10],
		["logs", 0.10], ["clock", 0.12], ["slim", 0.25], ["armchair", 0.3]])
	if rng.randf() < 0.13:
		var p := _add("piano", 1.0, "middle")
		if p >= 0:
			_seat_before(p, "pianobench", 0.10)
	if home.kids:
		_add_all([["kidfloor", 0.5], ["kidshelf", 0.25]])
	_add("window", 0.3)
	_add("smalltrash", 0.35)
	_add("plant", 0.7, "corner")
	_add("floorlamp", 0.5, "corner")
	_add("plant", 0.3, "corner")
	_hang("picture", rng.randi_range(2, 5))
	_hang("hang", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.3 else 0)


## TV on one side, sofa facing it, and what goes round them.
func _tv_corner(full: bool) -> void:
	var big := rng.randf() < 0.14 and full
	# The wall with the most room before it is tried first; best is one with room for a sofa.
	var walls := s.walls.map(func(w): return [_tv_score(w), w])
	walls.sort_custom(func(a, b): return a[0] > b[0])
	var before := _mark()
	var tv := -1
	var sofa := -1
	for e: Array in walls:
		tv = _add("tvwall" if big else "tv", 1.0, "middle", [e[1]])
		if tv < 0 and big:
			tv = _add("tv", 1.0, "middle", [e[1]])
		sofa = _sofa_facing(pieces[tv]) if tv >= 0 else -1
		if sofa >= 0:
			break
		_undo(before)
		tv = -1
	if tv < 0:
		# Not opposite each other, then.
		if _add("sofa", 1.0, "middle", [], {}, 0.4) < 0 and _add("loveseat", 1.0, "middle", [], {}, 0.4) < 0:
			_add("armchair", 1.0, "corner")
		tv = _add("tv", 1.0, "middle")
		if tv >= 0:
			_screen_on(tv)
		_add("endtable", 0.8)
		return
	_screen_on(tv)
	var stand: Dictionary = pieces[tv]
	var w: Dictionary = stand.wall
	var side: int = w.side
	var axis := 0 if side in [0, 2] else 1
	var mid: float = pieces[sofa].middle
	var couch: Dictionary = pieces[sofa]
	var cloth: Color = couch.l.cloth
	var front: float = couch.d_tv
	var between := front - float(stand.s.z)
	if between > 1.65 and rng.randf() < 0.9:
		var d := _choose("coffee")
		var size := Cat.size(rng, d)
		if size.x < 1.6 and between - 0.38 - size.z > 0.55:
			var r := S.strip(w, mid - size.x * 0.5, mid + size.x * 0.5, front - 0.38 - size.z, front - 0.38)
			if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b.intersects(r)) and _way_past(r, true):
				var table := _put(d, size, _look(d), r, (side + 2) % 4)
				_on_top(table, "tabletop", -1.0, 0.45)
				if rng.randf() < 0.75:
					_rug("rug", r.get_center(), axis == 0)
	elif rng.randf() < 0.5:
		_rug("rug", S.strip(w, mid, mid, front - 0.7, front - 0.7).position, axis == 0)
	# End tables with lamps, and an armchair square to the sofa.
	var half := float(couch.s.x) * 0.5
	for e: float in ([-1.0, 1.0] if rng.randf() < 0.6 else [St.pick(rng, [-1.0, 1.0])]):
		var d := _choose("endtable")
		var size := Cat.size(rng, d)
		var t := mid + e * (half + 0.05 + size.x * 0.5) - size.x * 0.5
		var r := S.strip(w, t, t + size.x, front + float(couch.s.z) - size.z - 0.04, front + float(couch.s.z) - 0.04)
		if _room_for(r, true):
			var n := _put(d, size, _look(d), r, (side + 2) % 4)
			_on_top(n, "lamp", 0.5, 0.75)
	for e: float in [-1.0, 1.0]:
		if rng.randf() > (0.6 if full else 0.2):
			continue
		var d := _choose("armchair")
		var size := Cat.size(rng, d)
		var t := mid + half + 0.35 if e > 0.0 else mid - half - 0.35 - size.z
		var r := S.strip(w, t, t + size.z, front - 0.30 - size.x, front - 0.30)
		# It looks back along the wall, towards the middle.
		var into := Vector2()
		into[axis] = -e
		if _room_for(r):
			var l := _look(d)
			if rng.randf() < 0.6:
				l.cloth = cloth
			_put(d, size, l, r, FloorPlanner.side_of(into))


func _screen_on(tv: int) -> void:
	var stand: Dictionary = pieces[tv]
	if String(stand.d.id) == "entertainment":
		_on_top(tv, "screen", 0.5, 1.0, float(stand.s.y) * 0.30 + 0.01, float(stand.s.x) * 0.42)
	else:
		_on_top(tv, "screen", 0.5)


## A sofa, or something smaller, with a view of the TV. Returns its number, or -1.
func _sofa_facing(stand: Dictionary) -> int:
	var w: Dictionary = stand.wall
	var side: int = w.side
	var deep: float = stand.s.z
	var reach := (s.box.size.y if side in [0, 2] else s.box.size.x) - 0.12
	var mid := float(stand.t) + float(stand.s.x) * 0.5
	for group: String in ["sofa", "sofa", "loveseat", "armchair"]:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var far := reach - size.z
		# Against the wall opposite, or with a way past behind it.
		var spots := [far, far - 0.95] if far < deep + 3.2 else [deep + rng.randf_range(2.0, 2.6), far]
		for at: float in spots:
			if at < deep + 1.15:
				continue
			for o: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.3, -1.3]:
				var r := S.strip(w, mid + o - size.x * 0.5, mid + o + size.x * 0.5, at, at + size.z)
				if s.holds(S.strip(w, mid + o - size.x * 0.5, mid + o + size.x * 0.5, at - 0.5, at)) and _room_for(r):
					var n := _put(d, size, _look(d), r, (side + 2) % 4)
					pieces[n]["d_tv"] = at
					pieces[n]["middle"] = mid + o
					return n
	return -1


func _tv_score(w: Dictionary) -> float:
	var across := s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
	var best := 0.0
	for x: Array in _spans(w, 0.5, 0.0, 0.6, 0.5):
		best = maxf(best, float(x[1]) - float(x[0]))
	var glass := 0.0
	for win: Array in w.windows:
		glass += float(win[1]) - float(win[0])
	return minf(best, 2.4) + minf(across, 4.5) * 0.7 - glass * 0.5 + rng.randf() * 0.6


## A seat in front of piece n, facing it.
func _seat_before(n: int, group: String, gap: float) -> int:
	var p: Dictionary = pieces[n]
	var w: Dictionary = p.wall
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var mid: float = float(p.t) + float(p.s.x) * 0.5
	var r := S.strip(w, mid - size.x * 0.5, mid + size.x * 0.5, float(p.s.z) + gap, float(p.s.z) + gap + size.z)
	var turn := rng.randf_range(-0.5, 0.5) if group == "officechair" else 0.0
	if not s.holds(r) or _blocked.any(func(b): return b.intersects(r)) or _solids.any(func(b): return b.intersects(r) and b != p.at) or not _way_past(_turned(r, turn)):
		return -1
	return _put(d, size, _look(d), r, (int(w.side) + 2) % 4, 0.0, -1, turn)


func _foyer() -> void:
	_add("entry", 0.95, "middle")
	_add_all([["shoes", 0.7], ["halltree", 0.45], ["umbrella", 0.4], ["bench", 0.3], ["slim", 0.2], ["closet", 0.2]])
	_add("plant", 0.4, "corner")
	_hang("mirror", 1 if rng.randf() < 0.6 else 0)
	_hang("hallhang", 1 if rng.randf() < 0.6 else 0, false)
	_hang("picture", rng.randi_range(0, 2))
	_rug("mat", s.reach.points[0] if not s.reach.points.is_empty() else s.box.get_center(), rng.randf() < 0.5)


func _hall() -> void:
	_add("entry", 0.25, "any")
	_add("slim", 0.2)
	_hang("hallhang", 1 if rng.randf() < 0.3 else 0, false)
	_hang("picture", rng.randi_range(1, 3))


func _dining() -> void:
	if not (s.area > 13.0 and _table_and_chairs("bigdining")):
		_table_and_chairs("dining")
	_add_all([["hutch", 0.75], ["sideboard", 0.75], ["bar", 0.35], ["curio", 0.35], ["clock", 0.2], ["bookcase", 0.15], ["slim", 0.15]])
	_add("plant", 0.6, "corner")
	for n in pieces.size():
		if "sideboard" in pieces[n].d.g:
			_on_top(n, "lamp", 0.15, 0.4)
			_on_top(n, "tabletop", 0.6, 0.6)
	_hang("picture", rng.randi_range(1, 3))
	_hang("wallclock", 1 if rng.randf() < 0.3 else 0)


func _bedroom(whose: String) -> void:
	var narrow := minf(s.box.size.x, s.box.size.y)
	var kid := whose == "kid"
	var group := "smallbed" if kid or narrow < 2.75 else ("bigbed" if whose == "main" and narrow > 3.9 and rng.randf() < 0.5 else "bed")
	var bed := _place_bed(group)
	if bed < 0 and group != "smallbed":
		bed = _place_bed("smallbed")
	if bed >= 0:
		var b: Dictionary = pieces[bed]
		var stand := _choose("kidstand" if kid and rng.randf() < 0.6 else "nightstand", 0.7)
		var size := Cat.size(rng, stand)
		var look := _look(stand)
		for t: float in [float(b.t) - 0.04 - size.x, float(b.t) + float(b.s.x) + 0.04]:
			var r := S.strip(b.wall, t, t + size.x, 0.01, 0.01 + size.z)
			if _room_for(r, true) and _fits_wall(b.wall, t, size):
				var n := _against(b.wall, t, stand, size, look, 0.0, 0.01)
				_on_top(n, "lamp", 0.5, 0.75)
		if rng.randf() < 0.55:
			var m := S.strip(b.wall, float(b.t) - 0.4, float(b.t) + float(b.s.x) + 0.4, float(b.s.z) - 0.7, float(b.s.z) + 0.5)
			_rug("rug", m.get_center(), int(b.wall.side) in [0, 2])
		if rng.randf() < 0.45 and not kid:
			# A chest at the foot of the bed.
			var d := _choose("bedfoot", float(b.s.x))
			var sz := Cat.size(rng, d, float(b.s.x))
			var t := float(b.t) + (float(b.s.x) - sz.x) * 0.5
			var r := S.strip(b.wall, t, t + sz.x, float(b.s.z) + 0.03, float(b.s.z) + 0.03 + sz.z)
			if _room_for(r, true) and s.holds(S.strip(b.wall, t, t + sz.x, float(b.s.z), float(b.s.z) + sz.z + 0.65)):
				_put(d, sz, _look(d), r, b.wall.side)
	if kid:
		_add_all([["kiddresser", 0.95], ["kidfloor", 0.8], ["kidshelf", 0.8], ["kiddesk", 0.5], ["wardrobe", 0.45], ["kidfloor", 0.5], ["smalltrash", 0.5], ["hamper", 0.35]])
		_desk_things("kiddesk")
		_hang("kidpicture", rng.randi_range(2, 4))
		_hang("hang", 1 if rng.randf() < 0.3 else 0, false)
		return
	var dresser := _add("dresser", 0.95, "middle")
	if dresser >= 0 and not pieces[dresser].d.has("mirror"):
		if float(pieces[dresser].s.y) < 1.0 and float(pieces[dresser].s.x) > 1.1 and rng.randf() < 0.35:
			_on_top(dresser, "screen", 0.5)
		elif rng.randf() < 0.4 and float(pieces[dresser].s.y) < 1.0:
			_on_top(dresser, "lamp", 0.15)
			_on_top(dresser, "tabletop", 0.75, 0.6)
	_add_all([["wardrobe", 0.8], ["dresser", 0.35], ["slim", 0.3], ["hamper", 0.4], ["smalltrash", 0.5], ["bookcase", 0.3], ["vanitytable", 0.2], ["kiddesk", 0.2],
		["armchair", 0.2], ["bench", 0.2], ["box", 0.2], ["window", 0.15], ["safe", 0.06], ["gunfloor", 0.04]])
	_desk_things("kiddesk")
	_add("plant", 0.35, "corner")
	_add("floorlamp", 0.2, "corner")
	_hang("picture", rng.randi_range(1, 3))
	_hang("mirror", 1 if rng.randf() < 0.3 else 0)
	_hang("hang", 1 if rng.randf() < 0.2 else 0, false)


func _fits_wall(w: Dictionary, t: float, size: Vector3) -> bool:
	return _spans(w, size.z, 0.0, size.y, 0.0).any(func(x): return t >= float(x[0]) - 0.012 and t + size.x <= float(x[1]) + 0.012)


## Head against a wall, with a way in on one side at least.
func _place_bed(group: String) -> int:
	for _try in 2:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var found := []
		for w: Dictionary in s.walls:
			# Beds may stand under a window.
			for x: Array in _spans(w, size.z, 0.0, LOW, 0.25):
				var spare := float(x[1]) - float(x[0]) - size.x
				if spare < 0.0:
					continue
				var score := minf(spare, 1.5) + rng.randf() * 0.5
				for win: Array in w.windows:
					score -= 0.25
				found.append([score, w, x, spare])
		found.sort_custom(func(a, b): return a[0] > b[0])
		for f: Array in found:
			var spare: float = f[3]
			var in_corner := group == "smallbed" or spare < 0.95
			for part: float in ([0.0, 1.0] if rng.randf() < 0.5 else [1.0, 0.0]) if in_corner else [0.5, 0.0, 1.0]:
				var t: float = float(f[2][0]) + spare * part
				if _way_past(S.strip(f[1], t, t + size.x, 0.0, size.z + 0.01)):
					return _against(f[1], t, d, size, _look(d), 0.0, 0.01)
	return -1


## What the planner calls an office in a home can be many things.
func _spare_room(use: String) -> void:
	match use:
		"library":
			for _n in 3:
				_add("bookcase", 0.95)
			_add("armchair", 1.0, "corner")
			_add_all([["bookcase", 0.8], ["endtable", 0.8], ["floorlamp", 0.8], ["deskhome", 0.5], ["armchair", 0.5], ["curio", 0.4], ["bookcase", 0.6], ["clock", 0.3], ["piano", 0.2], ["smalltrash", 0.4]])
			_desk_things("")
			_rug("rug", s.box.get_center(), s.box.size.x > s.box.size.y)
		"play":
			_add_all([["kidshelf", 1.0], ["kidfloor", 1.0], ["kidfloor", 1.0], ["kiddesk", 0.7], ["kidfloor", 0.9], ["kidshelf", 0.6], ["tv", 0.5], ["box", 0.4], ["kiddresser", 0.3], ["armchair", 0.3], ["smalltrash", 0.5]])
			_desk_things("")
			for n in pieces.size():
				if "tv" in pieces[n].d.g:
					_screen_on(n)
			_rug("rug", s.box.get_center(), s.box.size.x > s.box.size.y)
			_hang("kidpicture", rng.randi_range(2, 5))
			return
		"store":
			_add_all([["shelving", 0.9], ["box", 1.0], ["tote", 0.9], ["wardrobe", 0.6], ["box", 0.9], ["attic", 0.8], ["shelving", 0.6], ["box", 0.8], ["attic", 0.6], ["tote", 0.6], ["bookcase", 0.4],
				["dresser", 0.4], ["cooler", 0.3], ["safe", 0.2], ["box", 0.6]])
			_hang("hang", rng.randi_range(0, 1), false)
			return
		"craft":
			var table := _add("deskhome", 1.0, "middle")
			_desk_things("")
			if table >= 0:
				_on_top(table, "lamp", 0.1, 0.5)
			_add_all([["bookcase", 0.8], ["slim", 0.8], ["box", 0.8], ["dresser", 0.5], ["tote", 0.7], ["kitchenrack", 0.3], ["deskhome", 0.4], ["officetrash", 0.8], ["closetfloor", 0.6], ["ottoman", 0.4]])
			_desk_things("")
		"den":
			_tv_corner(true)
			_add_all([["media", 0.8], ["bar", 0.6], ["minifridge", 0.5], ["bookcase", 0.5], ["guns", 0.15], ["smalltrash", 0.5], ["cooler", 0.15], ["clock", 0.1]])
			_hang("hang", rng.randi_range(0, 2), false)
		"hunting":
			_add_all([["gunsafe", 0.9], ["guns", 0.7], ["workbench", 0.3], ["gunfloor", 0.9], ["cooler", 0.6], ["wardrobe", 0.6], ["bench", 0.6], ["shoes", 0.6], ["closetfloor", 0.6], ["armchair", 0.5],
				["tote", 0.6], ["minifridge", 0.3], ["gunfloor", 0.5], ["bookcase", 0.3]])
			_hang("hang", rng.randi_range(1, 3), false)
		"guest":
			_bedroom("guest")
			return
		_:
			_office()
			return
	_add("plant", 0.4, "corner")
	_hang("picture", rng.randi_range(1, 4))


func _office() -> void:
	var desk := _add("desk", 1.0, "middle")
	if desk < 0:
		desk = _add("deskhome", 1.0)
	_desk_things("")
	_add_all([["filing", 0.9], ["bookcase", 0.85], ["officetrash", 0.8], ["officefloor", 0.6], ["bookcase", 0.5], ["office", 0.45], ["safe", 0.25], ["armchair", 0.35],
		["filing", 0.3], ["gunsafe", 0.12], ["guns", 0.10], ["box", 0.35], ["box", 0.25], ["loveseat", 0.12], ["minifridge", 0.12]])
	_add("plant", 0.5, "corner")
	_hang("picture", rng.randi_range(1, 4))
	_hang("hang", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.35 else 0)


## A chair at every desk, and what is on it.
func _desk_things(_group: String) -> void:
	for n in pieces.size():
		var p: Dictionary = pieces[n]
		if String(p.d.k) != "desk" or not p.has("wall") or p.has("seated") or not ("desk" in p.d.g or "deskhome" in p.d.g or "kiddesk" in p.d.g or "vanitytable" in p.d.g):
			continue
		p["seated"] = true
		_seat_before(n, "officechair" if not "vanitytable" in p.d.g and rng.randf() < 0.75 else "chair", -0.12)
		if not p.d.has("roll") and not p.d.has("mirror") and float(p.s.z) > 0.5:
			_on_top(n, "pc", 0.5, 0.7)
			_on_top(n, "lamp", 0.10, 0.4)


# ------------------------------------------------------------------ kitchens and bathrooms

## A fitted kitchen: base cabinets under a worktop, wall cabinets over it, and the appliances.
## `most`: how long it may get. Returns false if there is no wall for it.
func _fitted(most: float, todo := ["fridge", "stove", "sink"]) -> bool:
	var walls := []
	for w: Dictionary in s.walls:
		for x: Array in _spans(w, 0.66, 0.0, 0.80, ACCESS):
			if float(x[1]) - float(x[0]) > 0.9:
				walls.append([float(x[1]) - float(x[0]) + rng.randf() * 0.8, w, x])
	if walls.is_empty():
		return false
	walls.sort_custom(func(a, b): return a[0] > b[0])
	var left := most
	var n := 0
	for e: Array in walls:
		if n >= 3 or (todo.is_empty() and left < 0.6):
			break
		# Cabinets put up meanwhile may be in the way.
		for x: Array in _spans(e[1], 0.66, 0.0, 0.80, ACCESS):
			var length := minf(float(x[1]) - float(x[0]), left if todo.is_empty() else maxf(left, 0.95))
			if length < 0.9 or not _run_in_reach(e[1], x[0], x[1]):
				continue
			left -= _run(e[1], x, length, todo)
			n += 1
	return true


## With cabinets from t0 to t1, can you get to all of them?
func _run_in_reach(w: Dictionary, t0: float, t1: float) -> bool:
	var must := _must.duplicate()
	var n := ceili((t1 - t0) / 0.6)
	for q in n:
		must.append(S.strip(w, lerpf(t0, t1, float(q) / n), lerpf(t0, t1, (q + 1.0) / n), 0.0, 0.66))
	return s.reach.is_open(_solids + [S.strip(w, t0, t1, 0.0, 0.66)], must, _open)


const NEEDS := {"fridge": 0.95, "stove": 0.77, "sink": 0.84, "dishwasher": 0.60}


## One stretch of a kitchen from x[0] to x[1], `length` of it used. Takes from `todo` what it holds.
func _run(w: Dictionary, x: Array, length: float, todo: Array) -> float:
	var have := []
	var used := 0.0
	# If they can't all be here: first the sink, then the stove.
	for what: String in ["sink", "stove", "fridge"]:
		if what in todo and used + float(NEEDS[what]) <= length + 0.001:
			used += NEEDS[what]
			have.append(what)
			todo.erase(what)
	if "sink" in have and length - used > 0.95 and rng.randf() < 0.65:
		have.append("dishwasher")
		used += NEEDS.dishwasher
	# Cabinets fill the rest.
	var rest := length - used
	var units := []
	if rest >= 0.30:
		var c := maxi(1, ceili(rest / 0.92))
		if c < 4 and rest / c > 0.6 and rng.randf() < 0.4:
			c += 1
		for q in c:
			units.append(rest / c)
	else:
		length = used
	# At which end? Against a corner, if there is one.
	var t0: float = x[0]
	if float(x[1]) - t0 > length + 0.02 and (absf(float(x[1]) - float(w.t1)) < 0.05 and absf(t0 - float(w.t0)) > 0.05 or rng.randf() < 0.3):
		t0 = float(x[1]) - length
	# Best order: sink at the window, nothing tall before one, cabinets on either side of the stove.
	var best := []
	var best_cost := INF
	for flip in 2:
		for swap in 2:
			for a in units.size() + 1:
				for b in units.size() + 1 - a:
					var order := []
					if "fridge" in have:
						order.append("fridge")
					var parts := ["stove", "sink"] if swap == 0 else ["sink", "stove"]
					for q in a:
						order.append(units[q])
					if parts[0] in have:
						order.append(parts[0])
						if parts[0] == "sink" and "dishwasher" in have:
							order.append("dishwasher")
					for q in b:
						order.append(units[a + q])
					if parts[1] in have:
						order.append(parts[1])
						if parts[1] == "sink" and "dishwasher" in have:
							order.append("dishwasher")
					for q in units.size() - a - b:
						order.append(units[a + b + q])
					if flip == 1:
						order.reverse()
					var cost := _run_cost(w, t0, order) + rng.randf() * 0.25
					if cost < best_cost:
						best_cost = cost
						best = order
	var look: Dictionary = home.kitchen
	var t := t0
	var top_from := NAN
	for q in best.size() + 1:
		var what: Variant = best[q] if q < best.size() else "end"
		var width: float = 0.0 if q >= best.size() else (what if what is float else NEEDS[what])
		var under_top: bool = q < best.size() and (what is float or what in ["sink", "dishwasher"])
		if under_top and is_nan(top_from):
			top_from = t
		elif not under_top and not is_nan(top_from):
			var d := Cat.design("worktop")
			var tw := t - top_from
			var piece := _put(d, Vector3(tw, 0.04, 0.655), look, S.strip(w, top_from, t, 0.0, 0.655), w.side, COUNTER_Y - 0.04)
			_counter_things(piece, w, top_from, tw)
			top_from = NAN
		if q >= best.size():
			break
		if what is float:
			var d := _choose("base1" if width < 0.56 else "base2")
			_against(w, t, d, Vector3(width, 0.90, 0.61), look)
			_upper(w, t, width, "upper1" if width < 0.5 else "upper2")
		elif what == "sink":
			_against(w, t, Cat.design("base_sink"), Vector3(width, 0.90, 0.61), look)
			_upper(w, t, width, "upper2")
		elif what == "dishwasher":
			_against(w, t, Cat.design("dishwasher"), Vector3(width, 0.90, 0.62), _look(Cat.design("dishwasher"), true))
			_upper(w, t, width, "upper2")
		elif what == "stove":
			var d := _choose("stove")
			_against(w, t + 0.005, d, Vector3(width - 0.01, 0.93, 0.66), Cat.look(rng, d, home.style, "", home.app))
			# A chimney hood, or a flat one under a cabinet.
			if rng.randf() < 0.5 or not _upper(w, t, width, "hoodcab"):
				_upper(w, t, width, "hood")
			else:
				_upper(w, t, width, "hoodflat")
		else:
			var d := _choose("fridge", width - 0.02)
			var size := Cat.size(rng, d, width - 0.02)
			var deep := S.strip(w, t, t + width, 0.0, size.z)
			if not s.holds(deep) or _blocked.any(func(b): return b.intersects(deep)) or _solids.any(func(b): return b.intersects(deep)):
				size.z = 0.64
			_against(w, t + (width - size.x) * 0.5, d, size, Cat.look(rng, d, home.style, "", home.app))
			if size.y < 1.82:
				_upper(w, t + 0.01, width - 0.02, "uppershort")
		t += width
	return length


func _run_cost(w: Dictionary, t0: float, order: Array) -> float:
	var cost := 0.0
	var t := t0
	for q in order.size():
		var what: Variant = order[q]
		var width: float = what if what is float else NEEDS[what]
		for win: Array in w.windows:
			var over := minf(t + width, win[1]) - maxf(t, win[0])
			if over > 0.05 and not what is float:
				cost += {"fridge": 6.0, "stove": 2.5}.get(what, 0.0)
		if not what is float and what == "sink" and not w.windows.is_empty():
			var near := INF
			for win: Array in w.windows:
				near = minf(near, absf(t + width * 0.5 - (float(win[0]) + float(win[1])) * 0.5))
			cost += minf(near, 2.5)
		if not what is float and what == "stove":
			if q == 0 or q == order.size() - 1:
				cost += 0.8
			for o: int in [q - 1, q + 1]:
				if o >= 0 and o < order.size() and not order[o] is float and order[o] == "fridge":
					cost += 1.5
		t += width
	return cost


## A wall cabinet from t to t + width, if there is room for one.
func _upper(w: Dictionary, t: float, width: float, group: String) -> bool:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	size.x = width
	var y: float = d.hang
	if y + size.y > s.height - 0.05:
		return false
	# It may stand out from a corner a little: only what is on this wall matters.
	if not _spans(w, 0.1, y, y + size.y, 0.0).any(func(x): return t >= float(x[0]) - 0.025 and t + width <= float(x[1]) + 0.025):
		return false
	_against(w, t, d, size, home.kitchen if not group in ["hood", "hoodflat"] else Cat.look(rng, d, home.style, "", home.app), y)
	return true


func _counter_things(top: int, w: Dictionary, from: float, width: float) -> void:
	# Not on the sink.
	var taken := []
	for p: Dictionary in pieces:
		if p.has("wall") and p.wall == w and String(p.d.id) == "base_sink":
			taken.append([float(p.t) - from, float(p.t) + float(p.s.x) - from])
	var right := S.inward(w.side)
	var mirrored := Vector2(right.y, -right.x)[0 if int(w.side) in [0, 2] else 1] < 0.0
	var n := int(width / 0.55 * rng.randf_range(0.4, 0.9) * (0.5 + 0.5 * float(home.full)))
	var had := {}
	for _q in n:
		var d := _choose("counter", width - 0.05)
		if d.is_empty() or had.has(d.id):
			continue
		had[d.id] = true
		var size := Cat.size(rng, d)
		for _try in 4:
			var t := rng.randf_range(0.02, maxf(width - size.x - 0.02, 0.02))
			if t + size.x > width or taken.any(func(o): return t < float(o[1]) + 0.03 and t + size.x > float(o[0]) - 0.03):
				continue
			taken.append([t, t + size.x])
			_on_top_at(top, d, size, _look(d), width - t - size.x if mirrored else t, rng.randf_range(0.04, 0.12))
			break


func _kitchen(laundry: bool) -> void:
	_fitted(clampf(s.area * 0.34, 2.4, 6.2))
	if laundry:
		_laundry()
	_add("trash", 0.95)
	var big := s.area > 15.0
	if not (big and rng.randf() < 0.45 and _island()):
		if not _table_and_chairs("dining"):
			_add("kitchenrack", 0.6)
	_add_all([["pantry", 0.7], ["trash2", 0.35], ["kitchenrack", 0.4], ["hutch", 0.25 if big else 0.08], ["bar", 0.10], ["pantry", 0.2]])
	_add("plant", 0.25, "corner")
	_hang("wallclock", 1 if rng.randf() < 0.55 else 0)
	_hang("picture", rng.randi_range(0, 2))


func _island() -> bool:
	var d := _choose("island")
	var size := Cat.size(rng, d)
	var long_x := s.box.size.x > s.box.size.y
	var sz := Vector2(size.x, size.z) if long_x else Vector2(size.z, size.x)
	for o: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3), Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		var r := Rect2(s.box.get_center() + o - sz * 0.5, sz)
		if _clear(r.grow(0.3)) and _way_past(r, true):
			var side := (0 if long_x else 3) if rng.randf() < 0.5 else (2 if long_x else 1)
			var l: Dictionary = home.kitchen if rng.randf() < 0.6 else _look(d)
			var n := _put(d, size, l, r, side)
			var out := S.inward(side) * (ACCESS - 0.05)
			_zones.append(r.merge(Rect2(r.position + out, r.size)))
			_on_top(n, "tabletop", 0.3, 0.7)
			return true
	return false


## Washing machine and dryer.
func _laundry() -> void:
	if rng.randf() < 0.3 and _add("laundrystack") >= 0:
		return
	var w := _choose("washer")
	var size := Cat.size(rng, w)
	var dry := Cat.design("dryer")
	var app := {"app": St.pick(rng, ["app_white", "app_white", "gloss_grey", "almond"])}
	var look := Cat.look(rng, w, home.style, "", app.app)
	for wall: Dictionary in s.walls:
		for x: Array in _spans(wall, 0.76, 0.0, 0.94, ACCESS):
			if float(x[1]) - float(x[0]) < size.x + 0.70:
				continue
			var t: float = float(x[0]) + 0.03 if rng.randf() < 0.5 else float(x[1]) - size.x - 0.73
			if not _way_past(S.strip(wall, t, t + size.x + 0.73, 0.0, 0.76), true):
				continue
			_against(wall, t, w, size, look, 0.0, 0.03)
			_against(wall, t + size.x + 0.03, dry, Vector3(0.68, size.y, 0.74), look, 0.0, 0.01)
			return
	if _add("laundrystack") < 0:
		_add("washer")


func _bathroom(laundry: bool) -> void:
	# The tub first: it needs most room.
	if s.area > 3.6:
		var done := false
		for w: Dictionary in _shuffled(s.walls):
			for x: Array in _spans(w, 0.80, 0.0, LOW, 0.0):
				if float(x[1]) - float(x[0]) < 1.51 or done:
					continue
				var d := _choose("tub")
				var size := Cat.size(rng, d, float(x[1]) - float(x[0]))
				var low := absf(float(x[0]) - float(w.t0)) < 0.1
				var t: float = float(x[0]) if low or rng.randf() < 0.5 else float(x[1]) - size.x
				if _way_past(S.strip(w, t, t + size.x, 0.0, size.z)):
					_against(w, t, d, size, _look(d), 0.0, 0.0)
					done = true
			if done:
				break
	var look := Cat.look(rng, Cat.design("vanity_1"), home.bath)
	var toilet := _add("toilet", 1.0, "any", [], {}, 0.45)
	var vanity := -1
	for _try in 3:
		if vanity < 0:
			vanity = _add("vanity", 1.0, "any", [], look, 0.5)
	if vanity >= 0:
		var v: Dictionary = pieces[vanity]
		_hang_over(v, "medicine" if rng.randf() < 0.8 else "mirror", look)
	if toilet >= 0 and rng.randf() < 0.45:
		_hang_over(pieces[toilet], "overtoilet", look)
	if laundry:
		_laundry()
	_add_all([["bathtrash", 0.9], ["bathshelf", 0.6], ["hamper", 0.55], ["bathfloor", 0.25]])
	_hang("bathhang", 1 if rng.randf() < 0.35 else 0, false)
	if vanity >= 0 and rng.randf() < 0.7:
		var v: Dictionary = pieces[vanity]
		var m := S.strip(v.wall, float(v.t), float(v.t) + float(v.s.x), float(v.s.z) + 0.05, float(v.s.z) + 0.65)
		_rug("mat", m.get_center(), int(v.wall.side) in [0, 2])


func _shuffled(a: Array) -> Array:
	var out := a.duplicate()
	for q in range(out.size() - 1, 0, -1):
		var o := rng.randi() % (q + 1)
		var keep: Variant = out[q]
		out[q] = out[o]
		out[o] = keep
	return out


## A cabinet or mirror on the wall over the middle of piece p.
func _hang_over(p: Dictionary, group: String, look: Dictionary) -> void:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var t := float(p.t) + float(p.s.x) * 0.5 - size.x * 0.5
	var y: float = d.hang
	if _spans(p.wall, size.z, y, y + size.y, 0.0).any(func(x): return t >= float(x[0]) and t + size.x <= float(x[1])):
		_against(p.wall, t, d, size, look, y)


# ------------------------------------------------------------------ storage

func _closet(laundry: bool) -> void:
	if laundry:
		_laundry()
		_add_all([["laundry", 0.8], ["laundry", 0.5], ["hamper", 0.6]])
	else:
		_add("closetwall", 0.85, "middle")
		_add_all([["closet", 0.7], ["closet", 0.35]])
	_add_all([["closetfloor", 0.8], ["box", 0.7], ["shoes", 0.4], ["closetfloor", 0.5], ["box", 0.4], ["tote", 0.4], ["attic", 0.2]])


## Some have a generator for when the power fails. (Last and with dice of its own, so that all else stays as it was.)
func _generator_there(chance: float) -> void:
	var keep := rng
	rng = RandomNumberGenerator.new()
	rng.seed = hash([keep.state, "generator"])
	_add("generator", chance, "corner")
	rng = keep


func _garage(laundry: bool) -> void:
	if laundry:
		_laundry()
	_add("workbench", 0.8, "middle")
	_add_all([["toolchest", 0.7], ["shelving", 0.95], ["garagefridge", 0.4], ["garagecab", 0.6], ["shelving", 0.5], ["boiler", 0.35], ["bigtrash", 0.85], ["bigtrash", 0.6]])
	if s.area > 45.0:
		_add_all([["workbench", 0.4], ["shelving", 0.8], ["garagecab", 0.6], ["toolchest", 0.3], ["shelving", 0.4], ["gunsafe", 0.15]])
	_hang("garagehang", rng.randi_range(0, 3), false)
	_add_all([["garagetrash", 0.4], ["garagefloor", 0.9], ["box", 0.8], ["tote", 0.7], ["garagefloor", 0.8], ["box", 0.5], ["garagefloor", 0.6], ["cooler", 0.4], ["garagefloor", 0.5], ["tote", 0.4]])
	for n in pieces.size():
		if "workbench" in pieces[n].d.g and not pieces[n].d.has("up"):
			_on_top(n, "benchtop", 0.35, 0.5)
	_generator_there(0.2)


func _shed() -> void:
	_add("workbench", 0.55, "middle")
	_add_all([["shelving", 0.9], ["shed", 0.95], ["shed", 0.9], ["garagefloor", 0.8], ["box", 0.6], ["shed", 0.7], ["garagetrash", 0.3]])
	# More of it in bigger ones.
	for _n in mini(int(s.area / 7.0), 12):
		_add(St.pick(rng, ["shed", "shed", "garagefloor", "garagefloor", "box", "tote", "shelving", "toolchest", "garagecab", "bigtrash"]), 0.35 + 0.5 * float(home.full))
	_hang("garagehang", rng.randi_range(0, 2), false)
	for n in pieces.size():
		if "workbench" in pieces[n].d.g and not pieces[n].d.has("up"):
			_on_top(n, "benchtop", 0.35, 0.5)
	_generator_there(0.15)


# ------------------------------------------------------------------ one-room flats

func _studio() -> void:
	if s.area < 12.0:
		_add_all([["closet", 0.9], ["box", 0.8], ["shelving", 0.5], ["box", 0.5]])
		return
	_fitted(clampf(s.area * 0.12, 2.5, 4.2))
	_add("trash", 0.95)
	var bed := _place_bed("bed" if s.area > 22.0 else "smallbed")
	if bed >= 0:
		var b: Dictionary = pieces[bed]
		var stand := _choose("nightstand", 0.7)
		var size := Cat.size(rng, stand)
		for t: float in [float(b.t) - 0.04 - size.x, float(b.t) + float(b.s.x) + 0.04]:
			if _room_for(S.strip(b.wall, t, t + size.x, 0.01, 0.01 + size.z), true) and _fits_wall(b.wall, t, size):
				_on_top(_against(b.wall, t, stand, size, _look(stand), 0.0, 0.01), "lamp", 0.5, 0.7)
	_add("wardrobe", 0.9)
	_add("dresser", 0.85)
	if s.area > 20.0:
		_tv_corner(false)
	if s.area > 24.0:
		_table_and_chairs("dining")
	_add_all([["bookcase", 0.6], ["deskhome", 0.4], ["pantry", 0.35], ["shoes", 0.35], ["hamper", 0.3], ["smalltrash", 0.4], ["media", 0.2], ["box", 0.35], ["box", 0.2], ["slim", 0.25]])
	_desk_things("deskhome")
	_add("plant", 0.6, "corner")
	_add("floorlamp", 0.4, "corner")
	_hang("picture", rng.randi_range(2, 5))
	_hang("wallclock", 1 if rng.randf() < 0.3 else 0)
