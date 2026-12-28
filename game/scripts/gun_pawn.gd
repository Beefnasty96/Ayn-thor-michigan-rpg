class_name GunPawn
extends RefCounted
## The gun stores and the pawn shops: wherever Michigan has one stands a store of one of eight chains
## (data/gun_pawn.json, written by tools/gun_pawn.py). Four sell guns:
##   Right to Bare Arms     a hunting lodge run by a bear with a bodybuilder's arms; has the big hunting stores
##   Granny Get Your Gun    pink, flowers and lace, cookies with every gun
##   The Second Amendmint   mint green and candy stripes, a peppermint with a musket
##   The Compensator        black, chrome and flames, a very small man with a very big gun
## and four lend money:
##   The Prawn Shop         by the sea, His Prawnness wears a monocle
##   Pawn of the Dead       a graveyard, they buy from anybody
##   Pawnography            pink neon and red curtains, with lawn mowers behind them
##   Hock-a-Loogie          a saloon, watch the spittoons
## prepare() turns the buildings there into shops before anything is built on the tile, like WeedShop's
## (whose plan, b["mcf"], they share), with
##   "kind"    "gunpawn"
##   "brand", "style"   FIRST + number of the chain: no other chain has numbers that high
##   "high"    floor to the edge of the roof, if there's no other storey on top
## rooms() lays out the inside. GunPawnExterior draws the outside, GunPawnFurnish arranges the furniture.
## Safe on worker threads.

enum { BARE_ARMS, GRANNY, MINT, COMPENSATOR, PRAWN, DEAD, PAWNO, LOOGIE }
const NAMES := ["Right to Bare Arms", "Granny Get Your Gun", "The Second Amendmint", "The Compensator",
	"The Prawn Shop", "Pawn of the Dead", "Pawnography", "Hock-a-Loogie"]
const FIRST := 20
const KIND := "gunpawn"
const LISTING := "gunpawn_shop"
## Rooms made by GunPawnFurnish. The first two are for customers.
const ROLES := ["gp_sales", "gp_hall", "gp_smith", "gp_armory", "gp_ammo", "gp_range", "gp_class", "gp_bench", "gp_pledges", "gp_odd", "gp_loans",
	"gp_crew", "gp_office", "gp_restroom"]
const NEXT_DOOR := 7.0       ## neighbours in a row of shops leave it this much room to each side
const WIDEST := 45.0         ## no shop in a row is wider than this
const LOWEST := 3.0          ## floor to eaves
const COURTYARD := 1500.0    ## a yard inside its building (m2) that gets a roof: nobody could go in otherwise
const BIG := 1500.0          ## m2, from here on it's a big hunting store (or a very big pawn shop)
const BIG_HIGH := 8.2        ## floor to the edge of their roof
const BIG_CEILING := 5.4
const TILE_OF_HALL := 17.0   ## the sales floor of a big one comes in pieces about this large
const ENTRANCE := 12.0       ## a longer front has windows only in the middle, this wide: one on each side of the door
## The kind of windows of each chain. Few and small: what they have inside is better not seen from everywhere.
const WINDOWS := [Facade.HOUSE, Facade.SHUTTERS, Facade.HOUSE, Facade.PUNCHED, Facade.HOUSE, Facade.HOUSE, Facade.FRONT, Facade.HOUSE]

static var _shops := {}      ## tile -> [[x, y, share, sign, build, brand], ...]
static var _read := false
static var _lock := Mutex.new()


## Shops whose point is on a tile or just outside it (its building may be stored on this one).
static func shops_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/gun_pawn.json"))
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


static func sells_guns(style: int) -> bool:
	return style - FIRST < PRAWN


# ------------------------------------------------------------------ the buildings

