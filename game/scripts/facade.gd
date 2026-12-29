class_name Facade
extends RefCounted
## Where the windows go. Every wall is laid out on its own: whole windows, centred in equal
## bays, half a meter or more from the corners, one row per storey at real sill heights.
## The outside mesh and the inside of a building use the same layout, so the two line up,
## and shaders/facade.gdshaderinc draws it.

## Window styles, shared with facade.gdshaderinc.
enum { NONE, HOUSE, SHUTTERS, APARTMENT, OFFICE, PUNCHED, SCHOOL, ARCHED, HIGH, SHOP, GARAGE, GLASSHOUSE,
	CURTAIN, DECK, BARN, TRUCK, FRONT, SLIT, BARRED }

## Extra vertex data: CUSTOM0 holds four floats.
const VERTEX_FLAGS := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
const MARGIN := 0.5          ## meters of plain wall at each corner
const STOREY := 3.2          ## typical storey, floor to floor
## Bay width aimed for, per style (0: no windows).
## Buildings are mostly wall: about a tenth of a house, an office or flats is window. More looks busy and costs time.
## SHOP is all glass and only for entrances of malls, big stores and hospitals. The fronts of shops are FRONT.
const BAY := [0.0, 4.2, 4.6, 6.0, 6.4, 5.4, 7.4, 5.6, 12.0, 3.0, 4.2, 1.6, 1.8, 6.0, 4.6, 5.2, 5.2, 2.4, 4.0]
## Narrowest wall that still gets one.
const MIN_WALL := [0.0, 2.6, 3.0, 2.8, 2.8, 2.6, 3.4, 3.0, 3.6, 2.4, 3.6, 1.8, 2.4, 4.0, 4.0, 5.0, 2.8, 2.2, 2.6]

## Businesses with a shop front on the street. (The chains bring their own windows, see plan().)
const SHOPS := ["store", "grocery", "convenience", "restaurant", "cafe", "bar", "salon", "lobby", "gym"]
## The same in every other low one of these.
const SOME_SHOPS := ["office", "bank", "clinic", "commercial"]
## Shares of the walls without a door that have no windows at all, by kind: [short ones, long ones].
const PLAIN_WALLS := {"house": [0.5, 0.1], "apartment": [0.7, 0.2], "hotel": [0.7, 0.2], "school": [0.6, 0.25], "church": [0.0, 0.0],
	"greenhouse": [0.0, 0.0], "skywalk": [0.0, 0.0], "parking": [0.0, 0.0]}
const LOW_PLAIN := [0.8, 0.5]      ## shops, offices and so on up to LOW storeys
const HIGH_PLAIN := [0.6, 0.25]
const TOWER_PLAIN := [0.5, 0.1]    ## from TOWER storeys
const LOW := 2
const TOWER := 10
const SHORT := {"house": 4.6, "apartment": 16.0, "hotel": 18.0, "school": 14.0}
## Kinds with no more than a strip of high windows in the side and back walls at street level.
const BLANK_SIDES := ["store", "grocery", "convenience", "gym", "theater"]
## One full-height storey. Above TALL meters only halls stay that way; a gym or a theater in a
## high-rise is just its street level.
const ONE_STOREY := ["grocery", "warehouse", "church", "garage", "shed", "barn", "greenhouse", "fire_station",
	"auto_service", "gym", "theater"]
const HALLS := ["warehouse", "church", "barn", "greenhouse", "shed"]
const TALL := 14.0
## Building classes that are never drawn with windows.
const BLANK := ["roof", "carport", "silo", "storage_tank", "tank", "bunker", "transformer_tower", "water_tower",
	"grandstand", "bridge", "hut", "garages"]


