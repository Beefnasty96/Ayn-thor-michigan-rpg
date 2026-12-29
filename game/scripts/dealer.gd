class_name Dealer
extends RefCounted
## The car dealerships: wherever Michigan has one stands one of 18 parodies (data/dealers.json, written by
## tools/dealers.py). Fourteen sell one make's new cars and four sell used ones. prepare() turns the buildings
## there into dealerships before anything is built on the tile, like GunPawn's (whose plan, b["mcf"], they share), with
##   "kind"    "dealer"
##   "brand", "style"   FIRST + number of the chain
##   "high"    floor to the edge of the roof, if there's no other storey on top
##   "lay"     see _lay(): which rooms there are, and where
##   "show"    the wall with the door for the showroom's cars, or -1
##   "stand"   where cars stand inside: [[place in the tile, way it looks], ...]
##   "bays"    the doors of the service department for cars: [[middle in the tile, into the building, width], ...]
##   "raised"  how many cars are on its hoists (at most)
##   "count"   how many cars the dealership has altogether, 2 to 10: CarSpots puts the others outside
## DealerExterior draws the outside, DealerFurnish arranges the furniture. Safe on worker threads.

enum { FJORD, CHEVROLAME, PUICK, CADAVERLAC, CRISISLER, TOYOYO, HONDONT, MISSAN, HYUNDIE, KILLA, VOLKSWRECK, SUBARUDE, MAZDUMB, SNOBWORTH,
	LEMON, CARL, SHARK, CARMESS }
const NAMES := ["Fjord", "Chevrolame", "Puick GMSick", "Cadaverlac", "Crisisler Dodgy Creep Ram-It", "Toyoyo", "Hondon't", "Missan", "Hyundie", "Killa",
	"Volkswreck", "Subarude", "Mazdumb", "Snobworth Imports", "Lemon Aid Motors", "Crooked Carl's Used Cars", "Loan Shark Motors", "CarMess"]
## What the big signs say: short enough to be read from the road.
const SIGNS := ["FJORD", "CHEVROLAME", "PUICK GMSICK", "CADAVERLAC", "CRISISLER", "TOYOYO", "HONDON'T", "MISSAN", "HYUNDIE", "KILLA",
	"VOLKSWRECK", "SUBARUDE", "MAZDUMB", "SNOBWORTH", "LEMON AID", "CROOKED CARL'S", "LOAN SHARK", "CARMESS"]
const UNDER := ["", "", "", "", "DODGY CREEP RAM-IT", "", "", "", "", "", "", "", "", "IMPORTS", "MOTORS", "USED CARS", "MOTORS", ""]
const SLOGANS := ["BUILT FJORD ROUGH", "LIKE A ROCK: IT WON'T MOVE", "WE ARE PROFESSIONALLY SICK", "YOUR LAST RIDE", "GRAB LIFE BY THE DEBT", "PRICES GO UP AND DOWN",
	"HONDON'T ASK", "SOMETHING'S MISSAN", "HYUNDIE SOONER OR LATER", "IT'S TO DIE FOR", "FARTVERGNUGEN", "IT'S WHAT MAKES A SUBARUDE", "ZOOM DOOM", "YOU CAN'T AFFORD IT",
	"ALL SALES FINAL", "WOULD I LIE TO YOU?", "BUY HERE PAY FOREVER", "ONE BIG PILE OF CARS"]
## What the posters inside and out say. "|" starts a new line.
const POSTERS := ["0% DOWN|400% INTEREST", "NO CREDIT?|NO KNEECAPS?|NO PROBLEM!", "FREE CAR*|*NOT FREE|*NOT A CAR", "WE FINANCE|ANYBODY|TWICE", "YOUR TRADE-IN|IS WORTH|A SANDWICH",
	"UNDERCOATING|$1,999|IT'S PAINT", "TEST DRIVES|ENDED AT|THE LAKE", "96 MONTHS|THEN YOU MAY|SMILE", "ZERO DOWN|ZERO CLUE", "CHECK ENGINE|LIGHT IS A|FEATURE", "BLINKER FLUID|HALF PRICE",
	"HONEST DEALS|SOLD OUT", "SALE ENDS|WHEN THE|WORLD DOES", "ASK ABOUT|OUR FEES|FEE"]