## Turn the buildings of this tile's shops into theirs. Works on a decoded tile, once, after the
## other chains have taken their buildings.
static func prepare(t: Dictionary) -> void:
	if t.has("gps") or t.get("open_water", false):
		return
	t["gps"] = []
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
		if bi < 0 or buildings[bi].has("mcf") or buildings[bi].has("amt") or buildings[bi].has("mall"):
			continue
		var sign := {}
		if s[3] is Array:
			sign = {"at": McFatface._local(t, s[3][0], s[3][1]), "dir": Vector2.from_angle(-deg_to_rad(float(s[3][2]))), "tall": int(s[3][3]) == 1}
		make_shop(t, buildings, bi, p, int(s[2]) == 1, sign, int(s[5]))


## brand: which chain, 0 to 7.
static func make_shop(t: Dictionary, buildings: Array, bi: int, p: Vector2, share: bool, sign: Dictionary, brand: int) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return
	var seed_ := absi(hash([t.i, t.j, roundi(p.x), roundi(p.y), KIND]))
	var mcf := {"kind": KIND, "brand": FIRST + brand, "share": share, "to": Vector2.ZERO, "dining": 0.0, "glass": [], "doors": [], "lane": Vector2.ZERO,
		"style": FIRST + brand, "seed": seed_, "at": p, "sign": sign, "bi": bi, "tall": false, "high": McFatface.HEIGHT}
	b["mcf"] = mcf
	t.gps.append(mcf)
	mcf["sealed"] = not share and brand < PRAWN and Ransack.locked_up(seed_)
	if String(b.c) in InteriorBuilder.NO_DOOR:
		b.c = "retail"
	if share:
		var yards := 0.0
		for hole: Array in b.i:
			yards += absf(InteriorBuilder._signed_area(InteriorBuilder._ring({"o": hole})))
		if yards < COURTYARD:
			b.i = []
		# On a slope some low ones have no room for a door at the uphill end.
		var low := LOWEST - (float(b.e if b.has("g") else b.t) - InteriorBuilder.floor_level(ring, t))
		if low > 0.0:
			b.t = float(b.t) + low
			if b.has("g"):
				b.e = float(b.e) + low
		return
	var fl := InteriorBuilder.floor_level(ring, t)
	var before := float(b.t) - fl
	McFatface._flatten(b, ring, t)
	if absf(InteriorBuilder._signed_area(ring)) > BIG and before < McFatface.TALL * 1.7:
		mcf.tall = false
		mcf.high = BIG_HIGH
		b.t = fl + BIG_HIGH
	McFatface._orient(t, buildings, bi, ring, sign)
	mcf.lane = Vector2.ZERO             # nobody buys a gun, or pawns a tuba, from a car
	var ext := McFatface.extent(ring, mcf.to)
	mcf.dining = front_depth(float(ext[0][1]) - float(ext[0][0]), float(ext[1][1]) - float(ext[1][0]))
	_openings(b, ring)
	McFatface._clear_plants(t, b, sign)


## How much of a shop's length its front takes, with the customers.
static func front_depth(length: float, width := 12.0) -> float:
	if length * width > BIG:
		return length * 0.58
	var most := 15.0 if length < 30.0 else length * 0.45
	return clampf(length * 0.52, minf(length, 6.0), minf(most, 19.0))


## Windows and doors only in the street front, in a long one only round the entrance.
static func _openings(b: Dictionary, ring: PackedVector2Array) -> void:
	var mcf: Dictionary = b.mcf
	var area := InteriorBuilder._signed_area(ring)
	var o := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		var e := (p1 - p0) / maxf(seg, 0.001)
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var front := out.dot(mcf.to) > 0.8
		var cuts := [0.0]
		if front and seg > ENTRANCE + 2.5:
			cuts = [0.0, (seg - ENTRANCE) * 0.5, (seg + ENTRANCE) * 0.5]
		for n in cuts.size():
			var p := p0 + e * float(cuts[n])
			o.append_array([p.x, p.y])
			var open: bool = front and (cuts.size() == 1 or n == 1)
			mcf.glass.append(WINDOWS[int(mcf.style) - FIRST] if open else Facade.NONE)
			mcf.doors.append(open)
	b.o = o


# ------------------------------------------------------------------ names

