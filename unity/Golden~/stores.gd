extends SceneTree
## What becomes of the buildings where a chain has a store: All-Mart, Weijer, Speedball, the restaurants, weed shops, gun stores and pawn shops,
## dealerships and mechanics. For StoreTests.cs. See golden.ps1. The stores are all over the state, so most of the ground, the streets and the
## buildings are made up here; the tiles that come with the game are as they are.
## For each tile: [i, j, n, m, real], heights, land cover, the letters of its map, then what came of it (see _result).

const N := 50
const M := 100
const LISTS := {"allmart": 12, "weijer": 12, "speedball": 18, "mcfatface": 16, "clownbitch": 14, "tacoshell": 14, "burgerqueen": 14, "weed_shops": 26, "gun_pawn": 26, "dealers": 40, "vulvalean": 40}
const SIZES := {"allmart": [92.0, 70.0], "weijer": [120.0, 86.0], "speedball": [19.0, 12.0], "mcfatface": [13.0, 28.0], "clownbitch": [12.0, 25.0], "tacoshell": [11.0, 22.0], "burgerqueen": [14.0, 26.0],
	"weed_shops": [16.0, 24.0], "gun_pawn": [22.0, 27.0], "dealers": [42.0, 36.0], "vulvalean": [21.0, 14.0]}

var tools: GDScript
var dice := RandomNumberGenerator.new()
var furnish: GDScript
var builder: GDScript
var rooms := PackedByteArray()          ## stores_inside.bytes
var fronts := PackedByteArray()         ## stores_outside.bytes
var built := {}
var shown := {}


func _num(s: String) -> float:
	return float(absi(hash(s)) % 1000003)


func _rings(c: Vector2, w: float, d: float, shape: int, turn: float) -> Array:
	var p: Array = [Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, d)]
	match shape % 7:
		1: p = [Vector2(0, 0), Vector2(w, 0), Vector2(w, d * 0.6), Vector2(w * 0.55, d * 0.6), Vector2(w * 0.55, d), Vector2(0, d)]
		2: p = [Vector2(0, 0), Vector2(w * 0.3, 0), Vector2(w * 0.3, -3), Vector2(w * 0.7, -3), Vector2(w * 0.7, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, d)]
		3: p = [Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(w * 0.7, d), Vector2(w * 0.7, d * 0.7), Vector2(w * 0.3, d * 0.7), Vector2(w * 0.3, d), Vector2(0, d)]
		4: p = [Vector2(0, 0), Vector2(w - 3, 0), Vector2(w, 3), Vector2(w, d), Vector2(0, d)]
	if shape % 2 == 1:
		p.reverse()
	var mid := Vector2(w, d) * 0.5
	return p.map(func(q): return (q - mid).rotated(turn) + c)


func _flat(ring: Array) -> Array:
	var o := []
	for p: Vector2 in ring:
		o.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
	return o


## A building around a place, the way a map has it.
func _building(t: Dictionary, c: Vector2, size: Array, n: int) -> Dictionary:
	var turn: float = [0.0, 0.3, -0.9, PI * 0.5, 2.2][n % 5]
	var w: float = size[0] * dice.randf_range(0.7, 1.3)
	var d: float = size[1] * dice.randf_range(0.7, 1.3)
	var ring := _rings(c, w, d, n, turn)
	var o := _flat(ring)
	var ground := MapTileBuilder.raw_height_at(t, c.x, c.y)
	var high: float = [5.5, 4.2, 6.5, 9.5, 14.5, 4.8][n % 6]
	var b := {"c": ["retail", "", "commercial", "roof", "house", "warehouse"][(n / 2) % 6], "o": o, "b": ground - 0.5, "t": ground + high, "i": [], "r": []}
	var pts := PackedVector2Array(ring)
	for q: int in Geometry2D.triangulate_polygon(pts):
		b.r.append_array([snappedf(pts[q].x, 0.01), snappedf(pts[q].y, 0.01)])
	if n % 7 in [0, 5] and n % 4 == 1:
		b["g"] = o.slice(0, 8)
		b["e"] = ground + high - 1.5
	if n % 11 == 3:
		b.i = [_flat(_rings(c, 4.0, 4.0, 0, turn))]
	return b


