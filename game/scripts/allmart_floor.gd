class_name AllMartFloor
extends RefCounted
## Fills the sales floor and the stock room of an All-Mart: checkouts between the entrances, then
## departments in a grid with wide lanes between them (groceries at one end, garden and hardware at the
## other), shelves along the walls, pallet racks at the back. Everything is a piece like HomeFurnish's,
## sorted into blocks of about 12 m, which FurnitureStreamer brings in one by one round the player.
## overhead() draws what hangs from the ceiling. Safe on worker threads.
##
## Places are written as p (meters from the front wall) and q (meters from the groceries' end wall), see
## AllMart.Map.

const K = preload("res://scripts/skins.gd")
const Cat = preload("res://scripts/furniture_catalog.gd")
const BLOCK := 12.0
const SECTION := 2.4              ## length of a piece of shelf
const AISLE := 2.15
const LANE := 3.3                 ## between departments
const WAY := 1.15                 ## at least this much is free in front of what stands along a wall
const HASH := 4.0
const STEP := 0.5                 ## grid of the check that you can get everywhere

## Departments: [sign, [textures of the goods], fixtures]. The fixtures are done by _department().
const DEPTS := {
	"cereal": ["GROCERY", [[K.G_CEREAL, K.G_COFFEE], [K.G_CEREAL, K.G_BREAD]], "aisles"],
	"cans": ["GROCERY", [[K.G_CANS, K.G_JARS], [K.G_CANS, K.G_PASTA], [K.G_JARS, K.G_COFFEE]], "aisles"],
	"pasta": ["GROCERY", [[K.G_PASTA, K.G_JARS], [K.G_CANS, K.G_PASTA]], "aisles"],
	"drinks": ["SNACKS", [[K.G_SODA], [K.G_WATER, K.G_SODA], [K.G_SODA, K.G_WATER]], "aisles"],
	"snacks": ["SNACKS", [[K.G_CHIPS], [K.G_CANDY, K.G_CHIPS], [K.G_CANDY]], "aisles"],
	"frozen": ["FROZEN", [[K.G_FROZEN]], "frozen"],
	"produce": ["PRODUCE", [[K.P_APPLES]], "produce"],
	"bakery": ["BAKERY", [[K.G_BREAD]], "bakery"],
	"health": ["PHARMACY", [[K.G_MEDS], [K.G_SHAMPOO, K.G_MEDS], [K.G_MEDS, K.G_BABY]], "aisles"],
	"pharmacy": ["PHARMACY", [[K.G_MEDS]], "pharmacy"],
	"beauty": ["BEAUTY", [[K.G_MAKEUP], [K.G_SHAMPOO], [K.G_SHAMPOO, K.G_MAKEUP]], "low"],
	"paper": ["CLEANING", [[K.G_PAPER], [K.G_CLEAN], [K.G_PAPER, K.G_CLEAN]], "aisles"],
	"pets": ["PETS", [[K.G_PETS], [K.G_PETS, K.G_CANS]], "aisles"],
	"baby": ["BABY", [[K.G_BABY], [K.G_BABY, K.G_TOYS]], "aisles"],
	"clothing": ["CLOTHING", [[K.AM_CLOTHES]], "clothing"],
	"shoes": ["SHOES", [[K.G_SHOES]], "shoes"],
	"kitchen": ["HOME", [[K.G_KITCHEN], [K.G_KITCHEN, K.G_JARS]], "aisles"],
	"bedding": ["HOME", [[K.G_BABY]], "bedding"],
	"home": ["HOME", [[K.G_KITCHEN]], "home"],
	"crafts": ["OFFICE & BOOKS", [[K.G_SCHOOL], [K.G_SCHOOL, K.G_GADGETS]], "low"],
	"electronics": ["ELECTRONICS", [[K.G_GAMES], [K.G_GADGETS], [K.G_GAMES, K.G_GADGETS]], "electronics"],
	"toys": ["TOYS", [[K.G_TOYS], [K.G_TOYS, K.G_GAMES]], "toys"],
	"sports": ["SPORTS", [[K.G_SPORTS], [K.G_SPORTS, K.G_SHOES]], "sports"],
	"hardware": ["HARDWARE", [[K.G_TOOLS], [K.G_TOOLS, K.G_GADGETS]], "tall"],
	"paint": ["HARDWARE", [[K.G_PAINT], [K.G_TOOLS, K.G_PAINT]], "paint"],
	"auto": ["AUTO", [[K.G_OIL], [K.G_OIL, K.G_TOOLS]], "auto"],
	"garden": ["GARDEN", [[K.G_GARDEN]], "garden"],
}
## What the menu says about where you are.
const PLACES := {"cereal": "Breakfast aisle", "cans": "Canned food aisle", "pasta": "Pasta aisle", "drinks": "Drinks aisle", "snacks": "Snack aisle",
	"frozen": "Frozen food", "health": "Health", "paper": "Cleaning and paper", "pets": "Pet supplies", "crafts": "Office and books", "kitchen": "Kitchenware",
	"front": "Checkout", "stock": "Stock room", "dairy": "Dairy", "meat": "Meat", "deli": "Deli",
	"cheese": "Cheese and salads", "bulk": "Bulk candy", "wine": "Wine and beer", "coffee": "Coffee aisle", "party": "Party, cards and books",
	"counter": "Counter", "coolers": "Cold drinks", "hot": "Hot-ish food"}
## Rows of the sign textures: [first texture, row].
const SIGNS := ["GROCERY", "PRODUCE", "BAKERY", "DELI", "DAIRY", "MEAT", "FROZEN", "SNACKS", "PHARMACY", "BEAUTY", "CLOTHING", "SHOES", "ELECTRONICS", "TOYS", "SPORTS", "HARDWARE",
	"AUTO", "HOME", "GARDEN", "PETS", "BABY", "CLEANING", "CHECKOUT", "CUSTOMER SERVICE", "RESTROOMS", "EMPLOYEES ONLY", "SELF CHECKOUT", "OFFICE & BOOKS"]