## Whoever is listed in these buildings: the eight chains, and no other gun store or pawn shop any more.
static func rename(buildings: Array, listings: Dictionary) -> void:
	var real := RegEx.create_from_string("(?i)(?<!s)pawn|firearm|\\bguns?\\b|\\bammo\\b|shooting (center|range|sports)|armory|\\barms\\b|cabela|bass pro|sportsman.?s warehouse|jay.?s sporting|gander (mountain|outdoor)")
	for bi: int in listings:
		var ours := bi < buildings.size() and is_shop(buildings[bi])
		listings[bi] = (listings[bi] as Array).filter(func(p):
			return not String(p.k).contains("pawn") and not String(p.k).contains("firearm") and not (ours and real.search(String(p.n)) != null))
	for bi in buildings.size():
		if is_shop(buildings[bi]):
			if buildings[bi].mcf.share:
				listings[bi] = _row(buildings[bi], listings.get(bi, []))
			else:
				listings[bi] = []


## What is listed in a building with several shops, ours among them: nobody else too close to it, and
## no more than InteriorBuilder has room for.
static func _row(b: Dictionary, others: Array) -> Array:
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return others
	var fr := InteriorBuilder.Frame.new(ring)
	var x := fr.to_f(b.mcf.at).x
	var out := others.filter(func(p): return absf(fr.to_f(p.u).x - x) >= NEXT_DOOR)
	out.sort_custom(func(p, o): return absf(fr.to_f(p.u).x - x) < absf(fr.to_f(o.u).x - x))
	out = out.slice(0, 9)
	out.append({"n": title(b.mcf), "k": LISTING, "u": b.mcf.at})
	return out


# ------------------------------------------------------------------ the inside

## Rooms of a shop `length` deep and `width` wide: [[role, p0, p1, q0, q1], ...], p meters from its front,
## q from one side. Later ones take their place from earlier ones.
static func plan_rooms(length: float, width: float, front: float, guns: bool) -> Array:
	var out := []
	# Customers have the front, in a big store piece by piece: nothing stands between those.
	var deep := maxi(1, roundi(front / TILE_OF_HALL))
	var wide := maxi(1, ceili(width / (TILE_OF_HALL + 3.0)))
	for r in deep:
		for c in wide:
			var counter := r == deep - 1 and c == wide / 2
			out.append(["gp_sales" if counter else "gp_hall", front * r / deep, front * (r + 1) / deep, width * c / wide, width * (c + 1) / wide])
	var rest := length - front
	if rest < 3.0:
		return out
	# Right behind the counter somebody repairs things.
	var shop := rest if rest < 5.4 else clampf(rest * 0.32, 2.8, 5.2)
	for c in wide:
		out.append([("gp_smith" if guns else "gp_bench") if c == wide / 2 else ("gp_ammo" if guns else "gp_odd"), front, front + shop, width * c / wide, width * (c + 1) / wide])
	for n in (2 if width >= 12.0 else (1 if width >= 6.4 else 0)):
		out.append(["gp_restroom", front, front + minf(shop, 3.2), width - 2.15 * (n + 1), width - 2.15 * n])
	rest -= shop
	if rest < 2.5:
		return out
	var p := front + shop
	var q := 0.0
	if guns and rest >= 9.0 and width >= 9.0:
		# A range all along one side, as long as people can see.
		q = clampf(width * 0.42, 4.4, 15.0)
		var long := rest if rest < 34.0 else 28.0
		out.append(["gp_range", p, p + long, 0.0, q])
		if rest > long:
			_stores(out, p + long, length, 0.0, q, guns)
	var left := width - q
	var rows := maxi(1, roundi(rest / 9.0))
	var each := rest / rows
	var list: Array = (["gp_armory", "gp_ammo", "gp_office", "gp_class", "gp_crew"] if guns else ["gp_pledges", "gp_odd", "gp_office", "gp_loans", "gp_crew"])
	list = list.slice(0, clampi(int(left / 3.1), 1, 5))
	# What is left of a wide one: more of what they have most of.
	while left / list.size() > 9.0:
		list.insert(1, "gp_ammo" if guns else ("gp_odd" if list.size() % 2 == 1 else "gp_pledges"))
	const SHARE := {"gp_office": 0.8, "gp_crew": 0.9, "gp_loans": 0.8, "gp_class": 1.3}
	var total := 0.0
	for role: String in list:
		total += float(SHARE.get(role, 1.15))
	for role: String in list:
		var w := left * float(SHARE.get(role, 1.15)) / total
		out.append([role, p, p + each, q, q + w])
		q += w
	if rows > 1:
		_stores(out, p + each, length, width - left, width, guns)
	return out