func _made_up(k: Vector2i, chosen: Dictionary) -> Dictionary:
	dice.seed = hash(k)
	var t := {"i": k.x, "j": k.y, "n": N, "s": 1000.0 / N, "m": M, "vec": {}}
	var h := PackedFloat32Array()
	for r in N + 1:
		for c in N + 1:
			h.append(240.0 + sin(r * 0.31 + k.x) * 1.5 + cos(c * 0.23 + k.y) * 1.5 + float((r * 7 + c * 3) % 5) * 0.04)
	t["h"] = h
	var lc := PackedByteArray()
	for r in M:
		for c in M:
			lc.append([GroundPaint.LAWN, GroundPaint.TREE, GroundPaint.PAVING, GroundPaint.MEADOW][(r / 9 + c / 13) % 4])
	t["lc"] = lc
	var vec := {"roads": [], "buildings": [], "places": []}
	for q in 9:
		for way in 2:
			var p := []
			for e in 11:
				var x := e * 100.0
				var y := q * 120.0 + 20.0
				p.append_array([x, y, 240.0] if way == 0 else [y, x, 240.0])
			vec.roads.append({"c": ["residential", "service", "footway", "secondary"][(q + way) % 4], "w": [7.0, 6.0, 1.8, 12.0][(q + way) % 4], "p": p, "n": "Road %d" % q})
	var n := 0
	for name: String in LISTS:
		for s: Array in chosen[name]:
			var at := McFatface._local(t, s[0], s[1])
			n += 1
			if not Rect2(-30, -30, 1060, 1060).has_point(at):
				continue
			var build: Variant = null
			if name == "speedball":
				build = s[4].get("build") if s.size() > 4 and s[4] is Dictionary else null
			elif name != "vulvalean" and name != "allmart" and name != "weijer":
				build = s[4]
			if (build is Array and dice.randf() < 0.8) or vec.buildings.any(func(b): return Geometry2D.is_point_in_polygon(at, PackedVector2Array(range(0, b.o.size(), 2).map(func(q): return Vector2(b.o[q], b.o[q + 1]))))):
				continue
			var i := dice.randi() % 1000
			var size: Array = SIZES[name].duplicate()
			var share: bool = name in ["mcfatface", "clownbitch", "tacoshell", "burgerqueen", "weed_shops", "gun_pawn"] and int(s[2]) == 1
			var row := share or name == "vulvalean" and i % 3 == 0
			if row:
				size = [46.0, 19.0]
			var b := _building(t, at, size, i)
			if row:
				b.t = b.b + 6.0
				b.i = []
				b.erase("g")
			vec.buildings.append(b)
			var out := Vector2(b.o[0], b.o[1]) - at
			if row:
				var along := Vector2(b.o[2] - b.o[0], b.o[3] - b.o[1])
				if along.length() < 20.0:
					along = Vector2(b.o[4] - b.o[2], b.o[5] - b.o[3])
				along = along.normalized()
				for e: Array in [[-15.0, "hair_salon", "Kim's Hair"], [-6.0, "pizza_restaurant", "Pizza Pit"], [8.0, "shoe_store", "Shoe Box"], [16.0, "cannabis_dispensary", "Green Cannabis"], [3.0, "restaurant", "McDonald's"]].slice(i % 2, 2 + i % 4):
					vec.places.append({"n": e[2], "k": e[1], "p": [snappedf(at.x + along.x * e[0], 0.01), snappedf(at.y + along.y * e[0], 0.01)]})
			elif i % 4 == 0:
				vec.places.append({"n": ["Walmart", "Meijer Pharmacy", "Speedway", "Valvoline Instant Oil Change", "Fred Meijer Trail", "Gun Barn"][i / 4 % 6], "k": ["supermarket", "pharmacy", "gas_station", "automotive_repair", "office", "firearms_store"][i / 4 % 6], "p": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]})
			if i % 5 == 0:
				# A neighbour close by, or a roof.
				var beside := _building(t, at + out * 1.9, [12.0, 10.0], i / 5)
				vec.buildings.append(beside)
			if i % 6 == 0:
				var roof := _building(t, at + out.rotated(1.2) * 1.5, [14.0, 9.0], 0)
				roof.c = "canopy"
				vec.buildings.append(roof)
	for q in 3:
		var at := Vector2(dice.randf_range(100, 900), dice.randf_range(100, 900))
		vec.places.append({"n": "Gas & Go", "k": "gas_station", "p": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]})
		if q > 0:
			var roof := _building(t, at + Vector2(14, 9), [18.0, 9.0], q * 5)
			roof.c = "roof"
			vec.buildings.append(roof)
	t["text"] = JSON.stringify(vec, "", false, true)
	return t