var m: AllMart.Map
var fr: InteriorBuilder.Frame
var rng := RandomNumberGenerator.new()
var pieces: Array = []
var signs: Array = []             ## [name, p, q, faces along p?, width]
var lamps: Array = []             ## [[p0, p1, q], ...]
var _planner: FloorPlanner
var _room := -1                   ## number of the room being filled
var _box: Rect2
var _hash := {}                   ## HASH m cells -> [rects]
var _place := ""
var _theme := 0
var _brand := 0
var _glass: Array = []            ## which walls are of glass
var _ring := PackedVector2Array() ## the building in the frame
static var _designs := {}


## Entries for InteriorBuilder's homes: {"room", "k", "z", "c", "rect", "of", "use", "home", "seed", "pieces"}.
## out: gets "over", the mesh of overhead().
static func fill(b: Dictionary, planner: FloorPlanner, solved: Dictionary, frame: InteriorBuilder.Frame, region: Rect2, z: float, height: float, out: Dictionary) -> Array:
	var f: AllMartFloor = [AllMartFloor, WeijerFloor, SpeedballFloor][b.amt.brand].new()
	f._brand = b.amt.brand
	f.fr = frame
	f._planner = planner
	f.m = AllMart.Map.new(b, frame, region)
	f._theme = b.amt.style
	f._glass = b.amt.glass
	for p in InteriorBuilder._ring(b):
		f._ring.append(frame.to_f(p))
	f.rng.seed = b.amt.seed
	var starts := []
	for d: Dictionary in planner.doors:
		starts.append(f.m.pq(d.c))
		f._zone(f._round(f.m.pq(d.c), f._door_room(d.back)))
	for w: Dictionary in solved.walls:
		for gap: Dictionary in w.gaps:
			f._zone(f._round(f.m.pq(FloorPlanner.wall_point(w, gap.t, 0.0)), f._gap_room()))
	for r: int in solved.rooms:
		var room: Dictionary = solved.rooms[r]
		if int(room.depth) < 0 or not room.role in AllMart.FLOORS:
			continue
		f._room = r
		f._box = room.box
		var from := f.pieces.size()
		if room.role == "am_sales":
			f._sales()
		else:
			f._stock()
		f._reachable(from, solved, r)
	out["over"] = f._overhead(z, height)
	return f._blocks(b, z)


## The room at a point. On a line between two of the planner's cells there is none: then look right beside it.
func _room_at(p: Vector2) -> int:
	var r := _planner.room_at(p)
	return r if r >= 0 else _planner.room_at(p + Vector2(0.011, 0.013))


## How far things stay away from the doors to the outside, and from the doors between the rooms.
func _door_room(back: bool) -> float:
	return 1.3 if back else 2.6


func _gap_room() -> float:
	return 1.25


func _round(at: Vector2, r: float) -> Rect2:
	return m.rect(at.x - r, at.x + r, at.y - r, at.y + r)


# ------------------------------------------------------------------ putting things down

func _cells_of(r: Rect2) -> Array:
	var out := []
	for y in range(floori(r.position.y / HASH), floori(r.end.y / HASH) + 1):
		for x in range(floori(r.position.x / HASH), floori(r.end.x / HASH) + 1):
			out.append(Vector2i(x, y))
	return out


func _zone(r: Rect2) -> void:
	for c: Vector2i in _cells_of(r):
		if not _hash.has(c):
			_hash[c] = []
		_hash[c].append(r)


func _free(r: Rect2) -> bool:
	for c: Vector2i in _cells_of(r):
		for o: Rect2 in _hash.get(c, []):
			if o.intersects(r):
				return false
	return true


## Is a rect in the room being filled, a hand's width from its walls?
func _inside(r: Rect2, pad := 0.10) -> bool:
	if not _box.encloses(r):
		return false
	r = r.grow(pad)
	for at: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
		if _room_at(at) != _room:
			return false
	return true


static func design(id: String) -> Dictionary:
	if _designs.is_empty():
		var all := {}
		for d: Dictionary in Cat.all():
			all[d.id] = d
		_designs = all
	return _designs[id]


## Stand a design with its middle at p, q, facing `way` (x along p, y along q). size: x along its front.
## Returns whether there was room. front: keep this much clear before it.
func put(id: String, p: float, q: float, way: Vector2, size := Vector3.ZERO, look := {}, front := 0.0, free := true) -> bool:
	var d := design(id)
	if size == Vector3.ZERO:
		size = Cat.size(rng, d)
	var half := Vector2(size.z, size.x) * 0.5 if way.x != 0.0 else Vector2(size.x, size.z) * 0.5
	var r := m.rect(p - half.x, p + half.x, q - half.y, q + half.y)
	if not _inside(r) or (free and not _free(r.grow(-0.01))):
		return false
	var l := look.duplicate()
	l["theme"] = _theme % 3
	l["brand"] = _brand
	pieces.append({"d": d, "s": size, "l": l, "at": r, "side": m.facing(way), "y": 0.0, "seed": rng.randi(), "turn": 0.0, "on": -1, "solid": true, "place": _place})
	_zone(r.grow(-0.02))
	if front > 0.0:
		var c := Vector2(p, q) + way * ((half.x if way.x != 0.0 else half.y) + front * 0.5)
		var h := Vector2(front * 0.5, half.y) if way.x != 0.0 else Vector2(half.x, front * 0.5)
		_zone(m.rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y))
	return true


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


# ------------------------------------------------------------------ the sales floor