const FIRST := 40            ## no other chain has style numbers that high
const KIND := "dealer"
## Rooms made by DealerFurnish. The first two are for customers.
const ROLES := ["dl_show", "dl_sales", "dl_service", "dl_lounge", "dl_finance", "dl_office", "dl_parts", "dl_store", "dl_restroom"]
const MAKES := 14            ## the first ones sell new cars of one make
const FEWEST := 2            ## cars at a dealership, all in all
const MOST := 10
const BIG := 1500.0          ## m2
const TALLEST := 14.0        ## floor to roof: whatever is higher has offices above the showroom
const SHACK := 135.0         ## m2, up to here it's an office on a lot of cars
const DOOR_WIDE := 3.4       ## doors for cars
const DOOR_HIGH := 2.95
const PITCH := 4.4           ## from bay to bay
const MOST_BAYS := 6
const STEEP := 1.5           ## no door for cars this high above the ground
const SHOW_WALL := 4.6       ## the piece of the front with the door for the showroom's cars
const SHOW_LONG := 5.4       ## room for a car in there
## What each sells: kinds of CarCatalog.
const STOCK := [
	["f_minus", "f_minus", "exploder", "rustang", "deranger", "fiasco", "econo_lie"],
	["silveradont", "silveradont", "tahoax", "slumburban", "corrodette", "scamaro", "malibooze", "impaler", "trailblunder", "silveradont_wt", "less_10", "crapalier", "disastro"],
	["lesobber", "roadmonster", "grand_scam", "nevermore", "nevermore", "yuckon"],
	["devile", "devile", "escalate", "escalate"],
	["ramshackle", "discharger", "unchallenged", "durangone", "scarokee", "scaravan", "dakoma", "magnumb", "peon", "tepid", "wiper"],
	["scamry", "scamry", "corolled", "tacoma_tose"],
	["civic_doody", "civic_doody", "discord", "cr_vomit"],
	["altercation", "altercation", "rogue_state"],
	["elantrash", "sonotta"],
	["soulless", "soulless", "sorrynto"],
	["jettison", "rabid"],
	["outburst", "outburst", "forlorner"],
	["mazdumb3", "me_ouch_a"],
	["bmwhy", "mercedeath", "porschlub", "land_roller"]]

static var _shops := {}      ## tile -> [[x, y, 0, sign, build, brand], ...]
static var _read := false
static var _lock := Mutex.new()


## Dealerships whose point is on a tile or just outside it (its building may be stored on this one).
static func shops_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dealers.json"))
		if data is Dictionary:
			for s: Array in data.stores:
				var at := Vector2i(floori(float(s[0]) / McFatface.TILE), floori(float(s[1]) / McFatface.TILE))
				if not _shops.has(at):
					_shops[at] = []
				_shops[at].append(s)
	_lock.unlock()
	var out := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for s: Array in _shops.get(k + Vector2i(di, dj), []):
				var p := Vector2(float(s[0]) - k.x * McFatface.TILE, (k.y + 1) * McFatface.TILE - float(s[1]))
				if Rect2(-80, -80, McFatface.TILE + 160, McFatface.TILE + 160).has_point(p):
					out.append(s)
	return out


static func is_shop(b: Dictionary) -> bool:
	return b.has("mcf") and b.mcf.get("kind", "") == KIND


static func title(mcf: Dictionary) -> String:
	return NAMES[int(mcf.brand) - FIRST]


## A kind of car this chain would have. r: 0 to 1.
static func sells(brand: int, r: float) -> String:
	if brand < STOCK.size():
		return STOCK[brand][mini(int(r * STOCK[brand].size()), STOCK[brand].size() - 1)]
	return CarCatalog.pick(0 if brand != CARMESS else 1, r)


# ------------------------------------------------------------------ the buildings

## Turn the buildings of this tile's dealerships into theirs. Works on a decoded tile, once, after the
## other chains have taken their buildings.
static func prepare(t: Dictionary) -> void:
	if t.has("dls") or t.get("open_water", false):
		return
	t["dls"] = []
	var shops := shops_near(Vector2i(t.i, t.j))
	if shops.is_empty():
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var buildings: Array = t.vec.buildings
	for s: Array in shops:
		var p := McFatface._local(t, s[0], s[1])
		var bi := McFatface._building_at(buildings, p)
		if bi < 0 and s[4] is Array and Rect2(0, 0, McFatface.TILE, McFatface.TILE).has_point(p):
			bi = buildings.size()
			buildings.append(McFatface._new_building(t, s[4]))
			buildings[bi].c = "retail"
		if bi < 0 or ["mcf", "amt", "mall", "stadium", "sky"].any(func(k): return buildings[bi].has(k)):
			continue
		var sign := {}
		if s[3] is Array:
			sign = {"at": McFatface._local(t, s[3][0], s[3][1]), "dir": Vector2.from_angle(-deg_to_rad(float(s[3][2]))), "tall": int(s[3][3]) == 1}
		make_shop(t, buildings, bi, p, sign, int(s[5]))