## [number of storeys, storey height] of a building with `avail` meters from floor to eaves.
static func storeys(kind: String, area: float, avail: float) -> Array:
	if kind in InteriorBuilder.SHOP_PARTS:
		# The walls go on above the ceiling, up to the edge of the roof.
		if kind == GunPawn.KIND and avail > McFatface.HEIGHT + 1.0 and avail < McFatface.TALL:
			return [1, GunPawn.BIG_CEILING]
		if kind == Dealer.KIND and avail < Dealer.TALLEST:
			return [1, Dealer.ceiling(avail)]
		if avail < McFatface.TALL:
			return [1, minf(avail, McFatface.CEILING)]
		var n := maxi(2, roundi(avail / STOREY))
		return [n, avail / n]
	if kind == SelfStorage.KIND:
		return [1, avail]
	if kind == "allmart":
		return [1, minf(avail, AllMart.CEILING if avail > Speedball.HEIGHT + 1.0 else Speedball.CEILING)]
	if (kind in ONE_STOREY and (avail < TALL or kind in HALLS)) or (area > 3000.0 and avail < 9.0):
		return [1, avail]
	var n := clampi(roundi(avail / STOREY), 1, InteriorBuilder.MAX_FLOORS)
	return [n, avail / n]


## [street level style, upper storeys' style] for one wall.
static func styles(kind: String, masonry: bool, floors: int, storey: float, front: bool, rnd: int) -> Array:
	match kind:
		"house":
			var h: int = SHUTTERS if rnd % 3 == 0 else HOUSE
			return [h, h]
		"garage":
			return [GARAGE if front and storey < 4.5 else NONE, NONE]
		"shed", "silo":
			return [NONE, NONE]
		"parking":
			return [DECK, DECK]
		"barn":
			return [BARN if front else NONE, NONE]
		"greenhouse":
			return [GLASSHOUSE, GLASSHOUSE]
		"apartment", "hotel":
			return [APARTMENT, APARTMENT]
		"school":
			return [SCHOOL, SCHOOL]
		"church":
			return [ARCHED, ARCHED]
		"skywalk":
			return [CURTAIN, CURTAIN]
		"warehouse", "fire_station", "auto_service":
			var over: int = OFFICE if floors > 1 else NONE
			if front and storey >= 4.0:
				return [TRUCK, over]
			return [HIGH if storey >= 4.4 else NONE, over]
	# Mostly walls with windows in them. All glass is for a few towers.
	var up: int = PUNCHED if masonry or rnd % 5 < 2 else OFFICE
	if floors >= TOWER and not masonry and rnd % 8 == 0:
		up = CURTAIN
	if front and (kind in SHOPS or kind in SOME_SHOPS and floors <= 3 and rnd % 2 == 0):
		return [FRONT, up]
	if kind in BLANK_SIDES:
		return [HIGH if storey >= 3.0 and kind != "theater" else NONE, up]
	return [up, up]


## Width of a window, as in facade.gdshaderinc.
static func window_width(style: int, bw: float) -> float:
	match style:
		HOUSE, SHUTTERS: return 1.0
		APARTMENT: return minf(1.8, bw - 0.7)
		OFFICE: return minf(1.9, bw - 0.7)
		PUNCHED: return 1.15
		SCHOOL: return minf(2.6, bw - 1.0)
		ARCHED, BARRED: return 1.3
		HIGH: return 2.2
		SHOP: return bw - 0.16
		GARAGE: return minf(2.7, bw - 0.4)
		GLASSHOUSE: return bw - 0.08
		CURTAIN: return bw - 0.1
		DECK: return bw - 0.6
		BARN: return minf(3.4, bw - 0.4)
		FRONT: return minf(2.2, bw - 0.6)
		SLIT: return 0.24
	return minf(3.8, bw - 0.5)


## Bays on a wall `seg` meters long: [count, bay width].
static func bays(ground: int, upper: int, seg: float) -> Array:
	var st := ground if ground != NONE else upper
	if st == NONE or seg < MIN_WALL[st]:
		return [0, 0.0]
	var room := seg - 2.0 * MARGIN
	# Big doors keep their size: as many as fit, at most a few.
	var n := clampi(roundi(room / BAY[st]) if st != GARAGE and st != TRUCK else int(room / BAY[st]), 1, 250)
	return [n, room / n]