func _sales() -> void:
	var line := 0.0           # where the back rooms begin
	for at: Vector2 in [_box.position, _box.end]:
		line = maxf(line, m.pq(at).x)
	line = minf(line, m.back)
	var f := m.front
	_place = "front"
	_front(f)
	var top := f + 15.0       # the first row of departments
	_along_walls(top - 2.0, line)
	var q0 := 3.4
	var q1 := m.wide - 3.4
	var grid := _grid_size()
	var lane: float = grid.lane
	var cols := maxi(3, roundi((q1 - q0 + lane) / float(grid.col)))
	var rows := maxi(1, roundi((line - 3.4 - top + lane) / float(grid.row)))
	var cw := (q1 - q0 + lane) / cols - lane
	var rl := (line - 3.4 - top + lane) / rows - lane
	var food := maxi(1, roundi(cols * float(grid.food)))
	var goods := cols - food
	for r in rows:
		# The building may be narrower here: share the departments out among the columns there are.
		var p := top + r * (rl + lane)
		var there := [[], []]
		for c in cols:
			if _share(p, p + rl, q0 + c * (cw + lane), q0 + c * (cw + lane) + cw) > 0.6:
				there[0 if c < food else 1].append(c)
		for c in cols:
			var q := q0 + c * (cw + lane)
			var known: int = there[0 if c < food else 1].find(c)
			var names := _names(c, r, rows, food, goods)
			if known >= 0:
				var foods: int = there[0].size()
				names = _names(known if c < food else foods + known, r, rows, foods, there[1].size())
			var width := cw / names.size()
			for n in names.size():
				_department(names[n], p, p + rl, q + n * width + (0.0 if n == 0 else AISLE * 0.5), q + (n + 1) * width - (0.0 if n == names.size() - 1 else AISLE * 0.5), r)
			# Bargains in the lane.
			_place = "front"
			if c > 0:
				var at := p + rng.randf_range(1.5, 4.0)
				while at < p + rl - 1.5:
					_bargain(at, q - lane * 0.5)
					at += rng.randf_range(4.0, 9.0)
	for c in cols:
		var at := q0 + c * (cw + lane) + rng.randf_range(1.0, 3.0)
		while at < q0 + c * (cw + lane) + cw - 1.0:
			_bargain(top - 1.9, at)
			at += rng.randf_range(3.0, 7.0)


## About how big departments are, how wide the lanes between them, and how many of them hold food.
func _grid_size() -> Dictionary:
	return {"col": 17.5, "row": 17.0, "lane": LANE, "food": 0.42}


func _dept(name: String) -> Array:
	return DEPTS[name]


## [texture, row] of a sign.
func _sign_at(name: String) -> Array:
	var n := SIGNS.find(name)
	return [K.AM_DEPT_A + n / 4, n % 4]


## How much of an area is in this room, 0 to 1.
func _share(p0: float, p1: float, q0: float, q1: float) -> float:
	var n := 0
	for i in 5:
		for j in 5:
			n += int(_room_at(m.point(lerpf(p0, p1, (i + 0.5) / 5.0), lerpf(q0, q1, (j + 0.5) / 5.0))) == _room)
	return n / 25.0


## Departments in column c (from the groceries' end) and row r (from the front).
func _names(c: int, r: int, rows: int, food: int, goods: int) -> Array:
	if c < food:
		if c == 0:
			return [["produce"], ["bakery", "cereal"], ["pasta"], ["cans"]][mini(r, 3)] if rows > 1 else ["produce", "bakery"]
		if c == food - 1 and r == rows - 1:
			return ["frozen"]
		return [["snacks"], ["drinks", "cans"], ["cereal", "frozen"], ["pasta"]][mini(r, 3)] if (c + r) % 2 == 1 else [["cereal", "drinks"], ["cans", "pasta"], ["snacks"], ["frozen"]][mini(r, 3)]
	var i := c - food
	var list := []
	if r == 0:
		list = ["pharmacy", "health", "beauty", "paper", "pets", "garden"]
	elif r == rows - 1:
		list = ["electronics", "toys", "sports", "crafts", "auto"]
	elif r == 1:
		list = ["clothing", "shoes", "kitchen", "hardware"]
	else:
		list = ["clothing", "baby", "bedding", "home", "paint"]
	var from := i * list.size() / goods
	var to := maxi(from + 1, (i + 1) * list.size() / goods)
	return list.slice(from, mini(to, from + 2))


func _bargains() -> Array:
	return ["a_dumpbin", "a_stack", "a_stack", "a_moviebin", "a_dumpbin", "a_promo"]


func _bargain(p: float, q: float) -> void:
	var way := Vector2(0, 1) if rng.randf() < 0.5 else Vector2(1, 0)
	put(_pick(_bargains()), p, q, way, Vector3.ZERO, {"goods": [_pick([K.G_SODA, K.G_CHIPS, K.G_PAPER, K.G_KITCHEN, K.G_CANDY, K.G_TOYS, K.G_WATER])]})


func _department(name: String, p0: float, p1: float, q0: float, q1: float, row: int) -> void:
	_place = name
	var dept := _dept(name)
	var goods: Array = dept[1]
	var qm := (q0 + q1) * 0.5
	signs.append([dept[0], p0 + 0.3, qm, true, minf(4.4, (q1 - q0) * 0.8)])
	if row > 0:
		signs.append([dept[0], p1 - 0.3, qm, true, minf(4.4, (q1 - q0) * 0.8)])
	_fixtures(dept[2], p0, p1, q0, q1, goods)