func _door(row: Array, d: Dictionary) -> void:
	row.append_array([d.q, d.s, InteriorBuilder.door_w(d), InteriorBuilder.door_h(d), d.c.x, d.c.y, d.ground, 1.0 if d.has("bay") else 0.0, 1.0 if d.has("back") else 0.0, 1.0 if d.get("up", false) else 0.0, _num(d.get("use", ""))])
	var look: Variant = d.get("look")
	row.append_array([look.r, look.g, look.b, look.a] if look != null else [-1, -1, -1, -1])


func _cells(row: Array, cells: Array) -> void:
	row.append(cells.size())
	for c: Dictionary in cells:
		var r: Rect2 = c.rect
		row.append_array([_num(c.role), r.position.x, r.position.y, r.size.x, r.size.y, 1.0 if c.get("hub", false) else 0.0, c.front])


func _way(v: Variant) -> Array:
	return [v.x, v.y] if v is Vector2 else [0.0, 0.0]


## For each building a list: what it is, its outline, doors, windows, finish and rooms.
func _result(out: PackedByteArray, t: Dictionary) -> void:
	AllMart.uncover(t)
	GasStations.clear(t)
	McFatface.prepare(t)
	AllMart.prepare(t)
	WeedShop.prepare(t)
	GunPawn.prepare(t)
	Dealer.prepare(t)
	var buildings: Array = t.vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(t.vec.roads)
	var listings := MapTileBuilder._listings_by_building(buildings, t.vec.places)
	McFatface.rename(buildings, listings)
	AllMart.rename(buildings, listings)
	WeedShop.rename(buildings, listings)
	GunPawn.rename(buildings, listings)
	Dealer.rename(buildings, listings)
	Vulvalean.open_shops(t, grid, listings)
	var occ := InteriorBuilder.building_grid(buildings)
	var named := []
	for bi in buildings.size():
		var sum := 0.0
		for p: Dictionary in listings.get(bi, []):
			sum += _num(p.n) + _num(p.k)
		named.append([listings.get(bi, []).size(), sum / 1000.0])
	var plans := []
	for bi in buildings.size():
		plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
	var looks := []
	for bi in buildings.size():
		looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
	var covered := 0
	for c: int in t.lc:
		covered += 1 if c & GroundPaint.NO_VEG else 0
	var gas := [buildings.size(), t.vec.roads.size(), covered, t.gas.size()]
	for s: Dictionary in t.gas:
		gas.append_array([s.near.x, s.near.y, s.seed % 65536, s.roofs.size()])
		for r: Dictionary in s.roofs:
			gas.append_array([r.at.x, r.at.y, r.along.x, r.along.y, r.long, r.wide])
	for r: Dictionary in t.vec.roads:
		if r.has("mcf"):
			gas.append(r.p.size())
			gas.append_array(r.p)
	tools.put(out, PackedFloat32Array(gas))
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var ring := InteriorBuilder._ring(b)
		var row := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var glass := []
		if b.has("mcf"):
			var s: Dictionary = b.mcf
			row = [1.0, s.brand, s.style, s.seed % 65536, 1.0 if s.share else 0.0, 1.0 if s.get("tall", false) else 0.0, s.get("dining", 0.0)] + _way(s.get("to")) + _way(s.get("lane")) + [1.0 if s.get("sealed", false) else 0.0, _num(s.get("kind", "mcfatface"))]
			glass = s.get("glass", [])
		if b.has("amt"):
			var s: Dictionary = b.amt
			row = [2.0, s.brand, s.style, s.seed % 65536, 1.0 if s.flip else 0.0, s.front, s.back, s.deep] + _way(s.to) + [s.wide, s.left, s.top]
			glass = s.glass
		if b.has("vv"):
			var s: Dictionary = b.vv
			row = [3.0, s.brand, s.type, s.seed % 65536, 1.0 if s.share else 0.0, 1.0 if s.get("tall", false) else 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			glass = s.get("glass", [])
		row.append_array(named[bi])
		row.append_array([b.b, b.t, 1.0 if b.has("g") else 0.0, b.get("r", []).size(), _num(b.c), ring.size()])
		for p in ring:
			row.append_array([p.x, p.y])
		row.append(glass.size())
		for g: Variant in glass:
			row.append((-1.0 if g else 0.0) if g is bool else float(g))
		var f: Dictionary = looks[bi]
		row.append(0.0 if f.is_empty() else 1.0)
		if not f.is_empty():
			row.append_array([f.floors, f.storey, f.floor, f.finish.wall.r, f.finish.wall.a, f.finish.roof.r, f.finish.base_h])
			for w: Dictionary in f.walls:
				row.append_array([w.n, w.bw, w.g, w.u, w.from])
		var p: Dictionary = plans[bi]
		row.append(0.0 if p.is_empty() else 1.0)
		if not p.is_empty():
			row.append_array([_num(p.kind), _num(p.name), 1.0 if p.has("cellar") else 0.0])
			var doors := InteriorBuilder.all_doors(p)
			row.append(doors.size())
			for d: Dictionary in doors:
				_door(row, d)
			row.append(p.units.size())
			for u: Dictionary in p.units:
				row.append_array([u.x0, u.x1, _num(u.kind), _num(u.name), u.door, 1.0 if u.has("within") else 0.0])
			var fr := InteriorBuilder.Frame.new(ring)
			var region := Rect2(fr.to_f(ring[0]), Vector2.ZERO)
			for q in ring:
				region = region.expand(fr.to_f(q))
			if b.has("amt"):
				_cells(row, AllMart.cells(b, fr, region))
			elif b.has("vv") and not b.vv.get("lay", {}).is_empty():
				_cells(row, Vulvalean.cells(b.vv.lay, fr, region))
			elif b.has("mcf") and not b.mcf.share:
				_cells(row, InteriorBuilder._shop_rooms(b.mcf, region, fr.dir_f(b.mcf.to), fr.dir_f(McFatface.right_of(b.mcf.to)), b.mcf.dining, 0))
		tools.put(out, PackedFloat32Array(row))
	_outside(t, plans, looks, occ)
	_inside(t, plans)


const PER := 32

## What was drawn: the corners 32 at a time (the middle of them, of their normals, colors and textures), the triangles, and what is solid.
func _drawn(what: Array, bufs: Array, solid: PackedVector3Array) -> void:
	var row := [what.size()] + what
	for b: Variant in bufs:
		row.append_array([b.v.size(), b.idx.size()])
	row.append(solid.size())
	tools.put(fronts, PackedFloat32Array(row))
	for b: Variant in bufs:
		var l := PackedFloat32Array()
		for from in range(0, b.v.size(), PER):
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			var c := Color(0, 0, 0, 0)
			var uv := Vector2.ZERO
			var to: int = mini(from + PER, b.v.size())
			for k in range(from, to):
				p += b.v[k]
				n += b.n[k]
				c += b.c[k]
				uv += b.uv[k]
			var s := 1.0 / (to - from)
			l.append_array([p.x * s, p.y * s, p.z * s, n.x * s, n.y * s, n.z * s, c.r * s, c.g * s, c.b * s, c.a * s, uv.x * s, uv.y * s])
		var order := 0.0
		for k in b.idx.size():
			order += float(b.idx[k]) * (k % 7 + 1) / 1000.0
		l.append(order)
		tools.put(fronts, l)
	var walls := PackedFloat32Array()
	for from in range(0, solid.size(), PER):
		var p := Vector3.ZERO
		var to := mini(from + PER, solid.size())
		for k in range(from, to):
			p += solid[k]
		walls.append_array([p.x / (to - from), p.y / (to - from), p.z / (to - from)])
	tools.put(fronts, walls)


func _seldom(what: String, most: int) -> bool:
	built[what] = built.get(what, 0) + 1
	return built[what] <= most


## The fronts, signs and lots of the stores of each kind, one store at a time. First: which tile, then [kind, building, ...] for each, [-1] at the end.
func _outside(t: Dictionary, plans: Array, looks: Array, occ: Dictionary) -> void:
	var no_layers := PackedByteArray()
	no_layers.resize(t.lc.size())
	t["layers"] = no_layers
	tools.put(fronts, PackedFloat32Array([t.i, t.j]))
	GasStations.settle(t, occ, plans)
	FrontSteps.plan(t, plans, looks, occ)
	var aprons := []
	for a: PackedVector2Array in t.aprons:
		for p in a:
			aprons.append_array([p.x, p.y])
	tools.put(fronts, PackedFloat32Array(aprons))
	var gas := GasStations.plan(t, occ)
	var pumps := []
	for p: Dictionary in gas.pumps:
		pumps.append_array([p.at.x, p.at.y, p.yaw, _num(p.station)])
	tools.put(fronts, PackedFloat32Array(pumps))
	var roofs := PackedFloat32Array()
	if gas.has("mesh"):
		var a: Array = (gas.mesh as ArrayMesh).surface_get_arrays(0)
		for k in range(0, a[Mesh.ARRAY_VERTEX].size(), 6):
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][k]
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][k]
			var c: Color = a[Mesh.ARRAY_COLOR][k]
			var o: Vector3 = a[Mesh.ARRAY_VERTEX][k + 2]
			roofs.append_array([v.x, v.y, v.z, n.x, n.y, n.z, c.r, c.g, c.b, o.x, o.y, o.z])
	tools.put(fronts, roofs)
	var kinds := [["mcf", QueenExterior], ["wsp", WeedExterior], ["gps", GunPawnExterior], ["dls", DealerExterior]]
	for e in kinds.size():
		for mcf: Dictionary in t.get(kinds[e][0], []):
			if not _seldom("%s %d %d %s %s" % [kinds[e][0], mcf.brand, mcf.style, mcf.share, mcf.get("tall", false)], 3):
				continue
			var near: Variant = kinds[e][1].new()
			var tall: Variant = kinds[e][1].new()
			McFatExterior._build_all(t, [mcf], plans, occ, near, tall)
			_drawn([e, mcf.bi, 1.0 if mcf.sign.is_empty() else 0.0], [near.main, near.fine, tall.main], near.solid)
	for amt: Dictionary in t.get("amt", []):
		if plans[amt.bi].is_empty() or not _seldom("amt %d %d" % [amt.brand, amt.style], 4 if amt.brand < 2 else 8):
			continue
		var near := SpeedballExterior.new()
		near._land = t
		near._occ = occ
		near.rng.seed = int(amt.seed)
		near.brand = amt.brand
		near._mart(t, amt, plans[amt.bi])
		_drawn([4, amt.bi, 0], [near.main, near.fine], near.solid)
	var lots := SpeedballExterior.new()
	lots._land = t
	lots._occ = occ
	lots._lots()
	if lots.main.v.size() > 0 and _seldom("lots", 14):
		_drawn([5, 0, 0], [lots.main, lots.fine], lots.solid)
	var n := 0
	for sign: Dictionary in AllMart.signs_on(Vector2i(t.i, t.j)):
		var tall := SpeedballExterior.new()
		tall.brand = sign.brand
		tall.rng.seed = int(sign.seed)
		tall._by_the_road(t, sign, occ)
		_drawn([6, n, sign.brand], [tall.main], tall.solid)
		n += 1
	n = 0
	for c: Dictionary in Speedball.canopies_on(Vector2i(t.i, t.j)):
		var tall := SpeedballExterior.new()
		tall.brand = Speedball.BRAND
		tall._land = t
		tall._occ = occ
		tall._fuel(c)
		_drawn([7, n, 0], [tall.main, tall.fine], tall.solid)
		n += 1
	for vv: Dictionary in t.get("vv", []):
		var plan: Dictionary = plans[vv.bi]
		if plan.is_empty() or not _seldom("vv %d %d %s" % [vv.brand, vv.type, vv.share], 4):
			continue
		for u: Dictionary in plan.get("units", []):
			if u.kind == "mechanic":
				vv.lay = u.lay
		if (vv.lay as Dictionary).is_empty():
			continue
		var near := VulvaleanExterior.new()
		var tall := VulvaleanExterior.new()
		for o: VulvaleanExterior in [near, tall]:
			o._land = t
			o._occ = occ
			o.rng.seed = int(vv.seed)
			o._begin(vv, plan)
		near._front(plan)
		tall._road_sign()
		near._yard(plan)
		near.solid.append_array(tall.solid)
		_drawn([8, vv.bi, 0], [near.main, near.fine, tall.main], near.solid)
	tools.put(fronts, PackedFloat32Array([-1]))