## Facade of a whole building: {"id", "kind", "floor", "floors", "storey", "walls", "finish"
## (BuildingFinish)}. Also moves
## the plan's doors to where they fit between or instead of windows, and stores itself in the
## plan as "facade" for InteriorBuilder.
static func plan(b: Dictionary, t: Dictionary, door_plan: Dictionary, bi: int, occ: Dictionary) -> Dictionary:
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3 or b.has("farm"):
		return {}
	if door_plan.has("extra"):               # laid out before
		door_plan["extra"] = (door_plan.extra as Array).filter(func(d): return not d.has("rolls"))
	if b.has("cap"):
		return Capitol.look(ring, door_plan, building_id(t.i, t.j, bi))
	var area := InteriorBuilder._signed_area(ring)
	var wall_top: float = b.e if b.has("g") else b.t
	var floor0: float = door_plan.floor if door_plan.has("floor") else InteriorBuilder.floor_level(ring, t)
	if b.has("sky"):
		floor0 = float(b.b) + Skywalks.SLAB
	var avail := maxf(wall_top - floor0 - 0.02, 0.5)
	var cls := String(b.c)
	var kind: String = door_plan.get("kind", "")
	if kind == "":
		kind = BuildingKinds.classify(cls, [], absf(area), wall_top - float(b.b))
	if b.get("sky", "") == "walk":
		kind = "skywalk"
	elif cls == "parking":
		kind = "parking"
	elif cls in BLANK or avail < 2.3:
		kind = "silo"
	var st := storeys(kind, absf(area), avail) if not b.has("vv") else Vulvalean.storeys(b, kind, absf(area), avail)
	if Hospital.is_wing(b):
		st = Hospital.storeys(b, avail)
	if b.has("mall"):
		st = [1, 4.6]
	if b.has("stadium"):
		kind = Stadium.KIND
		st = [1, avail]
	if b.has("sky"):
		st = [1, avail]
	if b.get("tower", false):              # high floors, at a stadium
		st[0] = clampi(roundi(avail / 5.0), 1, 14)
		st[1] = avail / float(st[0])
	var rnd := absi(hash(ring[0]))
	var finish := BuildingFinish.of(b, kind, avail, t.i, t.j)
	var layer := roundi((finish.wall as Color).a * 255.0)
	var masonry := layer >= Surfaces.MASONRY_FIRST and layer <= Surfaces.MASONRY_LAST or layer in Apartments.BRICKWORK
	var doors := InteriorBuilder.all_doors(door_plan)
	var out := {"id": building_id(t.i, t.j, bi), "kind": kind, "floor": floor0, "floors": st[0], "storey": st[1],
		"rnd": rnd, "masonry": masonry, "top": wall_top - floor0, "finish": finish}
	var glass: Array = b.get("amt", b.get("mcf", b.get("vv", {}))).get("glass", []) if not Hospital.is_wing(b) else Hospital.windows(b, door_plan)
	if b.has("mall"):
		glass = Mall.windows(b)
	if b.has("stadium"):
		glass.resize(ring.size())
		glass.fill(NONE)
	if b.has("sto"):
		glass = SelfStorage.windows(b)
	if b.has("mh"):
		glass = TrailerParks.windows(b)
	if b.get("tower", false):
		glass = Stadium.windows(b, Vector2i(t.i, t.j), st[0])
	if kind == "apartment" and b.has("apt") and b.apt.own:
		glass = Apartments.windows(b.apt, ring, st[0], doors, rnd)
	if kind == "garage" and float(st[1]) < 4.5 and not door_plan.is_empty():
		_door_aside(door_plan, ring, area, floor0, t, occ, bi)
	var fronts := doors if not door_plan.has("aside") else [{"q": door_plan.aside}]
	var walls := layout(ring, area, kind, masonry, st[0], st[1], floor0, fronts, rnd, occ, bi, glass)
	out["walls"] = walls
	if not (door_plan.get("units", []) as Array).is_empty():
		# Shops side by side: their doors are where they are, and glass runs right up to them.
		for w: Dictionary in walls:
			w["run"] = int(w.g) == FRONT
	else:
		for d: Dictionary in doors:
			var w: Dictionary = walls[int(d.q)]
			var s := fit_door(w, float(d.s)) if not (d.has("back") or d.has("stay")) else float(d.s)
			if d.has("pair"):
				s = fit_pair(w, float(d.pair), float(d.off))
			var moved := InteriorBuilder._door_at(ring, area, d.q, s, floor0, t, InteriorBuilder.door_w(d))
			var c: Vector2 = moved.c
			var inward: Vector2 = moved.in
			if not InteriorBuilder._inside_other(occ, c - inward * 0.8, bi):
				if d.has("level") or d.has("deck"):
					moved.erase("ground")
				d.merge(moved, true)
	if not door_plan.is_empty():
		_big_doors(door_plan, ring, area, out, t, occ, bi)
		door_plan["facade"] = out
		if door_plan.has("apt") and kind == "apartment":
			Apartments.terraces(door_plan, t, ring, area, occ, bi)
	return out