func _fixtures(kind: String, p0: float, p1: float, q0: float, q1: float, goods: Array) -> void:
	var qm := (q0 + q1) * 0.5
	match kind:
		"aisles": _runs(p0, p1, q0, q1, true, ["a_shelf"], goods)
		"low": _runs(p0, p1, q0, q1, rng.randf() < 0.5, ["a_shelf_low", "a_shelf_peg"], goods)
		"tall": _runs(p0, p1, q0, q1, true, ["a_shelf_tall", "a_shelf_peg"], goods)
		"frozen": _runs(p0, p1, q0, q1, true, ["a_freezer"], goods, "a_coffin")
		"produce":
			_grid(p0, p1, q0, q1, 3.2, 3.6, func(p, q):
				put(_pick(["a_produce", "a_produce", "a_produce_round", "a_produce_tier"]), p, q, Vector2(0, 1), Vector3.ZERO, {}))
		"bakery":
			_grid(p0 + 2.6, p1, q0, q1, 3.0, 3.3, func(p, q):
				put(_pick(["a_breadrack", "a_caketable", "a_caketable"]), p, q, Vector2(0, _pick([-1, 1])), Vector3.ZERO, {"goods": [K.G_BREAD]}))
			for q: float in [qm - 2.4, qm, qm + 2.4]:
				put("a_bakerycase", p0 + 0.6, q, Vector2(-1, 0), Vector3(2.35, 1.35, 0.9))
		"pharmacy": _pharmacy(p0, p1, q0, q1)
		"clothing":
			_grid(p0, p1, q0, q1, 2.75, 2.75, func(p, q):
				if absf(q - qm) > 0.9 or q1 - q0 < 7.0:
					put(_pick(["a_roundrack", "a_roundrack", "a_fourway", "a_rail", "a_foldtable", "a_mannequin", "a_rail"]), p, q, _pick([Vector2(0, 1), Vector2(1, 0)])))
			for n in 4:
				put("a_fitting", p1 - 0.8, qm - 1.8 + n * 1.2, Vector2(-1, 0), Vector3(1.18, 2.3, 1.2))
		"shoes": _runs(p0, p1, q0, q1, true, ["a_shelf_shoes"], goods, "", 2.5, "a_shoebench")
		"bedding": _runs(p0, p1, q0, q1, false, ["a_bedding"], goods)
		"home":
			_grid(p0, p1, q0, q1, 3.1, 3.3, func(p, q):
				put(_pick(["a_furnbox", "a_furnbox", "a_rugs", "a_stack", "a_lampshelf"]), p, q, Vector2(0, _pick([-1, 1])), Vector3.ZERO, {"goods": [K.G_KITCHEN]}))
		"electronics":
			for q in [qm - 3.0, qm - 0.6, qm + 1.8]:
				put("a_glasscounter", p0 + 1.0, q, Vector2(-1, 0), Vector3(2.35, 1.0, 0.6), {}, 0.9)
			_runs(p0 + 3.6, p1, q0, q1, true, ["a_shelf_low"], goods, "a_moviebin")
		"toys":
			_runs(p0, p1 - 3.0, q0, q1, true, ["a_shelf", "a_shelf_peg"], goods)
			_grid(p1 - 2.0, p1, q0, q1, 2.0, 2.8, func(p, q): put(_pick(["a_bikes", "a_ballcage", "a_bikes"]), p, q, Vector2(-1, 0)))
		"sports":
			_runs(p0, p1 - 3.0, q0, q1, true, ["a_shelf", "a_shelf_peg"], goods)
			_grid(p1 - 2.0, p1, q0, q1, 2.0, 2.8, func(p, q): put(_pick(["a_ballcage", "a_kayaks", "a_weights"]), p, q, Vector2(-1, 0)))
		"paint":
			put("a_paintdesk", p0 + 0.9, qm, Vector2(-1, 0), Vector3.ZERO, {}, 1.0)
			_runs(p0 + 3.6, p1, q0, q1, true, ["a_shelf_tall"], goods)
		"auto":
			_runs(p0, p1 - 3.0, q0, q1, true, ["a_shelf_tall"], goods)
			_grid(p1 - 2.0, p1, q0, q1, 2.0, 2.9, func(p, q): _or_generators(_pick(["a_tires", "a_tires", "a_batteries"]), p, q, Vector2(-1, 0), 0.4))
		"garden":
			_grid(p0, p0 + (p1 - p0) * 0.55, q0, q1, 2.9, 3.0, func(p, q):
				_or_generators(_pick(["a_soil", "a_plants", "a_plants", "a_grill", "a_patio", "a_mower"]), p, q, Vector2(0, _pick([-1, 1])), 0.25))
			_runs(p0 + (p1 - p0) * 0.55 + 1.4, p1, q0, q1, true, ["a_shelf"], goods)


## Something big of a department, or in its place two generators for sale. (With dice of its own: all else stays where it was.)
func _or_generators(id: String, p: float, q: float, way: Vector2, chance: float) -> void:
	if not put(id, p, q, way):
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([rng.state, "generators"])
	if dice.randf() > chance:
		return
	pieces.pop_back()
	var keep := rng
	rng = dice
	var side := Vector2(0.0, 0.55) if way.x != 0.0 else Vector2(0.55, 0.0)
	for k: float in [-1.0, 1.0]:
		put(_pick(["gen_small", "gen_mid", "gen_mid", "gen_big"]), p + side.x * k, q + side.y * k, way, Vector3.ZERO, Cat.look(rng, design("gen_mid"), "farmhouse"), 0.0, false)
	rng = keep


## Call `what` in the middle of the cells of a grid.
func _grid(p0: float, p1: float, q0: float, q1: float, dp: float, dq: float, what: Callable) -> void:
	var np := maxi(1, int((p1 - p0 + 1.2) / dp))
	var nq := maxi(1, int((q1 - q0 + 1.2) / dq))
	for i in np:
		for j in nq:
			what.call(p0 + (p1 - p0) * (i + 0.5) / np, q0 + (q1 - q0) * (j + 0.5) / nq)