## brand: which chain, 0 to 17.
static func make_shop(t: Dictionary, buildings: Array, bi: int, p: Vector2, sign: Dictionary, brand: int) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return
	var seed_ := absi(hash([t.i, t.j, roundi(p.x), roundi(p.y), KIND]))
	var mcf := {"kind": KIND, "brand": FIRST + brand, "share": false, "to": Vector2.ZERO, "dining": 0.0, "glass": [], "doors": [], "lane": Vector2.ZERO,
		"style": FIRST + brand, "seed": seed_, "at": p, "sign": sign, "bi": bi, "tall": false, "high": McFatface.HEIGHT,
		"lay": {}, "show": -1, "stand": [], "bays": [], "raised": 0, "count": FEWEST}
	b["mcf"] = mcf
	t.dls.append(mcf)
	if String(b.c) in InteriorBuilder.NO_DOOR or String(b.c) in BuildingKinds.RESIDENTIAL:
		b.c = "retail"
	var fl := InteriorBuilder.floor_level(ring, t)
	var before := float(b.e if b.has("g") else b.t) - fl
	McFatface._flatten(b, ring, t)
	var area := absf(InteriorBuilder._signed_area(ring))
	mcf.tall = before > TALLEST
	if mcf.tall:
		b.t = fl + before
	else:
		mcf.high = 7.0 if area > BIG else 5.6 if area > 260.0 else 5.0 if area > SHACK else 4.0
		b.t = fl + float(mcf.high)
	_orient(t, buildings, bi, ring, sign)
	var ext := McFatface.extent(ring, mcf.to)
	mcf.lay = _lay(float(ext[0][1]) - float(ext[0][0]), float(ext[1][1]) - float(ext[1][0]), seed_)
	mcf.dining = mcf.lay.front
	mcf.count = how_many(area, seed_)
	_openings(b, ring)
	McFatface._clear_plants(t, b, sign)


## How many cars a dealership of `area` m2 has, those inside among them.
static func how_many(area: float, seed_: int) -> int:
	var from := 2 if area < 200.0 else 3 if area < 600.0 else 5 if area < BIG else 7
	return clampi(from + seed_ / 11 % 4, FEWEST, MOST)


## height of the rooms at street level.
static func ceiling(avail: float) -> float:
	return minf(avail, 3.3 if avail < 4.3 else 4.6 if avail < 6.4 else 5.2)


## The front looks at the road, wherever a car can stand before it.
static func _orient(t: Dictionary, buildings: Array, bi: int, ring: PackedVector2Array, sign: Dictionary) -> void:
	var fr := InteriorBuilder.Frame.new(ring)
	var c := CarSpots._middle(ring)
	var road: Vector2 = sign.at if not sign.is_empty() else c + fr.ex * 30.0
	var best := -INF
	for d: Vector2 in [fr.ex, -fr.ex, fr.ey, -fr.ey]:
		var ext := McFatface.extent(ring, d)
		var side := McFatface.right_of(d)
		var score := (road - c).normalized().dot(d) * 1.4 + 0.25 * minf((float(ext[1][1]) - float(ext[1][0])) / maxf(float(ext[0][1]) - float(ext[0][0]), 1.0), 2.0)
		for far: float in [1.5, 5.0, 9.0]:
			for k in 4:
				if McFatface._building_at_point(buildings, d * (float(ext[0][1]) + far) + side * lerpf(ext[1][0], ext[1][1], (k + 0.5) / 4.0), bi) >= 0:
					score -= 0.14
		# A front needs a wall that looks that way, not just a corner or a wing sticking out.
		var flat := 0.0
		var deep := clampf((float(ext[0][1]) - float(ext[0][0])) * 0.5, 7.0, 18.0) * 0.6
		var area := InteriorBuilder._signed_area(ring)
		for q in ring.size():
			var a := ring[q]
			var e := ring[(q + 1) % ring.size()] - a
			var out := Vector2(e.y, -e.x).normalized() * signf(area)
			if out.dot(d) > 0.8 and maxf(a.dot(d), (a + e).dot(d)) > float(ext[0][1]) - deep:
				flat = maxf(flat, e.length())
		score -= 1.6 * (1.0 - minf(flat / minf(12.0, (float(ext[1][1]) - float(ext[1][0])) * 0.7), 1.0))
		if score > best:
			best = score
			buildings[bi].mcf.to = d


# ------------------------------------------------------------------ the rooms

