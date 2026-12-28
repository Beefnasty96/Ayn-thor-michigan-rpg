class_name WeedShop
extends RefCounted
## The weed shops: wherever Michigan has a cannabis dispensary stands a 420 Blaze It or a Pothead
## Express, half of them each (data/weed_shops.json, written by tools/weed_shops.py). prepare() turns the
## buildings there into shops before anything is built on the tile, much like McFatface, whose plan
## (b["mcf"]: which end is the front, where are doors, windows and the drive-through) they share, with
##   "kind"    "weed"
##   "brand"   BLAZE or EXPRESS
##   "style"   one of the looks below
## rooms() lays out the inside: the sales floor, a lounge in the larger ones, and behind it the
## packing room, the vault and the grow rooms. WeedExterior draws the outside, WeedFurnish arranges
## the furniture.
## Safe on worker threads.

enum { BLAZE, EXPRESS }
const NAMES := ["420 Blaze It", "Pothead Express"]
## Looks. They count on from McFatface's styles, so that whatever is themed can tell them apart.
enum { NIGHT = 10, SUNSET, DEPOT, RAILCAR }          ## 420 Blaze It: the first two
const KIND := "weed"
const LISTING := "weed_shop"                         ## the category of the shops in listings
const FRONT := ["wd_sales", "wd_lounge"]
## Rooms made by WeedFurnish.
const ROLES := ["wd_sales", "wd_lounge", "wd_back", "wd_vault", "wd_grow", "wd_dry", "wd_stock", "wd_crew", "wd_office", "wd_restroom"]
const NEXT_DOOR := 7.0       ## neighbours in a row of shops leave it this much room to each side

const WIDEST := 45.0         ## no shop in a row is wider than this
const LOWEST := 3.0          ## floor to eaves
const COURTYARD := 1500.0    ## a yard inside its building (m2) that gets a roof: nobody could go in otherwise

static var _shops := {}      ## tile -> [[x, y, share, sign, build, brand], ...]
static var _read := false
static var _lock := Mutex.new()


## Shops whose point is on a tile or just outside it (its building may be stored on this one).
static func shops_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/weed_shops.json"))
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


# ------------------------------------------------------------------ the buildings

## Turn the buildings of this tile's shops into theirs. Works on a decoded tile, once, after the
## other chains have taken their buildings.
static func prepare(t: Dictionary) -> void:
	if t.has("wsp") or t.get("open_water", false):
		return
	t["wsp"] = []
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
		if bi < 0 or buildings[bi].has("mcf") or buildings[bi].has("amt") or buildings[bi].has("mall") or buildings[bi].has("stadium"):
			continue
		var sign := {}
		if s[3] is Array:
			sign = {"at": McFatface._local(t, s[3][0], s[3][1]), "dir": Vector2.from_angle(-deg_to_rad(float(s[3][2]))), "tall": int(s[3][3]) == 1}
		make_shop(t, buildings, bi, p, int(s[2]) == 1, sign, int(s[5]))


static func make_shop(t: Dictionary, buildings: Array, bi: int, p: Vector2, share: bool, sign: Dictionary, brand: int) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return
	var seed_ := absi(hash([t.i, t.j, roundi(p.x), roundi(p.y), "weed"]))
	var mcf := {"kind": KIND, "brand": brand, "share": share, "to": Vector2.ZERO, "dining": 0.0, "glass": [], "doors": [], "lane": Vector2.ZERO,
		"style": NIGHT + brand * 2 + seed_ % 2, "seed": seed_, "at": p, "sign": sign, "bi": bi}
	b["mcf"] = mcf
	t.wsp.append(mcf)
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
	McFatface._flatten(b, ring, t)
	McFatface._orient(t, buildings, bi, ring, sign)
	# Every Express has its express window if there is room; at 420 Blaze It they mostly forgot.
	if brand == BLAZE and seed_ / 2 % 4 != 0:
		mcf.lane = Vector2.ZERO
	var ext := McFatface.extent(ring, mcf.to)
	mcf.dining = front_depth(float(ext[0][1]) - float(ext[0][0]))
	McFatface._split(b, ring)
	if mcf.lane != Vector2.ZERO:
		McFatface._plan_lane(t, buildings, bi)
	McFatface._clear_plants(t, b, sign)


## How much of a shop's length its front takes, with the customers.
static func front_depth(length: float) -> float:
	return clampf(length * 0.52, minf(length, 6.0), 14.0)


# ------------------------------------------------------------------ names

## Whoever is listed in these buildings: the two chains, and no other weed shop any more.
static func rename(buildings: Array, listings: Dictionary) -> void:
	var weed := RegEx.create_from_string("(?i)cannabis|dispensar|marijuana|marihuana|provisioning cent|\\bweed\\b|\\b420\\b|ganja")
	for bi: int in listings:
		listings[bi] = (listings[bi] as Array).filter(func(p):
			return not String(p.k).contains("cannabis") and (weed.search(String(p.n)) == null or not (bi < buildings.size() and is_shop(buildings[bi]))))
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
	out.append({"n": NAMES[b.mcf.brand], "k": LISTING, "u": b.mcf.at})
	return out


# ------------------------------------------------------------------ the inside