## Double rows of shelves with aisles between them. deep: the rows run away from the front.
func _runs(p0: float, p1: float, q0: float, q1: float, deep: bool, kinds: Array, goods: Array, ends := "a_endcap", aisle := AISLE, middle := "") -> void:
	var along := p1 - p0 if deep else q1 - q0
	var across := q1 - q0 if deep else p1 - p0
	var depth: float = design(kinds[0]).d[1]
	var pitch := depth * 2.0 + aisle
	var n := int((across + aisle) / pitch)
	if n < 1 or along < 2.0:
		return
	var start := (across - (n * pitch - aisle)) * 0.5
	var cap := 0.6 if ends != "" else 0.0
	var many := int((along - cap * 2.0) / SECTION)
	if many < 1:
		return
	var length := minf((along - cap * 2.0) / many, 3.0)
	var from := (along - many * length) * 0.5
	var u := Vector2(1, 0) if deep else Vector2(0, 1)          # along the rows
	var v := Vector2(0, 1) if deep else Vector2(1, 0)
	var origin := Vector2(p0, q0)
	for r in n:
		var c := start + r * pitch + depth              # the middle of the row
		var kind: String = kinds[r % kinds.size()]
		var h: float = rng.randf_range(design(kind).h[0], design(kind).h[1])
		for side: int in [-1, 1]:
			var aisle_no := r + (1 if side > 0 else 0)          # both sides of an aisle hold the same kind of thing
			var stuff: Array = goods[aisle_no % goods.size()]
			for k in many:
				var at := origin + u * (from + (k + 0.5) * length) + v * (c + side * depth * 0.5)
				put(kind, at.x, at.y, v * side, Vector3(length, h, depth), {"goods": [stuff[k * stuff.size() / many], stuff[(k * stuff.size() + 1) / many % stuff.size()]],
					"ends": (1 if k == 0 else 0) | (2 if k == many - 1 else 0)})
		if ends != "":
			for side: int in [-1, 1]:
				var at := origin + u * (from + (many * length if side > 0 else 0.0) + side * 0.27) + v * c
				var size := Vector3(minf(depth * 2.0, 1.15), minf(h, 1.75), 0.5) if ends == "a_endcap" else Vector3(minf(depth * 2.0, 1.6), 0.92, 0.55)
				put(ends, at.x, at.y, u * side, size, {"goods": _pick(goods)})
		if middle != "" and r < n - 1:
			for k in range(1, many, 2):
				var at := origin + u * (from + (k + 0.5) * length) + v * (c + depth + aisle * 0.5)
				put(middle, at.x, at.y, v)
	if deep and aisle == AISLE:
		for r in n - 1:
			signs.append(["#%d" % (r + 1), p0 + 0.2, q0 + start + r * pitch + depth * 2.0 + aisle * 0.5, true, 0.7])


func _pharmacy(p0: float, p1: float, q0: float, q1: float) -> void:
	var qm := (q0 + q1) * 0.5
	var deep := minf(p1 - p0, 9.0)
	# A counter towards the front and shelves behind it, open at one side for the pharmacist.
	var n := maxi(1, int((q1 - q0 - 1.2) / 2.0))
	for k in n:
		put("a_rxcounter", p0 + 0.5, q0 + 1.0 + k * 2.0, Vector2(-1, 0), Vector3(1.98, 1.1, 0.75), {}, 1.0)
	for r in int((deep - 2.6) / 1.9):
		for k in int((q1 - q0 - 2.0) / SECTION):
			put("a_rxshelf", p0 + 2.6 + r * 1.9, q0 + 1.25 + k * SECTION, Vector2(-1, 0), Vector3(SECTION, 2.1, 0.45), {"goods": [K.G_MEDS]}, 1.0)
	if p1 - p0 > deep + 4.0:
		_runs(p0 + deep + 1.6, p1, q0, q1, true, ["a_shelf_low"], [[K.G_MEDS], [K.G_SHAMPOO, K.G_MEDS]])
	signs.append(["PHARMACY", p0 + deep * 0.5, qm, true, 4.4])


## Shelves and coolers along the walls of the sales floor.
func _along_walls(from: float, line: float) -> void:
	# The two ends: produce coolers and meat, garden and hardware.
	for far: bool in [false, true]:
		var p := from
		while p + SECTION < line - 1.0:
			var f := (p - from) / (line - from)
			var what := _end_wall(f, far)
			_place = what[2]
			_against(what, p + SECTION * 0.5, m.wide if far else 0.0, Vector2(0, -1 if far else 1))
			p += SECTION
	_wall_names(from, line)
	var meat := pieces.filter(func(p): return p.place == "meat").size()
	# The back.
	var q := 3.4
	while q + SECTION < m.wide - 3.4:
		var f := q / m.wide
		var what := []
		if meat < 4 and f < 0.42:                # no room for it at the end wall
			what = ["a_meatcase", [K.G_MEAT]]
			_place = "meat"
			meat += int(_against(what, line, q + SECTION * 0.5, Vector2(-1, 0), 3.0))
			q += SECTION
			continue
		what = _back_wall(f)
		_place = what[2]
		_against(what, line, q + SECTION * 0.5, Vector2(-1, 0), 3.0)
		q += SECTION


## What stands along the walls at the two ends: [design, goods, place]. f: 0 at the front, 1 at the back.
func _end_wall(f: float, far: bool) -> Array:
	var skin: int = _pick([K.G_GARDEN, K.G_OIL, K.G_TOOLS]) if f < 0.7 else K.G_OIL
	if far:
		return ["a_shelf", [skin], "garden" if f < 0.5 else "hardware"]
	if f < 0.4:
		return ["a_opencooler", [K.G_DAIRY if f > 0.15 else K.P_GREENS], "produce"]
	return ["a_meatcase", [K.G_MEAT if f < 0.8 else K.G_DELI], "meat" if f < 0.8 else "deli"]


## And along the back. f: 0 at the groceries' end.
func _back_wall(f: float) -> Array:
	if f > 0.72:
		return ["a_shelf", [_pick([K.G_TOYS, K.G_SPORTS])], "sports"]
	return ["a_tvwall", [], "electronics"] if f > 0.44 else ["a_milkcase", [K.G_MILK, K.G_DAIRY], "dairy"]


func _wall_names(from: float, line: float) -> void:
	signs.append(["MEAT", lerpf(from, line, 0.62), 2.2, false, 3.6])
	signs.append(["DELI", lerpf(from, line, 0.9), 2.2, false, 3.0])
	signs.append(["DAIRY", line - 2.4, m.wide * 0.22, true, 3.6])
	signs.append(["ELECTRONICS", line - 2.4, m.wide * 0.58, true, 4.4])