## A front too narrow for a garage door beside the door for people: that one goes to the middle of another wall. "aside" is then
## the wall it was in, which is still the front.
static func _door_aside(plan: Dictionary, ring: PackedVector2Array, area: float, floor0: float, t: Dictionary, occ: Dictionary, bi: int) -> void:
	if plan.has("aside") or not (plan.get("extra", []) as Array).is_empty() or not (plan.get("units", []) as Array).is_empty():
		return
	var front := int(plan.q)
	var seg := ring[front].distance_to(ring[(front + 1) % ring.size()])
	var b := bays(GARAGE, NONE, seg)
	if int(b[0]) == 0 or fit_door({"n": b[0], "bw": b[1], "g": GARAGE}, -1.0) >= 0.0:
		return                           # no room at all, or enough for both
	var best := {}
	var least := INF
	for q in ring.size():
		var long := ring[q].distance_to(ring[(q + 1) % ring.size()])
		if q == front or long < InteriorBuilder.DOOR_W + 0.9:
			continue
		var d := InteriorBuilder._door_at(ring, area, q, (long - InteriorBuilder.DOOR_W) * 0.5, floor0, t)
		var inward: Vector2 = d.in
		if InteriorBuilder._inside_other(occ, d.c - inward * 0.8, bi) or InteriorBuilder._inside_other(occ, d.c - inward * 1.6, bi):
			continue
		# Rather in a side than in the back, and not high above the ground.
		var cost := maxf(floor0 - float(d.ground) - 0.4, 0.0) * 3.0 + (1.0 if inward.dot(plan.in) < -0.7 else 0.0) - minf(long, 6.0) * 0.1
		if cost < least:
			least = cost
			best = d
	if not best.is_empty():
		plan.merge(best, true)
		plan["aside"] = front


## The doors for cars and trucks in a wall (GARAGE, TRUCK) are real ones, like those of a mechanic: they roll up. They
## become "extra" doors of the plan ("bay", "rolls"), and the wall is plain where they were painted on.
static func _big_doors(plan: Dictionary, ring: PackedVector2Array, area: float, look: Dictionary, t: Dictionary, occ: Dictionary, bi: int) -> void:
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var style: int = w.g
		if not style in [GARAGE, TRUCK]:
			continue
		var bw: float = w.bw
		var many: int = w.n
		w.g = NONE
		if w.u == NONE:
			w.n = 0
		if int(w.from) > 0 or many == 0:
			continue
		var size := window_size(style, bw, look.storey)
		var paint := big_door_look(style, int(look.rnd))
		var others := InteriorBuilder.all_doors(plan).filter(func(d): return int(d.q) == q)
		for n in many:
			var s := MARGIN + (n + 0.5) * bw - size.x * 0.5
			if others.any(func(d): return s < float(d.s) + InteriorBuilder.door_w(d) and s + size.x > float(d.s)):
				continue
			var d := InteriorBuilder._door_at(ring, area, q, s, look.floor, t, size.x)
			if InteriorBuilder._inside_other(occ, d.c - (d.in as Vector2) * 0.8, bi):
				continue
			d.merge({"w": size.x, "h": size.z, "bay": true, "rolls": true, "use": "garage", "look": paint})
			plan.extra.append(d)


## Color and style of the doors of a garage (panels) or a hall for trucks (panels or slats), for door.gdshader.
static func big_door_look(style: int, rnd: int) -> Color:
	var r := rnd / 7
	var paint: Color = BIG_PAINTS[r % BIG_PAINTS.size()] if r / 16 % 100 < 45 else BIG_PAINTS[0]
	return Color(paint, (InteriorBuilder.DOOR_ROLL if style == TRUCK and r / 3 % 2 == 0 else InteriorBuilder.DOOR_SECTIONS) / 16.0)


const BIG_PAINTS := [Color(0.84, 0.84, 0.82), Color(0.76, 0.70, 0.60), Color(0.36, 0.28, 0.23), Color(0.42, 0.46, 0.50), Color(0.55, 0.36, 0.22)]