## Rooms of a shop `length` deep and `width` wide: [[role, p0, p1, q0, q1], ...], p meters from its front,
## q from the side of the express window. Later ones take their place from earlier ones.
static func plan_rooms(length: float, width: float, front: float) -> Array:
	var out := []
	# Customers have the front: one room, and a lounge beside it if there is that much space. Whatever
	# is left then grows plants, for all the street to see.
	var sales := width
	var q0 := 0.0
	if width > 17.0:
		sales = clampf(width * 0.62, 11.0, 20.0)
		if width > 34.0:
			q0 = (width - sales) * 0.5
	out.append(["wd_sales", 0.0, front, q0, q0 + sales])
	var q := q0 + sales
	if q < width - 0.1:
		var end := width if width - q < 17.0 else q + 11.0
		out.append(["wd_lounge", 0.0, front, q, end])
		_grow(out, 0.0, front, end, width)
	_grow(out, 0.0, front, 0.0, q0)
	var rest := length - front
	if rest < 3.0:
		return out
	var pack := rest if rest < 5.4 else clampf(rest * 0.32, 2.8, 4.8)
	out.append(["wd_back", front, front + pack, 0.0, width])
	for n in (2 if width >= 12.0 else (1 if width >= 6.4 else 0)):
		out.append(["wd_restroom", front, front + minf(pack, 3.2), width - 2.15 * (n + 1), width - 2.15 * n])
	rest -= pack
	if rest < 2.5:
		return out
	# Right behind it what a shop needs, further back only plants.
	var rows := maxi(1, roundi(rest / 9.0))
	var deep := rest / rows if rows > 1 else rest
	var p := front + pack
	var list: Array = [["wd_vault"], ["wd_vault", "wd_grow"], ["wd_vault", "wd_grow", "wd_office"], ["wd_vault", "wd_grow", "wd_crew", "wd_office"],
		["wd_vault", "wd_dry", "wd_stock", "wd_crew", "wd_office"]][clampi(int(width / 3.1), 1, 5) - 1]
	list = list.duplicate()
	if width > 18.0:
		for _n in clampi(roundi((width - 15.0) / 9.0), 1, 12):
			list.insert(1, "wd_grow")
	const SHARE := {"wd_vault": 1.0, "wd_office": 0.95, "wd_crew": 1.1, "wd_stock": 1.0, "wd_dry": 1.0, "wd_grow": 1.6}
	var total := 0.0
	for role: String in list:
		total += SHARE[role] if role != "wd_grow" or width <= 18.0 else 2.6
	q = 0.0
	for role: String in list:
		var w := width * (float(SHARE[role]) if role != "wd_grow" or width <= 18.0 else 2.6) / total
		out.append([role, p, p + deep, q, q + w])
		q += w
	for r in range(1, rows):
		_grow(out, p + deep * r, p + deep * (r + 1), 0.0, width)
	return out


## Grow rooms side by side from q0 to q1.
static func _grow(out: Array, p0: float, p1: float, q0: float, q1: float) -> void:
	if q1 - q0 < 2.4:
		return
	var n := maxi(1, roundi((q1 - q0) / 9.5))
	for k in n:
		out.append(["wd_grow", p0, p1, lerpf(q0, q1, float(k) / n), lerpf(q0, q1, float(k + 1) / n)])


## The rooms of plan_rooms() as FloorPlanner's cells. `part`: what the shop fills, in the building's
## frame; to: its front; lane: the side of the express window; front: depth of the customers' part
## (0: whatever suits).
static func rooms(part: Rect2, to: Vector2, lane: Vector2, front: float, unit := 0) -> Array:
	var a := 0 if absf(to.x) > 0.7 else 1
	var c := 1 - a
	var side := (1 if to.x > 0.0 else 3) if a == 0 else (2 if to.y > 0.0 else 0)
	var from_high := to[a] > 0.0
	var lane_high := lane[c] > 0.0
	if front <= 0.0:
		front = front_depth(part.size[a])
	var out := []
	for e: Array in plan_rooms(part.size[a], part.size[c], front):
		var r := Rect2()
		r.position[a] = part.end[a] - float(e[2]) if from_high else part.position[a] + float(e[1])
		r.size[a] = float(e[2]) - float(e[1])
		r.position[c] = part.end[c] - float(e[4]) if lane_high else part.position[c] + float(e[3])
		r.size[c] = float(e[4]) - float(e[3])
		out.append(FloorPlanner.cell(r, e[0], side, {"unit": unit, "hub": e[0] in ["wd_sales", "wd_lounge", "wd_back"]}))
	return out


## The delivery door at the back of the building: [wall, meters along it], or [].
static func back_door(b: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var mcf: Dictionary = b.mcf
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side := McFatface.right_of(to)
	var length: float = ext[0][1] - ext[0][0]
	var width: float = ext[1][1] - ext[1][0]
	# Not into the vault. The lane's side is on the right.
	var best := []
	for e: Array in plan_rooms(length, width, mcf.dining):
		if float(e[2]) > length - 0.1 and e[0] in ["wd_stock", "wd_grow", "wd_back", "wd_dry"] and (best.is_empty() or e[0] == "wd_stock"):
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