## A piece against a wall, wherever the wall is there: p, q is a point on the edge of the room's box, way
## is where the piece faces.
func _against(what: Array, p: float, q: float, way: Vector2, reach := 14.0) -> bool:
	var size := Vector3(SECTION, design(what[0]).h[1], design(what[0]).d[1])
	var h := Vector2(size.z, size.x) * 0.5 if way.x != 0.0 else Vector2(size.x, size.z) * 0.5
	var off := size.z * 0.5 + 0.05
	while off < reach:
		var c := Vector2(p, q) + way * off
		if _inside(m.rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y)):
			return put(what[0], c.x, c.y, way, size, {"goods": what[1]}, WAY)
		off += 0.1
	return false


## Everything up to the checkouts. f: where the front wall is.
func _front(f: float) -> void:
	var ins := []
	for d: Dictionary in _planner.doors:
		if not d.back:
			ins.append(m.pq(d.c).y)
	ins.sort()
	var lo: float = ins[0] if not ins.is_empty() else m.wide * 0.3
	var hi: float = ins[-1] if not ins.is_empty() else m.wide * 0.7
	for q: float in ins:
		_zone(m.rect(0.0, f + 5.2, q - 1.1, q + 1.1))
	# Checkouts between the entrances.
	var from := lo + 5.0
	var to := hi - 5.0
	if to - from < 12.0:
		from = m.wide * 0.22
		to = m.wide * 0.78
	var pitch := 2.75
	var n := clampi(int((to - from) / pitch), 1, 18)
	var start := (from + to) * 0.5 - n * pitch * 0.5
	for k in n:
		var q := start + (k + 0.5) * pitch
		put("a_checkout", f + 8.4, q, Vector2(0, 1), Vector3(3.9, 1.0, 1.05), {"no": k + 1, "open": rng.randf() < 0.4})
		put("a_candyrack", f + 11.0, q, Vector2(1, 0), Vector3(0.95, 1.45, 0.42), {"goods": [K.G_CANDY, K.G_SCHOOL, K.G_CANDY]})
	signs.append(["CHECKOUT", f + 6.0, (from + to) * 0.5, true, 5.0])
	# Machines to pay at yourself, outside the lanes.
	for e: Array in [[start - 1.4, -1.0], [start + n * pitch + 1.4, 1.0]]:
		for i in 2:
			for j in 4:
				put("a_selfcheckout", f + 7.0 + j * 1.35, float(e[0]) + float(e[1]) * (0.6 + i * 3.0), Vector2(0, e[1] if i == 0 else -float(e[1])))
		signs.append(["SELF CHECKOUT", f + 6.0, float(e[0]) + float(e[1]) * 2.1, true, 3.6])
	# Along the front wall: carts by the doors, then machines and benches, customer service at the end.
	for q: float in ins:
		for side: float in [-1.0, 1.0]:
			for row in 3:
				put("a_cartrow", f + 0.62 + row * 0.72, q + side * 5.6, Vector2(1, 0), Vector3(4.6, 1.02, 0.62))
			put("a_baskets", f + 3.6, q + side * 1.7, Vector2(1, 0))
			put("a_wipes", f + 3.6, q + side * 2.5, Vector2(1, 0))
	_by_the_doors(f, ins)
	# Customer service at the end, or between the doors if there is no room for it.
	_place = "service"
	var middle := 0
	var from_q := hi + 11.5
	while from_q + 2.4 < m.wide - 2.6:
		middle += int(_service(f, from_q + 1.2))
		from_q += 2.4
	signs.append(["CUSTOMER SERVICE", f + 4.3, (hi + 11.5 + m.wide) * 0.5, true, 4.6])
	if middle < 2:
		signs.pop_back()
		signs.append(["CUSTOMER SERVICE", f + 4.3, lo + 9.5 + 4.8, true, 4.6])
		var at_q := lo + 9.5 + 1.2
		while middle < 4 and at_q < hi - 9.0:
			middle += int(_service(f, at_q))
			at_q += 2.4
		middle = 0
	_place = "front"
	var q := lo + 9.5 + (10.6 if middle < 2 else 0.0)
	while q < hi - 9.0:
		var id: String = _pick(_machines())
		var size := Cat.size(rng, design(id))
		put(id, f + 0.18 + size.z * 0.5, q + size.x * 0.5, Vector2(1, 0), size, Cat.look(rng, design(id), "budget"), WAY)
		q += size.x + rng.randf_range(0.3, 1.6)
	_far_front(f, lo)


## What stands about between the doors.
func _machines() -> Array:
	return ["o_vending_snacks", "o_vending_drinks", "a_moviebox", "a_coinbox", "m_claw", "a_watercooler", "a_bench", "a_giftcards", "a_bench", "a_photo", "a_keymaker"]


func _by_the_doors(_f: float, _ins: Array) -> void:
	pass


## Flowers and drinks at the groceries' end of the front wall. lo: where the first door is.
func _far_front(f: float, lo: float) -> void:
	var at := 2.4
	while at + 2.4 < lo - 9.5:
		put(_pick(["a_flowers", "a_drinkcooler", "a_icechest", "a_stack", "a_promo"]), f + 0.9, at + 1.2, Vector2(1, 0), Vector3.ZERO, {"goods": [K.G_SODA]}, WAY)
		at += 2.6


## A piece of the customer service counter with shelves behind it.
func _service(f: float, q: float) -> bool:
	put("a_rxshelf", f + 0.45, q, Vector2(1, 0), Vector3(2.38, 2.1, 0.45), {"goods": [K.G_KITCHEN, K.G_GADGETS]}, 1.0)
	return put("a_service", f + 3.4, q, Vector2(1, 0), Vector3(2.38, 1.08, 0.8), {}, 1.0)


# ------------------------------------------------------------------ the stock room