## Store rooms from p0 to p1 and from q0 to q1.
static func _stores(out: Array, p0: float, p1: float, q0: float, q1: float, guns: bool) -> void:
	var rows := maxi(1, roundi((p1 - p0) / 12.0))
	var cols := maxi(1, roundi((q1 - q0) / 12.0))
	for r in rows:
		for c in cols:
			var role := "gp_ammo" if guns else ("gp_odd" if (r + c) % 2 == 0 else "gp_pledges")
			out.append([role, lerpf(p0, p1, float(r) / rows), lerpf(p0, p1, float(r + 1) / rows), lerpf(q0, q1, float(c) / cols), lerpf(q0, q1, float(c + 1) / cols)])


## The rooms of plan_rooms() as FloorPlanner's cells. `part`: what the shop fills, in the building's
## frame; to: its front; side_: which side q counts from; front: depth of the customers' part (0:
## whatever suits); style: whose shop it is.
static func rooms(part: Rect2, to: Vector2, side_: Vector2, front: float, unit: int, style: int) -> Array:
	var a := 0 if absf(to.x) > 0.7 else 1
	var c := 1 - a
	var side := (1 if to.x > 0.0 else 3) if a == 0 else (2 if to.y > 0.0 else 0)
	var from_high := to[a] > 0.0
	var high := side_[c] > 0.0
	if front <= 0.0:
		front = front_depth(part.size[a], part.size[c])
	var out := []
	for e: Array in plan_rooms(part.size[a], part.size[c], front, sells_guns(style)):
		var r := Rect2()
		r.position[a] = part.end[a] - float(e[2]) if from_high else part.position[a] + float(e[1])
		r.size[a] = float(e[2]) - float(e[1])
		r.position[c] = part.end[c] - float(e[4]) if high else part.position[c] + float(e[3])
		r.size[c] = float(e[4]) - float(e[3])
		out.append(FloorPlanner.cell(r, e[0], side, {"unit": unit, "hub": e[0] in ["gp_sales", "gp_hall", "gp_smith", "gp_bench"]}))
	return out


## The delivery door at the back of the building: [wall, meters along it], or [].
static func back_door(b: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var mcf: Dictionary = b.mcf
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side := McFatface.right_of(to)
	var length: float = ext[0][1] - ext[0][0]
	var width: float = ext[1][1] - ext[1][0]
	# Not into the vault, and not in front of the targets.
	var best := []
	for e: Array in plan_rooms(length, width, mcf.dining, sells_guns(mcf.style)):
		if float(e[2]) > length - 0.1 and e[0] in ["gp_ammo", "gp_odd", "gp_smith", "gp_bench", "gp_class"] and (best.is_empty() or e[0] in ["gp_ammo", "gp_odd"] and not best[0] in ["gp_ammo", "gp_odd"]):
			best = e
	if best.is_empty():
		return []
	var at: float = ext[1][1] - (float(best[3]) + float(best[4])) * 0.5
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < 2.2:
			continue
		var e := (p1 - p0) / seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if out.dot(to) > -0.95 or p0.dot(to) > float(ext[0][0]) + 1.5:
			continue
		var s := (at - p0.dot(side)) * signf(e.dot(side)) - InteriorBuilder.DOOR_W * 0.5
		if s > 0.4 and s < seg - 0.4 - InteriorBuilder.DOOR_W:
			return [q, s]
	return []