## The plan of a dealership `length` deep and `width` wide. p: meters from its front, q: from its right side as it looks at the road.
##   "front"    how deep the showroom is
##   "rooms"    [[role, p0, p1, q0, q1], ...]: later ones take their place from earlier ones
##   "hall"     q0, q1 of the showroom
##   "service"  [p0, p1, q0, q1] of the room with the hoists, or []
static func _lay(length: float, width: float, seed_: int) -> Dictionary:
	var out := {"front": length, "rooms": [], "hall": [0.0, width], "service": [], "length": length, "width": width, "small": false}
	var rooms: Array = out.rooms
	if length * width < SHACK or minf(length, width) < 7.0:
		out.small = true
		out.front = length if length < 8.2 else maxf(5.2, length * 0.62)
		rooms.append(["dl_sales", 0.0, out.front, 0.0, width])
		if length > float(out.front):
			if width >= 5.4:
				rooms.append(["dl_office", out.front, length, 2.2, width])
				rooms.append(["dl_restroom", out.front, length, 0.0, 2.2])
			else:
				rooms.append(["dl_office", out.front, length, 0.0, width])
	else:
		var front := clampf(length * 0.5, 7.0, 18.0)
		var rest := length - front
		if width >= 20.0 and (rest < 6.8 or width > length * 1.6):
			# The service department beside the showroom.
			var wide := clampf(width * 0.4, 7.2, 26.0)
			var deep := minf(length, 32.0)
			_main_part(out, length, width - wide)
			rooms.append(["dl_service", 0.0, deep, width - wide, width])
			out.service = [0.0, deep, width - wide, width]
			if length - deep > 3.0:
				_fill(rooms, deep, length, width - wide, width, ["dl_parts", "dl_store"], 14.0)
			else:
				rooms[-1][2] = length
				out.service[1] = length
		elif rest >= 11.0:
			var band := front + clampf(rest * 0.25, 3.6, 4.4)
			_main_part(out, band, width, front)
			var deep := minf(length, band + 26.0)
			if length - deep < 4.0:
				deep = length
			var wide := width if width < 44.0 else 38.0
			rooms.append(["dl_service", band, deep, 0.0, wide])
			out.service = [band, deep, 0.0, wide]
			if wide < width:
				_fill(rooms, band, deep, wide, width, ["dl_parts", "dl_store"], 14.0)
			if deep < length:
				_fill(rooms, deep, length, 0.0, width, ["dl_parts", "dl_store"], 14.0)
		elif rest >= 6.8 and width >= 10.0:
			var wide := maxf(6.2, width * 0.56)
			_main_part(out, front, width, front)
			rooms.append(["dl_service", front, length, width - wide, width])
			out.service = [front, length, width - wide, width]
			_offices(rooms, front, length, 0.0, width - wide)
		else:
			_main_part(out, length, width)
	if seed_ / 3 % 2 == 1:
		_mirror(out)
	return out


static func _mirror(lay: Dictionary) -> void:
	var width: float = lay.width
	for r: Array in lay.rooms:
		var q := width - float(r[3])
		r[3] = width - float(r[4])
		r[4] = q
	lay.hall = [width - float(lay.hall[1]), width - float(lay.hall[0])]
	if not lay.service.is_empty():
		lay.service = [lay.service[0], lay.service[1], width - float(lay.service[3]), width - float(lay.service[2])]


## The showroom from the front, offices behind it as far as `length`, and beside it where the building is very wide.
static func _main_part(out: Dictionary, length: float, width: float, front := 0.0) -> void:
	if front == 0.0:
		front = clampf(length * 0.58, 7.0, 18.0)
		if length - front < 2.8:
			front = length
	out.front = front
	var hall := width if width < 38.0 else 34.0
	out.hall = [0.0, hall]
	out.rooms.append(["dl_show", 0.0, front, 0.0, hall])
	if hall < width:
		_fill(out.rooms, 0.0, front, hall, width, ["dl_lounge", "dl_parts", "dl_finance", "dl_store"], 9.0)
	if length > front:
		_offices(out.rooms, front, length, 0.0, width)


## Restrooms, and who takes your money.
static func _offices(rooms: Array, p0: float, p1: float, q0: float, q1: float) -> void:
	var deep := p1 - p0
	var wide := q1 - q0
	if deep > 6.4 and wide < 6.4:
		# One behind the other.
		var m := p0 + deep * 0.5
		if wide >= 5.0:
			rooms.append(["dl_finance", p0, m, q0 + 2.2, q1])
			rooms.append(["dl_restroom", p0, m, q0, q0 + 2.2])
		else:
			rooms.append(["dl_restroom" if deep < 7.6 else "dl_finance", p0, m, q0, q1])
		rooms.append(["dl_office", m, p1, q0, q1])
		return
	var near := p1 if deep < 6.4 else p0 + clampf(deep * 0.4, 3.2, 5.0)
	var many := 2 if wide >= 15.0 else 1 if wide >= 5.4 else 0
	for n in many:
		rooms.append(["dl_restroom", p0, near, q0 + 2.2 * n, q0 + 2.2 * (n + 1)])
	_fill(rooms, p0, near, q0 + 2.2 * many, q1, ["dl_finance", "dl_office", "dl_lounge", "dl_finance", "dl_parts", "dl_store"], 4.4)
	if near < p1:
		_fill(rooms, near, p1, q0, q1, ["dl_parts", "dl_office", "dl_store"], 8.0)