func _stock() -> void:
	_place = "stock"
	var p0 := INF
	var p1 := -INF
	for at: Vector2 in [_box.position, _box.end]:
		p0 = minf(p0, m.pq(at).x)
		p1 = maxf(p1, m.pq(at).x)
	# Roll-up doors in the back wall where the trucks are.
	for k in range(1, 5):
		for off in 40:
			var p := p1 - 0.2 - off * 0.25
			if put("a_dockdoor", p, m.wide * 0.34 + k * 4.2, Vector2(-1, 0), Vector3(2.9, 3.0, 0.16), {}, 2.2):
				break
	# Racks along the store, then whatever stands about.
	var rows := maxi(1, int((p1 - p0 + 1.0) / 5.4))
	for r in rows:
		var p := p0 + (p1 - p0) * (r + 0.5) / rows
		var q := 1.6
		while q + 2.7 < m.wide - 1.4:
			if int(q / 2.7) % 7 != 6:
				for side: int in [-1, 1]:
					put("a_rack", p + side * 0.56, q + 1.35, Vector2(side, 0), Vector3(2.68, 4.4, 1.08))
			q += 2.7
	for k in int(m.wide / 4.0):
		var p := rng.randf_range(p0 + 0.8, p1 - 0.8)
		var q := rng.randf_range(1.0, m.wide - 1.0)
		var way: Vector2 = _pick([Vector2(1, 0), Vector2(0, 1)])
		var id: String = _pick(["a_pallet", "a_pallet", "a_uboat", "a_uboat", "a_palletjack", "a_baler", "a_rolltainer"])
		var size := Cat.size(rng, design(id))
		if _roomy(p, q) and _free(m.rect(p - size.x * 0.5 - 0.95, p + size.x * 0.5 + 0.95, q - size.x * 0.5 - 0.95, q + size.x * 0.5 + 0.95)):
			put(id, p, q, way, size, {"goods": [K.G_KITCHEN]})


## May something stand about here in the stock room?
func _roomy(_p: float, _q: float) -> bool:
	return true


# ------------------------------------------------------------------ can you get everywhere?

## Take away pieces from number `from` on that nobody could walk up to.
func _reachable(from: int, solved: Dictionary, r: int) -> void:
	_wide = PackedByteArray()
	_wide.resize(ceili(_box.size.x / STEP) * ceili(_box.size.y / STEP))
	for _turn in 3:
		var nx := ceili(_box.size.x / STEP)
		var ny := ceili(_box.size.y / STEP)
		var grid := PackedByteArray()          # 0: not looked at, 1: taken, 2: reached
		grid.resize(nx * ny)
		for n in range(from, pieces.size()):
			var o := (pieces[n].at as Rect2).grow(0.36)
			for y in range(maxi(0, ceili((o.position.y - _box.position.y) / STEP - 0.5)), mini(ny, floori((o.end.y - _box.position.y) / STEP - 0.5) + 1)):
				for x in range(maxi(0, ceili((o.position.x - _box.position.x) / STEP - 0.5)), mini(nx, floori((o.end.x - _box.position.x) / STEP - 0.5) + 1)):
					grid[y * nx + x] = 1
		var begin := []
		for d: Dictionary in _planner.doors:
			begin.append(d.c + d["in"] * 0.7)
		for w: Dictionary in solved.walls:
			for gap: Dictionary in w.gaps:
				if int(w.ra) == r or int(w.rb) == r:
					begin.append(FloorPlanner.wall_point(w, gap.t, 0.6 if int(w.rb) == r else -0.6))
		# All other ways in have to be reached from the one that leads furthest.
		var most := 0
		var best := PackedByteArray()
		var all := []
		for at: Vector2 in begin:
			var c := Vector2i(((at - _box.position) / STEP).floor())
			if _box.has_point(at) and grid[c.y * nx + c.x] == 0 and _room_at(at) == r \
					and not all.any(func(g): return g[c.y * nx + c.x] == 2):
				var tried := grid.duplicate()
				var reached := _flood(tried, c, nx, ny, r)
				all.append(tried)
				if reached > most:
					most = reached
					best = tried
		if most > 0:
			grid = best
		var kept := pieces.slice(0, from)
		for n in range(from, pieces.size()):
			var o: Dictionary = pieces[n]
			if not o.d.has("lb") or _seen(o, grid, nx, ny):
				kept.append(o)
		var gone := pieces.size() - kept.size()
		pieces = kept
		dropped += gone
		if gone == 0:
			return


var dropped := 0
var _wide := PackedByteArray()          ## what _wide_enough() found: 0 not looked at, 1 yes, 2 no