## Layout of every outside wall: per ring edge {"n": bays, "bw": bay width, "g", "u": styles at
## street level and above, "seg": length, "from": lowest storey with windows, "first": number of
## its first bay, counted round the building}.
static func layout(ring: PackedVector2Array, area: float, kind: String, masonry: bool, floors: int, storey: float,
		floor0: float, doors: Array, rnd: int, occ: Dictionary, self_bi: int, glass: Array = []) -> Array:
	var out := []
	var first := 0
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		var front := false
		for d in doors:
			front = front or int(d.q) == q
		var st := styles(kind, masonry, floors, storey, front, rnd)
		if q < glass.size() and glass[q] is Array:
			st = glass[q]                 # a hospital
		elif q < glass.size():
			# A restaurant or a weed shop: windows round the dining room. An All-Mart: all glass at its entrances.
			st = [glass[q] if glass[q] is int else ((SHOP if kind == "allmart" and storey > 4.0 else FRONT) if glass[q] else NONE), st[1] if floors > 1 else NONE]
		var from := 0
		if seg > 0.5 and not front and not occ.is_empty():
			var e := (p1 - p0) / seg
			var away := Vector2(e.y, -e.x) if area > 0 else Vector2(-e.y, e.x)
			for f in [0.15, 0.5, 0.85]:
				# Right against a neighbour: windows only above its roof.
				var top := InteriorBuilder.neighbour_top(occ, p0.lerp(p1, f) + away * (1.2 if kind == "house" else 3.0), self_bi)
				if top > floor0:
					from = maxi(from, ceili((top - floor0) / storey))
			if from >= floors:
				st = [NONE, NONE]
		var own: bool = q < glass.size()
		if not front and not own and _is_plain(kind, seg, floors, rnd, q):
			st = [NONE if is_glass(st[0]) else st[0], NONE if is_glass(st[1]) else st[1]]
		var b := bays(st[0], st[1], seg)
		if st.size() > 2:
			b = [st[2], (seg - 2.0 * MARGIN) / float(st[2])]       # a motel: so many for each room
		if front and not own and st[0] in [HOUSE, SHUTTERS, APARTMENT, OFFICE, PUNCHED, SCHOOL, FRONT] and int(b[0]) in [1, 2]:
			# The door takes the place of one window: another beside it, or one on both sides.
			var n := clampi(int((seg - 2.0 * MARGIN) / (2.3 if kind == "house" else 2.9)), 1, 3)
			b = [n, (seg - 2.0 * MARGIN) / n]
		elif front and own and st.size() < 3 and st[0] in [FRONT, OFFICE, PUNCHED, CURTAIN]:
			b = _bays_for_doors(b, seg, doors.filter(func(d): return int(d.q) == q))
		out.append({"n": b[0], "bw": b[1], "g": st[0], "u": st[1], "seg": seg, "from": from, "first": first})
		first += int(b[0])
	return out


## A number of bays that lets the doors of a chain or a hospital stay close to where they are planned, each in a bay of its own.
static func _bays_for_doors(b: Array, seg: float, doors: Array) -> Array:
	var room := seg - 2.0 * MARGIN
	var best := b
	var least := INF
	for n in range(maxi(1, int(b[0]) - 2), int(b[0]) + 4):
		var bw := room / n
		if bw < 2.7 and n > 1:
			break
		var taken := {}
		var cost := 0.5 * absi(n - maxi(int(b[0]), 3))
		for d: Dictionary in doors:
			var s := float(d.s) + InteriorBuilder.door_w(d) * 0.5 - MARGIN
			var bay := clampi(floori(s / bw), 0, n - 1)
			cost += absf(s - (bay + 0.5) * bw) + (100.0 if taken.has(bay) else 0.0)
			taken[bay] = true
		if cost < least:
			least = cost
			best = [n, bw]
	return best


## Is this a wall without windows, like most sides and backs of shops?
static func _is_plain(kind: String, seg: float, floors: int, rnd: int, q: int) -> bool:
	var share: Array = PLAIN_WALLS.get(kind, LOW_PLAIN if floors <= LOW else (HIGH_PLAIN if floors < TOWER else TOWER_PLAIN))
	return absi(hash(Vector2i(rnd, q))) % 100 < 100.0 * float(share[0 if seg < float(SHORT.get(kind, 10.0)) else 1])