## Rooms side by side, about `each` wide and in as many rows as it takes: what is first in the list comes first, then all over again.
static func _fill(rooms: Array, p0: float, p1: float, q0: float, q1: float, list: Array, each: float) -> void:
	var rows := maxi(1, roundi((p1 - p0) / maxf(each * 1.2, 7.0)))
	var cols := clampi(roundi((q1 - q0) / each), 1, 9)
	for r in rows:
		for c in cols:
			var n := r * cols + c
			rooms.append([list[n % list.size()] if n < list.size() else ["dl_store", "dl_parts"][n % 2], lerpf(p0, p1, float(r) / rows), lerpf(p0, p1, float(r + 1) / rows),
				lerpf(q0, q1, float(c) / cols), lerpf(q0, q1, float(c + 1) / cols)])


## The rooms as FloorPlanner's cells. `part`: the building, in its frame; to: its front; side_: what is to the right of that.
static func rooms(store: Dictionary, part: Rect2, to: Vector2, side_: Vector2, unit: int) -> Array:
	var a := 0 if absf(to.x) > 0.7 else 1
	var c := 1 - a
	var side := (1 if to.x > 0.0 else 3) if a == 0 else (2 if to.y > 0.0 else 0)
	var from_high := to[a] > 0.0
	var high := side_[c] > 0.0
	var out := []
	for e: Array in store.lay.rooms:
		var r := Rect2()
		r.position[a] = part.end[a] - float(e[2]) if from_high else part.position[a] + float(e[1])
		r.size[a] = float(e[2]) - float(e[1])
		r.position[c] = part.end[c] - float(e[4]) if high else part.position[c] + float(e[3])
		r.size[c] = float(e[4]) - float(e[3])
		out.append(FloorPlanner.cell(r, e[0], side, {"unit": unit, "hub": e[0] in ["dl_show", "dl_sales", "dl_service"]}))
	return out


## A place of the plan in the tile, and back.
static func point(mcf: Dictionary, ext: Array, p: float, q: float) -> Vector2:
	return (mcf.to as Vector2) * (float(ext[0][1]) - p) + McFatface.right_of(mcf.to) * (float(ext[1][1]) - q)


static func _pq(mcf: Dictionary, ext: Array, at: Vector2) -> Vector2:
	return Vector2(float(ext[0][1]) - at.dot(mcf.to), float(ext[1][1]) - at.dot(McFatface.right_of(mcf.to)))


# ------------------------------------------------------------------ walls and doors

## Glass where the showroom is, to the road and round the corner. At one end of the longest front: a wall for the door the
## showroom's cars came in by.
static func _openings(b: Dictionary, ring: PackedVector2Array) -> void:
	var mcf: Dictionary = b.mcf
	var lay: Dictionary = mcf.lay
	var brand: int = int(mcf.brand) - FIRST
	var area := InteriorBuilder._signed_area(ring)
	var ext := McFatface.extent(ring, mcf.to)
	var pane := (Facade.CURTAIN if not lay.small else Facade.FRONT) if brand < MAKES or brand == CARMESS else Facade.FRONT
	var longest := -1
	var most := 0.0
	var fronts := {}
	for least: float in [0.8, 0.8, 0.45, 0.45]:      # Slanted fronts only where there is no straight one.
		if most > 2.6:
			break
		if not fronts.is_empty():
			_mirror(lay)                             # The showroom at the other end.
		longest = -1
		most = 0.0
		for q in ring.size():
			var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var a := _pq(mcf, ext, ring[q])
			var c := _pq(mcf, ext, ring[(q + 1) % ring.size()])
			var facing := 1 if out.dot(mcf.to) > least and minf(a.x, c.x) < float(lay.front) * 0.6 else 2 if absf(out.dot(mcf.to)) < 0.3 else 0
			fronts[q] = facing
			if facing == 1:
				var on := minf(maxf(a.y, c.y), lay.hall[1]) - maxf(minf(a.y, c.y), lay.hall[0])
				if on > most:
					most = on
					longest = q
	var o := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		var a := _pq(mcf, ext, p0)
		var c := _pq(mcf, ext, p1)
		var cuts := [0.0]             # meters along the wall
		var glass := [0.0, 0.0]       # from, to
		var show := []
		if fronts[q] == 1:
			# As far as the showroom goes.
			var s0 := _along(a.y, c.y, seg, lay.hall[0])
			var s1 := _along(a.y, c.y, seg, lay.hall[1])
			glass = [clampf(minf(s0, s1), 0.0, seg), clampf(maxf(s0, s1), 0.0, seg)]
			if q == longest and most >= SHOW_WALL + 4.4 and float(lay.front) >= 6.6 and not lay.small and not mcf.tall:
				if int(mcf.seed) / 5 % 2 == 0:
					show = [glass[0], float(glass[0]) + SHOW_WALL]
					glass[0] += SHOW_WALL
				else:
					show = [float(glass[1]) - SHOW_WALL, glass[1]]
					glass[1] -= SHOW_WALL
		elif fronts[q] == 2 and brand < MAKES and not lay.small and (absf(minf(a.y, c.y) - float(lay.hall[0])) < 0.6 and float(lay.hall[0]) < 0.1 and a.y < float(lay.width) * 0.5 \
				or absf(maxf(a.y, c.y) - float(lay.hall[1])) < 0.6 and float(lay.hall[1]) > float(lay.width) - 0.1 and a.y > float(lay.width) * 0.5):
			var s0 := _along(a.x, c.x, seg, 0.0)
			var s1 := _along(a.x, c.x, seg, lay.front)
			glass = [clampf(minf(s0, s1), 0.0, seg), clampf(maxf(s0, s1), 0.0, seg)]
		if float(glass[1]) - float(glass[0]) < 2.4:
			glass = [0.0, 0.0]
		for s: float in glass + show:
			if s > 0.3 and s < seg - 0.3 and not cuts.any(func(x): return absf(x - s) < 0.3):
				cuts.append(s)
		cuts.sort()
		for n in cuts.size():
			var from: float = cuts[n]
			var to: float = cuts[n + 1] if n + 1 < cuts.size() else seg
			var mid := (from + to) * 0.5
			var p := p0.lerp(p1, from / maxf(seg, 0.001))
			var open := mid > float(glass[0]) and mid < float(glass[1])
			if not show.is_empty() and mid > float(show[0]) and mid < float(show[1]):
				mcf.show = mcf.glass.size()
			o.append_array([p.x, p.y])
			mcf.glass.append(pane if open else Facade.NONE)
			mcf.doors.append(open and fronts[q] == 1)
	b.o = o