## Is a cell of the grid in the room, and far enough from its walls to stand there?
func _wide_enough(x: int, y: int, nx: int, r: int) -> bool:
	var known := _wide[y * nx + x]
	if known == 0:
		var at := _box.position + Vector2(x + 0.5, y + 0.5) * STEP
		var ok := _room_at(at) == r
		for d: Vector2 in [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
			ok = ok and _room_at(at + d) == r
		known = 1 if ok else 2
		_wide[y * nx + x] = known
	return known == 1


## Mark what can be reached from a cell with 2. Returns the number of cells.
func _flood(grid: PackedByteArray, c: Vector2i, nx: int, ny: int, r: int) -> int:
	var todo := PackedInt32Array([c.y * nx + c.x])
	grid[c.y * nx + c.x] = 2
	var count := 1
	while not todo.is_empty():
		var k := todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		var x := k % nx
		var y := k / nx
		for q in 4:
			var x1: int = x + [1, -1, 0, 0][q]
			var y1: int = y + [0, 0, 1, -1][q]
			if x1 < 0 or y1 < 0 or x1 >= nx or y1 >= ny or grid[y1 * nx + x1] != 0:
				continue
			if not _wide_enough(x1, y1, nx, r):
				grid[y1 * nx + x1] = 1
				continue
			grid[y1 * nx + x1] = 2
			count += 1
			todo.append(y1 * nx + x1)
	return count


## Is there a reached spot before the middle of a piece?
func _seen(o: Dictionary, grid: PackedByteArray, nx: int, ny: int) -> bool:
	var c := (o.at as Rect2).get_center()
	var into := RoomSurvey.inward(o.side)
	for way: Vector2 in ([into, -into] if o.d.get("round", false) else [into]):
		var half: float = float(o.s.z) * 0.5
		for d: float in [0.45, 0.8]:
			for s: float in [0.0, -0.3, 0.3]:
				var p := c + way * (half + d) + Vector2(way.y, -way.x) * s
				var g := Vector2i(((p - _box.position) / STEP).floor())
				if g.x >= 0 and g.y >= 0 and g.x < nx and g.y < ny and grid[g.y * nx + g.x] == 2 and _standing(p, o.at):
					return true
	return false


## Is there room for somebody between the wall and a piece?
func _standing(p: Vector2, piece: Rect2) -> bool:
	var room := _room_at(p)
	for d: Vector2 in [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
		if not piece.has_point(p + d) and _room_at(p + d) != room:
			return false
	return true


# ------------------------------------------------------------------ blocks

func _blocks(b: Dictionary, z: float) -> Array:
	var cells := {}
	for p: Dictionary in pieces:
		var c := Vector2i(((p.at as Rect2).get_center() / BLOCK).floor())
		if not cells.has(c):
			cells[c] = []
		cells[c].append(p)
	var out := []
	var keys := cells.keys()
	keys.sort()
	for c: Vector2i in keys:
		var s := RoomSurvey.new()
		s.id = 1000 + out.size()
		s.role = "am_block"
		s.frame = fr
		var box: Rect2 = cells[c][0].at
		for p: Dictionary in cells[c]:
			box = box.merge(p.at)
		out.append({"room": s, "k": 0, "z": z, "c": fr.to_uv(box.get_center()), "half": box.size * 0.5, "ex": fr.ex, "of": "allmart", "use": "am_block",
			"home": b.amt.seed, "seed": hash([b.amt.seed, c]), "pieces": cells[c], "floor": _bare(c)})
	return out


## Places on the floor of a block, clear of the walls, for what people dropped (Litter).
func _bare(c: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(c)
	for _q in 150:
		var p := (Vector2(c) + Vector2(dice.randf(), dice.randf())) * BLOCK
		var room := _room_at(p)
		if _box.grow(-0.5).has_point(p) and [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)].all(func(d): return _room_at(p + d) == room):
			out.append(p)
	return out


## How each block of the sales floor looks from far away: a mesh as "far".
static func draw_far(blocks: Array) -> void:
	for e: Dictionary in blocks:
		var maker := StorageMaker.new()
		maker.far = true
		maker.sack = Ransack.of(e)
		for p: Dictionary in e.pieces:
			if p.place != "stock":
				maker.make(p.d, p.s, p.l, HomeFurnish.place(e.room.frame, p, float(e.z)), int(p.seed))
		e["far"] = maker.main.mesh()


# ------------------------------------------------------------------ overhead

## Strip lights, the signs of the departments and the numbers of the aisles.
func _overhead(z: float, height: float) -> ArrayMesh:
	var kit := SpeedballMaker.new()
	kit.brand = _brand
	_extra(kit, z)
	var lit := Color(1, 1, 1, K.AM_LAMP / 255.0)
	var y := height - 0.75
	for p_: int in range(0, int(m.deep / 6.0) + 1):
		var p := 3.0 + p_ * 6.0
		for q_: int in range(0, int(m.wide / 4.0)):
			var q := 2.0 + q_ * 4.0
			var c := m.point(p, q)
			if _room_at(c) < 0 or _room_at(m.point(p, q - 1.9)) != _room_at(c) or _room_at(m.point(p, q + 1.9)) != _room_at(c):
				continue
			_hang_at(kit, p, q, z)
			kit.box(-1.9, 1.9, y, y + 0.05, -0.09, 0.09, lit, FurnitureKit.ALL & ~FurnitureKit.TOP)
			kit.box(-2.0, 2.0, y + 0.05, y + 0.10, -0.12, 0.12, Color(0.80, 0.81, 0.82, K.ENAMEL / 255.0), FurnitureKit.ALL)
	for s: Array in signs:
		if _room_at(m.point(s[1], s[2])) < 0:
			continue
		_hang_at(kit, s[1], s[2], z, not s[3])
		var w: float = s[4]
		var number := String(s[0]).begins_with("#")
		var h := w / 4.0 if not number else w
		var y0 := 3.35 if not number else 2.75
		var back := Color(0.055, 0.18, 0.41, K.ENAMEL / 255.0)
		kit.box(-w * 0.5, w * 0.5, y0, y0 + h, -0.03, 0.03, back, FurnitureKit.SIDES & ~(FurnitureKit.FRONT | FurnitureKit.BACK) | FurnitureKit.BOTTOM | FurnitureKit.TOP)
		for turn: float in [0.0, PI]:
			kit.inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func():
				if number:
					kit.digit(int(String(s[0]).substr(1)), -w * 0.5, w * 0.5, y0, y0 + h, 0.031)
				else:
					var line := _sign_at(s[0])
					kit.strip(-w * 0.5, w * 0.5, y0, y0 + h, 0.031, line[0], line[1]))
		for x: float in [-w * 0.42, w * 0.42]:
			kit.box(x - 0.008, x + 0.008, y0 + h, height, -0.008, 0.008, Color(0.5, 0.5, 0.5, K.STEEL / 255.0), FurnitureKit.SIDES)
	return kit.main.mesh()


func _extra(_kit: AllMartMaker, _z: float) -> void:
	pass


## Draw with x along q and z towards the front (or turned a quarter).
func _hang_at(kit: FurnitureKit, p: float, q: float, z: float, turned := false) -> void:
	var o := fr.to_uv(m.point(p, q))
	var front := (fr.to_uv(m.point(p - 1.0, q)) - o).normalized()
	if turned:
		front = Vector2(front.y, -front.x)
	kit.at = Transform3D(Basis(Vector3(front.y, 0, -front.x), Vector3.UP, Vector3(front.x, 0, front.y)), Vector3(o.x, z, o.y))