## Size of a window: [width, sill, head], as window_size() in facade.gdshaderinc.
static func window_size(style: int, bw: float, storey: float) -> Vector3:
	var top := storey - 0.35
	var w := window_width(style, bw)
	match style:
		HOUSE, SHUTTERS: return Vector3(w, 0.85, minf(2.15, top))
		APARTMENT: return Vector3(w, 0.75, minf(2.2, top))
		OFFICE: return Vector3(w, 0.85, minf(2.55, top))
		PUNCHED: return Vector3(w, 0.75, minf(2.45, top))
		SCHOOL: return Vector3(w, 0.9, minf(2.75, top))
		ARCHED, BARRED: return Vector3(w, 1.3, clampf(storey - 1.4, 2.4, 5.6))
		HIGH: return Vector3(w, storey - 1.7, storey - 0.8)
		SHOP: return Vector3(w, 0.4, minf(2.6, top))
		GARAGE: return Vector3(w, 0.0, minf(2.15, top))
		GLASSHOUSE: return Vector3(w, 0.35, storey - 0.1)
		CURTAIN: return Vector3(w, 0.25, storey - 0.55)
		DECK: return Vector3(w, 1.05, storey - 0.5)
		BARN: return Vector3(w, 0.0, minf(3.2, top))
		FRONT: return Vector3(w, 0.65, minf(2.5, top))
		SLIT: return Vector3(w, 1.0, minf(2.0, top))       # a cell's: too narrow to get through
	return Vector3(w, 0.0, minf(3.7, top))


static func is_glass(style: int) -> bool:
	return not style in [NONE, GARAGE, DECK, BARN, TRUCK]