## Where on a wall from a to c (its ends, measured along it) is x? In meters from its first end.
static func _along(a: float, c: float, seg: float, x: float) -> float:
	return (x - a) / (c - a) * seg if absf(c - a) > 0.01 else 0.0


## The doors of a dealership as plan_building() wants them, or {}: the customers', one for the showroom's cars, those of the
## service department, and one at the back. Notes in the plan (b["mcf"]) what became of them.
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, fl: float, occ: Dictionary, self_bi: int) -> Dictionary:
	var mcf: Dictionary = b.mcf
	var lay: Dictionary = mcf.lay
	var ext := McFatface.extent(ring, mcf.to)
	mcf.stand = []
	mcf.bays = []
	# Customers: in the middle of the longest glass.
	var main := {}
	var most := 0.0
	for q in ring.size():
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		if q >= mcf.doors.size() or not mcf.doors[q] or seg < InteriorBuilder.DOOR_W + 0.9 or seg <= most:
			continue
		var d := _door(ring, area, q, seg * 0.5 - InteriorBuilder.DOOR_W * 0.5, InteriorBuilder.DOOR_W, 0.0, "main", fl, t, occ, self_bi, mcf)
		if not d.is_empty():
			main = d
			most = seg
	if main.is_empty():
		return {}
	var extra := []
	var show := {}
	var high := minf(DOOR_HIGH, ceiling(float(b.t) - fl - 0.02) - 0.35)
	if int(mcf.show) >= 0:
		var q: int = mcf.show
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		show = _door(ring, area, q, (seg - DOOR_WIDE) * 0.5, DOOR_WIDE, high, "show", fl, t, occ, self_bi, mcf)
		if not show.is_empty():
			extra.append(show)
	var bays := _bays(b, t, ring, area, fl, occ, self_bi, ext, high) if not lay.service.is_empty() else []
	extra.append_array(bays)
	for d: Dictionary in bays:
		mcf.bays.append([d.c, d["in"], d.w])
	mcf.raised = mini(bays.size(), int(mcf.seed) / 17 % 3)
	if not show.is_empty():
		_stand(mcf, ring, ext, main, show)
	mcf.raised = clampi(mini(mcf.raised, int(mcf.count) - FEWEST - mcf.stand.size()), 0, 2)
	var back := _back_door(mcf, ring, area, fl, t, occ, self_bi, ext, extra)
	if not back.is_empty():
		extra.append(back)
	main["extra"] = extra
	main["units"] = []
	return main


static func _door(ring: PackedVector2Array, area: float, q: int, s: float, wide: float, high: float, use: String, fl: float, t: Dictionary, occ: Dictionary,
		self_bi: int, mcf: Dictionary) -> Dictionary:
	var for_cars := use in ["bay", "show"]
	var d := InteriorBuilder._door_at(ring, area, q, s, fl, t, wide)
	var side: Vector2 = d.e * (wide * 0.45)
	for p: Vector2 in ([d.c] if not for_cars else [d.c - side, d.c + side]):
		for far: float in ([0.8, 2.0] if not for_cars else [0.8, 2.0, 4.0, 6.0]):
			if InteriorBuilder._inside_other(occ, p - d["in"] * far, self_bi):
				return {}
	d["use"] = use
	if use == "main":
		return d
	d["back"] = true
	if use == "back":
		return d if fl - float(d.ground) < 1.6 else {}
	for p: Vector2 in [d.c - side, d.c + side]:
		var at: Vector2 = p - d["in"] * 1.0
		d.ground = minf(d.ground, MapTileBuilder.height_at(t, at.x, at.y))
	if fl - float(d.ground) > STEEP:
		return {}
	d.merge({"w": wide, "h": high, "bay": true, "look": door_look(mcf, use), "up": use == "bay" and absi(hash([mcf.seed, q, roundi(s * 4.0)])) % 5 == 0})
	return d