## Of some stores of every chain what is in them: rooms, finishes, pieces.
func _inside(t: Dictionary, plans: Array) -> void:
	var buildings: Array = t.vec.buildings
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var p: Dictionary = plans[bi]
		var what := ""
		for e: String in ["mcf", "amt", "vv"]:
			if b.has(e):
				what = "%s %d %s" % [e, b[e].brand, b[e].get("share", false)]
		if what == "" or p.is_empty():
			continue
		shown[what] = shown.get(what, 0) + 1
		if shown[what] > (4 if b.has("amt") and b.amt.brand < 2 else 9):
			continue
		p.erase("roof")
		if p.has("cellar"):
			p.cellar.erase("drain")
		furnish.Blocks.LOG = []
		builder.LOG = []
		var r: Dictionary = builder.build(b, t, p)
		var homes: Array = r.get("homes", [])
		tools.put(rooms, PackedFloat32Array([t.i, t.j, bi, builder.LOG.size(), homes.size(), 1.0 if r.has("over") else 0.0]))
		for e: Array in builder.LOG:
			var row := [e[0], e[1].rooms.size(), e[1].walls.size()]
			for m: Dictionary in e[1].rooms.values():
				var f: Dictionary = e[1].fins[m.id]
				row.append_array([_num(m.role), m.id, 1.0 if int(m.depth) < 0 else 0.0, m.box.position.x, m.box.position.y, m.box.size.x, m.box.size.y, f.wall.r, f.wall.a, f.floor.r, f.floor.a, f.ceiling.r, f.ceiling.a])
			for w: Dictionary in e[1].walls:
				row.append_array([w.ra, w.rb, w.at, w.t0, w.t1, w.gaps.size()])
				for gap: Dictionary in w.gaps:
					row.append_array([gap.t, gap.w])
			tools.put(rooms, PackedFloat32Array(row))
		for e: Dictionary in homes:
			if not e.has("pieces"):
				furnish._job(rooms, tools, e)
				continue
			var sum := Vector2.ZERO
			for q: Vector2 in e.floor:
				sum += q
			tools.put(rooms, PackedFloat32Array([-1.0, e.c.x, e.c.y, int(e.seed) % 65536, int(e.home) % 65536, e.floor.size(), sum.x, sum.y]))
			var l := PackedFloat32Array()
			for q: Dictionary in e.pieces:
				var at := HomeFurnish.place(e.room.frame, q, e.z)
				var goods := 0.0
				for n in q.l.get("goods", []).size():
					goods += (n + 1) * q.l.goods[n]
				l.append_array([furnish._name(q.d.id), q.s.x, q.s.y, q.s.z, q.at.position.x, q.at.position.y, q.side, int(q.seed) % 65536, goods, q.l.get("ends", 0), q.l.get("no", 0), q.l.get("doors", 0), 1.0 if q.l.get("open", false) else 0.0, furnish._name(q.place), at.origin.x, at.origin.y, at.origin.z])
			tools.put(rooms, l)
		if r.has("over"):
			var a: Array = (r.over as ArrayMesh).surface_get_arrays(0)
			var mid := Vector3.ZERO
			var tint := Color(0, 0, 0, 0)
			for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
				mid += v
			for c: Color in a[Mesh.ARRAY_COLOR]:
				tint += c
			var many := float(a[Mesh.ARRAY_VERTEX].size())
			tools.put(rooms, PackedFloat32Array([many, a[Mesh.ARRAY_INDEX].size(), mid.x / many, mid.y / many, mid.z / many, tint.r / many, tint.g / many, tint.b / many, tint.a / many]))


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	furnish = load(get_script().resource_path.get_base_dir().path_join("furnish.gd"))
	builder = furnish._builder([["\nstatic var BLOCKS\n", "\nstatic var BLOCKS\nstatic var LOG: Array\n"], ["\t\tsolved[\"surveys\"] = {}\n", "\t\tsolved[\"surveys\"] = {}\n\t\tLOG.append([k, solved])\n"],
		["\tvar plain: Dictionary = fins.values()[0]\n", "\tvar plain: Dictionary = fins.values()[0]\n\tsolved[\"fins\"] = fins\n"]])
	var all := {}
	var keys := {}
	var cat: MapCatalog = tools.catalog()
	for name: String in LISTS:
		var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name)).get("shops" if name == "vulvalean" else "stores")
		all[name] = list
		for q in LISTS[name]:
			var s: Array = list[q * list.size() / LISTS[name]]
			var k := Vector2i(floori(s[0] / 1000.0), floori(s[1] / 1000.0))
			if not cat._builtin.has(k):
				keys[k] = false
		for s: Array in list:
			var k := Vector2i(floori(s[0] / 1000.0), floori(s[1] / 1000.0))
			if cat._builtin.has(k):
				keys[k] = true
	var out := PackedByteArray()
	var counts := {}
	for k: Vector2i in keys:
		var t: Dictionary
		if keys[k]:
			t = MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, false)
			t["text"] = ""
		else:
			var near := {}
			for name: String in all:
				near[name] = all[name].filter(func(s): return absf(s[0] - k.x * 1000.0 - 500.0) < 800.0 and absf(s[1] - k.y * 1000.0 - 500.0) < 800.0)
			t = _made_up(k, near)
			t.vec = JSON.parse_string(t.text)
		tools.put(out, PackedFloat32Array([k.x, k.y, t.n, t.m, 1.0 if keys[k] else 0.0]))
		tools.put(out, t.h if not keys[k] else PackedFloat32Array())
		tools.put(out, PackedFloat32Array(Array(t.lc)) if not keys[k] else PackedFloat32Array())
		tools.put(out, PackedFloat32Array(Array((t.text as String).to_utf8_buffer())))
		_result(out, t)
		for b: Dictionary in t.vec.buildings:
			for e: Array in [["mcf", "brand"], ["amt", "brand"], ["vv", "brand"]]:
				if b.has(e[0]):
					var c := "%s%d" % [e[0], b[e[0]].brand]
					counts[c] = counts.get(c, 0) + 1
	tools.save(out, "stores.bytes")
	tools.save(rooms, "stores_inside.bytes")
	tools.save(fronts, "stores_outside.bytes")
	print("outside: %s" % built)
	print("inside: %s" % shown)
	print("GOLDEN stores ok: %d tiles, %s" % [keys.size(), counts])
	quit()