## Where a wall has windows or garage doors: Rect2s, meters along the wall and above the ground floor. `look`: from plan().
static func openings(look: Dictionary, w: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for level in range(int(w.from), int(look.floors)):
		var style: int = w.g if level == 0 else w.u
		if style == NONE:
			continue
		var size := window_size(style, w.bw, look.storey)
		for bay in int(w.n):
			out.append(Rect2(MARGIN + (bay + 0.5) * float(w.bw) - size.x * 0.5, level * float(look.storey) + size.y, size.x, size.z - size.y))
	return out


## Doors wide enough for a car or a truck, in facade.gdshaderinc: [widest, bay minus this].
const BIG_DOOR := {GARAGE: [2.7, 0.4], BARN: [3.4, 0.4], TRUCK: [3.8, 0.5]}


## Where a door that would start `s` meters along a wall goes: the middle of the nearest bay,
## or beside the garage doors (which are left out when there's no room).
static func fit_door(w: Dictionary, s: float) -> float:
	var n: int = w.n
	if n == 0:
		return s
	var bw: float = w.bw
	var dw := InteriorBuilder.DOOR_W
	if BIG_DOOR.has(int(w.g)):
		var big: Array = BIG_DOOR[int(w.g)]
		var gap: float = bw - minf(big[0], bw - float(big[1]))
		if n > 1 and gap >= dw + 0.1:
			return MARGIN + roundi(n * 0.5) * bw - dw * 0.5
		if MARGIN + gap * 0.5 >= dw + 0.3:
			return 0.2
		w.g = NONE
		return s
	var bay := clampi(floori((s + dw * 0.5 - MARGIN) / bw), 0, n - 1)
	return MARGIN + (bay + 0.5) * bw - dw * 0.5


## Do the windows at street level go right up to the doors?
static func runs(w: Dictionary) -> bool:
	return int(w.g) == SHOP or w.get("run", false)


## Two doors belong together, `off` to the left and right (< 0) of `mid` meters along a wall whose bays are wider than that: on
## either side of the pier between two bays, whose windows make way.
static func fit_pair(w: Dictionary, mid: float, off: float) -> float:
	var n: int = w.n
	var bw: float = w.bw
	if n < 2 or bw < 3.0 or BIG_DOOR.has(int(w.g)):
		return fit_door(w, mid + off - InteriorBuilder.DOOR_W * 0.5)
	return MARGIN + clampi(roundi((mid - MARGIN) / bw), 1, n - 1) * bw + off - InteriorBuilder.DOOR_W * 0.5


## Cut a wall around its doors (InteriorBuilder.door_gaps): [x0, x1, z0, z1, has windows] rectangles, meters along the
## wall and absolute heights. A door takes the place of its bay's street-level window; glass
## that runs() goes right up to the door.
static func pieces(w: Dictionary, gaps: Array, z_low: float, floor0: float, storey: float, z_top: float) -> Array:
	var seg: float = w.seg
	if gaps.is_empty():
		return [[0.0, seg, z_low, z_top, true]]
	var out := []
	var shop := runs(w) or int(w.n) == 0 or BIG_DOOR.has(int(w.g))   # nothing to take out
	var level := minf(floor0 + storey, z_top)
	var x := 0.0
	gaps.sort_custom(func(p, q): return p[0] < q[0])
	for gap: Array in gaps:
		var gs: float = gap[0]
		var door_w: float = gap[1]
		var door_h: float = gap[2]
		var a := gs
		var b := gs + door_w
		if not shop:
			var bw: float = w.bw
			a = MARGIN + clampi(floori((gs - MARGIN) / bw + 0.001), 0, int(w.n) - 1) * bw
			b = MARGIN + clampi(ceili((gs + door_w - MARGIN) / bw - 0.001), 1, int(w.n)) * bw
			a = clampf(minf(a, gs), x, seg)
			b = clampf(maxf(b, gs + door_w), x, seg)
		out.append([x, a, z_low, z_top, true])
		out.append([a, gs, z_low, level, false])
		out.append([gs + door_w, b, z_low, level, false])
		out.append([gs, gs + door_w, z_low, floor0, false])
		out.append([gs, gs + door_w, floor0 + door_h, level, shop])
		out.append([a, b, level, z_top, true])
		x = b
	out.append([x, seg, z_low, z_top, true])
	return out.filter(func(p): return p[1] - p[0] > 0.005 and p[3] - p[2] > 0.005)


## Pieces of a wall without windows over the top floor: the shader would draw another row where the wall goes on for more than half
## a storey, with no room behind it.
static func below_roof(cut: Array, look: Dictionary) -> Array:
	var high := float(look.floors) * float(look.storey)
	if float(look.top) - 0.02 < high + float(look.storey) * 0.5:
		return cut
	var z := float(look.floor) + high
	var out := []
	for pc: Array in cut:
		if pc[4] and pc[3] > z:
			if pc[2] < z:
				out.append([pc[0], pc[1], pc[2], z, true])
			out.append([pc[0], pc[1], maxf(pc[2], z), pc[3], false])
		else:
			out.append(pc)
	return out


## Vertex data for the shaders: UV2 and CUSTOM0 (see facade.gdshaderinc).
static func uv2(w: Dictionary) -> Vector2:
	return Vector2(w.first, w.bw) if int(w.n) > 0 else Vector2(0.0, -float(w.seg))


static func packed(w: Dictionary, windows := true) -> float:
	var st: int = (int(w.g) + 32 * int(w.u)) if windows else 0
	return float(st + 1024 * mini(w.from, 63) + 65536 * int(w.n))


## Number that tells buildings apart in the shader (exact in a 32-bit float).
static func building_id(i: int, j: int, bi: int) -> float:
	return float((posmod(i, 16) * 16 + posmod(j, 16)) * 16384 + bi + 1)


## CUSTOM0.w: height of the wall above the ground floor, and how far below it the siding goes
## on (where the ground falls away, so that the foundation stays a low strip).
static func packed_heights(top: float, skirt: float) -> float:
	return float(clampi(roundi(top * 20.0), 0, 16000) * 1024 + clampi(roundi(skirt * 20.0), 0, 1023))


## How far the wall from p0 to p1 goes on below the ground floor before its foundation shows.
static func skirt(t: Dictionary, p0: Vector2, p1: Vector2, floor0: float) -> float:
	var low := INF
	for f in [0.0, 0.5, 1.0]:
		var p := p0.lerp(p1, f)
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
	var drop := floor0 - low - 0.45
	return drop if drop > 0.35 else 0.0


## Add the four corners' UV2 and CUSTOM0 of a wall piece from x0 to x1 meters.
static func attributes(f: Dictionary, w: Dictionary, windows: bool, height: float,
		uv2s: PackedVector2Array, custom: PackedFloat32Array) -> void:
	var a := uv2(w)
	uv2s.append_array([a, a, a, a])
	var p := packed(w, windows)
	for k in 4:
		custom.append_array([f.storey, p, f.id, height])