## Color and style of the doors for cars, for door.gdshader.
static func door_look(mcf: Dictionary, use: String) -> Color:
	var paint: Color = Color(0.82, 0.83, 0.84) if use == "show" or int(mcf.seed) / 7 % 2 == 0 else DealerArt.first(int(mcf.brand) - FIRST).lerp(Color(0.5, 0.5, 0.5), 0.35)
	return Color(paint, (InteriorBuilder.DOOR_SECTIONS if use == "show" or int(mcf.seed) / 29 % 3 != 0 else InteriorBuilder.DOOR_ROLL) / 16.0)


## Doors for cars in that wall of the service department which has room for most of them.
static func _bays(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, fl: float, occ: Dictionary, self_bi: int, ext: Array, high: float) -> Array:
	var mcf: Dictionary = b.mcf
	var room: Array = mcf.lay.service
	var to: Vector2 = mcf.to
	var side := McFatface.right_of(to)
	var ways := []                # [way out, how deep the room is behind that wall]
	if float(room[1]) > float(mcf.lay.length) - 0.2:
		ways.append([-to, float(room[1]) - float(room[0])])
	if float(room[2]) < 0.2:
		ways.append([side, float(room[3]) - float(room[2])])
	if float(room[3]) > float(mcf.lay.width) - 0.2:
		ways.append([-side, float(room[3]) - float(room[2])])
	if float(room[0]) < 0.2:
		ways.append([to, float(room[1]) - float(room[0])])
	var best := []
	for w: Array in ways:
		if float(w[1]) < 6.6:
			continue
		var found := []
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var seg := p0.distance_to(p1)
			if seg < PITCH or q == int(mcf.show):
				continue
			var e := (p1 - p0) / seg
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			if out.dot(w[0]) < 0.96:
				continue
			# The stretch of it that is the service department's.
			var a := _pq(mcf, ext, p0)
			var c := _pq(mcf, ext, p1)
			var n := 1 if absf(out.dot(to)) > 0.5 else 0
			var lo := _along(a[n], c[n], seg, room[0 if n == 0 else 2])
			var up := _along(a[n], c[n], seg, room[1 if n == 0 else 3])
			var s0 := maxf(minf(lo, up), 0.0) + 0.25
			var s1 := minf(maxf(lo, up), seg) - 0.25
			var many := clampi(int((s1 - s0) / PITCH), 0, MOST_BAYS - found.size())
			if many == 0:
				continue
			var pitch := minf((s1 - s0) / many, 5.6)
			var from := (s0 + s1 - pitch * many) * 0.5
			for k in many:
				var s := from + pitch * (k + 0.5)
				var at := p0 + e * s
				if not Geometry2D.is_point_in_polygon(at - out * 6.3 + e * 1.5, ring) or not Geometry2D.is_point_in_polygon(at - out * 6.3 - e * 1.5, ring):
					continue
				# (Behind it must be this room, where the outline goes in and out.)
				var in_ := _pq(mcf, ext, at - out * 1.0)
				if in_.x < float(room[0]) or in_.x > float(room[1]) or in_.y < float(room[2]) or in_.y > float(room[3]):
					continue
				var d := _door(ring, area, q, s - DOOR_WIDE * 0.5, DOOR_WIDE, high, "bay", fl, t, occ, self_bi, mcf)
				if not d.is_empty():
					found.append(d)
		if found.size() > best.size():
			best = found
	return best


## Where the showroom's cars stand: the first behind the door it came in by, all looking at the road.
static func _stand(mcf: Dictionary, ring: PackedVector2Array, ext: Array, main: Dictionary, show: Dictionary) -> void:
	var lay: Dictionary = mcf.lay
	var hall := float(lay.front) * (float(lay.hall[1]) - float(lay.hall[0]))
	var most := mini(1 if hall < 150.0 else 2 if hall < 330.0 else 3, int(mcf.count) - FEWEST)
	var from := _pq(mcf, ext, show.c)
	var door := _pq(mcf, ext, main.c)
	var way := signf(door.y - from.y)
	var q := from.y
	var turn := 0.0
	while mcf.stand.size() < most and q > float(lay.hall[0]) + 1.6 and q < float(lay.hall[1]) - 1.6:
		# (Room to walk before it, and behind it.)
		var p := maxf(from.x, 0.0) + 1.25 + SHOW_LONG * 0.5
		if absf(q - door.y) > 2.5 and p + SHOW_LONG * 0.5 + 0.9 < float(lay.front):
			var at := point(mcf, ext, p, q)
			var look := (mcf.to as Vector2).rotated(turn)
			var fits := true
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					fits = fits and Geometry2D.is_point_in_polygon(at + look * x * (SHOW_LONG * 0.5 + 0.5) + look.orthogonal() * y * 1.5, ring)
			if fits:
				mcf.stand.append([at, look])
		q += way * 5.2
		turn = 0.35 * way


## A door for whoever works there, into the service department or another room at the back.
static func _back_door(mcf: Dictionary, ring: PackedVector2Array, area: float, fl: float, t: Dictionary, occ: Dictionary, self_bi: int, ext: Array, others: Array) -> Dictionary:
	if mcf.lay.small:
		return {}
	for q in ring.size():
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		var e := (ring[(q + 1) % ring.size()] - ring[q]) / maxf(seg, 0.01)
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if seg < 2.4 or out.dot(mcf.to) > 0.3 or bool(mcf.doors[q]) or int(mcf.glass[q]) != Facade.NONE:
			continue
		for f: float in [0.5, 0.25, 0.75, 0.1, 0.9]:
			var s := clampf(seg * f, 1.0, seg - 1.0)
			var at := ring[q] + e * s
			if others.any(func(d): return int(d.q) == q and absf((d.c as Vector2).distance_to(at)) < float(d.w) * 0.5 + 0.9):
				continue
			var in_ := _pq(mcf, ext, at - out * 0.8)
			var role := ""
			for r: Array in mcf.lay.rooms:
				if in_.x > float(r[1]) and in_.x < float(r[2]) and in_.y > float(r[3]) + 0.7 and in_.y < float(r[4]) - 0.7:
					role = r[0]
			if not role in ["dl_service", "dl_parts", "dl_store", "dl_lounge"]:
				continue
			var d := _door(ring, area, q, s - InteriorBuilder.DOOR_W * 0.5, InteriorBuilder.DOOR_W, 0.0, "back", fl, t, occ, self_bi, mcf)
			if not d.is_empty():
				return d
	return {}


# ------------------------------------------------------------------ names

## Nobody else is listed in these buildings, and no other car dealer anywhere.
static func rename(buildings: Array, listings: Dictionary) -> void:
	for bi in buildings.size():
		if is_shop(buildings[bi]):
			listings[bi] = []


# ------------------------------------------------------------------ for DealerFurnish

## What it has to know, in the building's frame. "cars": where the showroom's cars stand. "service": see Vulvalean.brief().
static func brief(mcf: Dictionary, fr: InteriorBuilder.Frame) -> Dictionary:
	var out := {"cars": [], "keep": Rect2(), "raised": mcf.raised, "service": {}}
	for c: Array in mcf.stand:
		var way: Vector2 = c[1]
		var box := Rect2(fr.to_f(c[0]), Vector2.ZERO)
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				box = box.expand(fr.to_f((c[0] as Vector2) + way * x * SHOW_LONG * 0.5 + way.orthogonal() * y * 1.0))
		out.cars.append(box)
	if not mcf.stand.is_empty():
		# The way out of the first one.
		var c: Vector2 = mcf.stand[0][0]
		var side := (mcf.to as Vector2).orthogonal() * 1.5
		out.keep = Rect2(fr.to_f(c + side), Vector2.ZERO).expand(fr.to_f(c - side)).expand(fr.to_f(c + side + (mcf.to as Vector2) * 4.6)).expand(fr.to_f(c - side + (mcf.to as Vector2) * 4.6))
	if not mcf.bays.is_empty():
		var side := FloorPlanner.side_of(fr.dir_f(mcf.bays[0][1]))
		var a := 0 if side in [0, 2] else 1
		out.service = {"brand": 0, "type": Vulvalean.REPAIR, "seed": mcf.seed, "front": side, "line": fr.to_f(mcf.bays[0][0])[1 - a], "small": false, "booth": -1,
			"bays": (mcf.bays as Array).map(func(b): return [fr.to_f(b[0])[a], float(b[2]) + 0.9, fr.to_f(b[0])[1 - a]])}
	return out


## Where no stairs may go, in the building's frame: the cars of the showroom, their way out, and what is behind the doors of the service department.
static func for_cars(mcf: Dictionary, fr: InteriorBuilder.Frame) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var b := brief(mcf, fr)
	for r: Rect2 in b.cars:
		out.append(r)
	if (b.keep as Rect2).has_area():
		out.append(b.keep)
	for d: Array in mcf.bays:
		var e: Vector2 = (d[1] as Vector2).orthogonal() * float(d[2]) * 0.5
		out.append(Rect2(fr.to_f(d[0] + e), Vector2.ZERO).expand(fr.to_f(d[0] - e)).expand(fr.to_f(d[0] + e + (d[1] as Vector2) * 6.6)).expand(fr.to_f(d[0] - e + (d[1] as Vector2) * 6.6)))
	return out
