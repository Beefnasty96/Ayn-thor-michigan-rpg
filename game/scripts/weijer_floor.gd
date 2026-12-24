class_name WeijerFloor
extends AllMartFloor
## Fills a Weijer the way AllMartFloor fills an All-Mart, but laid out differently: a fresh market with
## a wooden floor where the groceries begin (fruit, cheese, bread, wine), twice as much food, longer
## aisles with wider lanes, and half of the other departments with their shelves across the store. By
## the front wall are the bottle machines, the coffee counter and, at every entrance, the pony.

const OWN := {
	"produce": ["FRESH MARKET", [[K.P_APPLES]], "market"],
	"cheese": ["DELI & CHEESE", [[K.G_DELI]], "cheese"],
	"bulk": ["BULK CANDY", [[K.G_CANDY]], "bulk"],
	"wine": ["WINE & BEER", [[K.G_WINE], [K.G_WINE, K.G_BEER]], "wine"],
	"bakery": ["BAKERY", [[K.G_BREAD]], "bakery"],
	"cans": ["PANTRY", [[K.G_CANS, K.G_JARS], [K.G_JARS], [K.G_CANS, K.G_PASTA]], "aisles"],
	"pasta": ["PANTRY", [[K.G_PASTA], [K.G_PASTA, K.G_JARS], [K.G_CANS]], "aisles"],
	"cereal": ["BREAKFAST", [[K.G_CEREAL], [K.G_CEREAL, K.G_BREAD], [K.G_CEREAL, K.G_COFFEE]], "aisles"],
	"coffee": ["COFFEE", [[K.G_COFFEE], [K.G_COFFEE, K.G_WATER]], "coffee"],
	"drinks": ["SNACKS & POP", [[K.G_SODA], [K.G_SODA, K.G_WATER], [K.G_BEER, K.G_SODA]], "aisles"],
	"snacks": ["SNACKS & POP", [[K.G_CHIPS], [K.G_CHIPS, K.G_CANDY], [K.G_CANDY]], "aisles"],
	"frozen": ["FROZEN", [[K.G_FROZEN]], "frozen"],
	"health": ["PHARMACY", [[K.G_MEDS], [K.G_SHAMPOO, K.G_MEDS]], "low"],
	"paper": ["CLEANING", [[K.G_PAPER], [K.G_CLEAN], [K.G_PAPER, K.G_CLEAN]], "across"],
	"pets": ["PETS & FISH TANKS", [[K.G_PETS], [K.G_PETS, K.G_CANS]], "pets"],
	"kitchen": ["HOME", [[K.G_KITCHEN], [K.G_KITCHEN, K.G_JARS]], "across"],
	"bedding": ["HOME", [[K.G_BABY]], "bedding"],
	"party": ["PARTY & BOOKS", [[K.G_TOYS], [K.G_SCHOOL], [K.G_CANDY]], "party"],
	"toys": ["TOYS & BIKES", [[K.G_TOYS], [K.G_TOYS, K.G_GAMES]], "toys"],
	"sports": ["OUTDOORS", [[K.G_SPORTS], [K.G_SPORTS, K.G_SHOES]], "outdoors"],
	"baby": ["BABY", [[K.G_BABY], [K.G_BABY, K.G_TOYS]], "across"],
	"hardware": ["HARDWARE", [[K.G_TOOLS], [K.G_TOOLS, K.G_PAINT], [K.G_OIL]], "tall"],
}
## Rows of the sign textures from WJ_DEPT_A on, four to each.
const OWN_SIGNS := ["FRESH MARKET", "BAKERY", "DELI & CHEESE", "BULK CANDY", "MEAT & FISH", "DAIRY", "FROZEN", "WINE & BEER", "PANTRY", "SNACKS & POP", "COFFEE", "BREAKFAST",
	"PHARMACY", "BEAUTY", "CLOTHING", "SHOES", "PETS & FISH TANKS", "HOME", "TOYS & BIKES", "ELECTRONICS", "OUTDOORS", "HARDWARE", "GARDEN", "BABY",
	"CHECKOUT", "SELF CHECKOUT", "SERVICE DESK", "CLEANING", "BOTTLE RETURN", "EMPLOYEES ONLY", "RESTROOMS", "PARTY & BOOKS"]
const SAME := {"MEAT": "MEAT & FISH", "DELI": "DELI & CHEESE", "CUSTOMER SERVICE": "SERVICE DESK", "AUTO": "HARDWARE", "OFFICE & BOOKS": "PARTY & BOOKS", "GROCERY": "PANTRY", "SPORTS": "OUTDOORS",
	"PRODUCE": "FRESH MARKET", "SNACKS": "SNACKS & POP", "TOYS": "TOYS & BIKES", "PETS": "PETS & FISH TANKS"}

var _market := []                 ## [[p0, p1, q0, q1], ...] where the wooden floor goes


## The small ones sell little but food.
func _small() -> bool:
	return m.wide * (m.back - m.front) < 11000.0


func _grid_size() -> Dictionary:
	return {"col": 20.0, "row": 23.0, "lane": 4.0, "food": 0.75 if _small() else 0.55}


func _dept(name: String) -> Array:
	return OWN.get(name, DEPTS.get(name, []))


func _sign_at(name: String) -> Array:
	var n := OWN_SIGNS.find(SAME.get(name, name))
	return [K.WJ_DEPT_A + n / 4, n % 4]


func _names(c: int, r: int, rows: int, food: int, goods: int) -> Array:
	if c < food:
		if rows == 1:
			return [["produce"], ["bakery", "frozen"], ["cereal", "cans"], ["frozen", "drinks"], ["snacks", "wine"], ["pasta", "coffee"]][c % 6] if food > 1 else ["produce", "frozen"]
		if r == 0:
			match food:
				1: return ["produce", "wine"]
				2: return ["produce"] if c == 0 else ["bakery", "wine"]
			return [["produce"], ["bakery", "cheese"], ["wine", "bulk"], ["snacks"]][mini(c, 3)]
		if r == rows - 1 and (c > 0 or food == 1):
			return ["frozen"] if c % 2 == 1 or food == 1 else ["frozen", "drinks"]
		return [["cans", "cereal"], ["coffee", "pasta"], ["snacks", "drinks"], ["cereal", "bulk"]][(c + r * 2 + 2) % 4]
	var i := c - food
	var list := []
	if rows == 1:
		list = ["pharmacy", "health", "paper", "clothing", "electronics"]
	elif r == 0:
		list = ["pharmacy", "beauty", "party", "garden"] if rows > 2 else ["pharmacy", "beauty", "clothing", "shoes", "garden"]
	elif r == rows - 1:
		list = ["electronics", "toys", "sports", "hardware"] if rows > 2 else ["electronics", "pets", "toys", "sports", "hardware"]
	elif r == 1:
		list = ["clothing", "shoes", "pets", "paper"]
	else:
		list = ["clothing", "bedding", "baby", "kitchen", "health"]
	var from := i * list.size() / goods
	var to := maxi(from + 1, (i + 1) * list.size() / goods)
	return list.slice(from, mini(to, from + 2))


func _fixtures(kind: String, p0: float, p1: float, q0: float, q1: float, goods: Array) -> void:
	var qm := (q0 + q1) * 0.5
	match kind:
		"across": _runs(p0, p1, q0, q1, false, ["a_shelf"], goods)
		"coffee":
			_runs(p0 + 2.4, p1, q0, q1, true, ["a_shelf"], goods)
			for q: float in [qm - 1.6, qm, qm + 1.6]:
				put("w_beans", p0 + 0.4, q, Vector2(-1, 0), Vector3.ZERO, {}, 0.9)
		"market":
			_market.append([p0 - 1.5, p1 + 0.8, q0 - 1.6, q1 + 1.0])
			var n := 0
			for i in maxi(1, int((p1 - p0 + 1.2) / 3.2)):
				for j in maxi(1, int((q1 - q0 + 1.2) / 3.7)):
					var id: String = ["a_produce", "w_crates", "a_produce_round", "a_produce", "a_produce_tier", "w_crates", "w_pumpkins", "a_produce"][(n + i * 2) % 8]
					n += 1
					put(id, p0 + 1.0 + i * 3.2, q0 + 1.5 + j * 3.7, Vector2(-1 if id == "a_produce_tier" else 0, 0 if id == "a_produce_tier" else 1))
			put("w_samples", p0 - 0.6, qm, Vector2(-1, 0))
		"cheese":
			_market.append([p0 - 1.5, p1 + 0.8, q0 - 1.0, q1 + 1.0])
			var n := 0
			for i in maxi(1, int((p1 - p0 + 1.0) / 3.4)):
				for j in maxi(1, int((q1 - q0 + 1.4) / 4.2)):
					put(["w_cheese", "w_saladbar", "w_cheese", "a_caketable", "w_barrel"][n % 5], p0 + 1.0 + i * 3.4, q0 + (q1 - q0) * (j + 0.5) / maxi(1, int((q1 - q0 + 1.4) / 4.2)), Vector2(1, 0) if i % 2 == 1 and q1 - q0 > 6.0 else Vector2(0, 1))
					n += 1
			put("w_samples", p0 - 0.6, qm, Vector2(-1, 0))
		"bulk":
			_runs(p0 + 2.6, p1, q0, q1, true, ["w_bulk"], goods, "a_endcap", 2.4)
			put("w_popcorn", p0 + 0.6, qm - 1.4, Vector2(-1, 0), Vector3.ZERO, {}, 0.9)
			put("w_barrel", p0 + 0.7, qm + 1.2, Vector2(-1, 0))
		"wine":
			_market.append([p0 - 1.5, p1 + 0.8, q0 - 1.0, q1 + 1.0])
			_runs(p0 + 3.0, p1 - 2.6, q0, q1, true, ["w_wine"], goods, "", 2.4)
			_grid(p0, p0 + 1.4, q0, q1, 3.0, 2.8, func(p, q): put(_pick(["w_barrel", "w_beerstack", "w_barrel"]), p, q, Vector2(-1, 0), Vector3.ZERO, {"goods": [K.G_BEER]}))
			_grid(p1 - 1.2, p1, q0, q1, 3.0, 2.8, func(p, q): put("w_beerstack", p, q, Vector2(1, 0), Vector3.ZERO, {"goods": [K.G_BEER]}))
		"pets":
			var n := int((q1 - q0) / SECTION)
			for k in n:
				put("w_fishtanks", p0 + 0.3, qm + (k - (n - 1) * 0.5) * SECTION, Vector2(-1, 0), Vector3(SECTION, 2.05, 0.6), {}, 1.0)
			_runs(p0 + 2.6, p1, q0, q1, true, ["a_shelf"], goods)
		"party":
			_runs(p0 + 2.8, p1, q0, q1, false, ["w_party", "a_shelf_low"], goods)
			put("w_balloons", p0 + 0.5, qm - 2.0, Vector2(-1, 0), Vector3.ZERO, {}, 0.8)
			put("w_cards", p0 + 0.5, qm, Vector2(-1, 0), Vector3.ZERO, {}, 0.8)
			put("w_magazines", p0 + 0.5, qm + 2.0, Vector2(-1, 0), Vector3.ZERO, {}, 0.8)
		"outdoors":
			_runs(p0 + 3.4, p1 - 3.0, q0, q1, false, ["a_shelf", "a_shelf_peg"], goods)
			_grid(p0, p0 + 2.0, q0, q1, 2.6, 3.2, func(p, q): put(_pick(["w_tent", "w_sleds", "w_tent"]), p, q, Vector2(-1, 0)))
			_grid(p1 - 2.0, p1, q0, q1, 2.0, 2.9, func(p, q): put(_pick(["a_ballcage", "a_kayaks", "w_sleds", "a_weights"]), p, q, Vector2(1, 0)))
		_: super(kind, p0, p1, q0, q1, goods)


func _bargains() -> Array:
	return ["a_dumpbin", "a_stack", "w_beerstack", "a_promo", "w_pumpkins", "a_dumpbin", "w_samples", "w_barrel"]


# ------------------------------------------------------------------ along the walls

func _end_wall(f: float, far: bool) -> Array:
	if far:
		if f < 0.45:
			return ["a_shelf", [_pick([K.G_GARDEN, K.G_GARDEN, K.G_PAINT])], "garden"]
		return ["a_shelf_tall", [_pick([K.G_TOOLS, K.G_OIL])], "hardware"] if f < 0.75 else ["a_shelf", [K.G_SPORTS], "sports"]
	if f < 0.26:
		return ["a_opencooler", [K.P_GREENS], "produce"]
	if f < 0.42:
		return [_pick(["w_oven", "a_bakerycase", "a_bakerycase"]), [], "bakery"]
	if f < 0.58:
		return [_pick(["w_fishcase", "w_fishcase", "w_lobsters"]), [], "meat"]
	return ["a_meatcase", [K.G_MEAT if f < 0.85 else K.G_DELI], "meat" if f < 0.85 else "deli"]


func _back_wall(f: float) -> Array:
	if f < (0.75 if _small() else 0.40):
		return ["a_milkcase", [K.G_MILK, K.G_DAIRY], "dairy"]
	if f < 0.56 or _small():
		return ["w_beercooler", [K.G_BEER, K.G_SODA], "wine"]
	return ["a_shelf", [_pick([K.G_TOYS, K.G_KITCHEN])], "toys"] if f < 0.76 else ["a_tvwall", [], "electronics"]


func _wall_names(from: float, line: float) -> void:
	signs.append(["MEAT", lerpf(from, line, 0.62), 2.2, false, 4.4])
	signs.append(["DAIRY", line - 2.4, m.wide * 0.22, true, 3.6])
	signs.append(["WINE & BEER", line - 2.4, m.wide * 0.48, true, 3.6])
	signs.append(["ELECTRONICS", line - 2.4, m.wide * 0.84, true, 4.4])


# ------------------------------------------------------------------ the front

func _machines() -> Array:
	return ["w_magazines", "o_vending_drinks", "a_coinbox", "w_cards", "m_claw", "a_bench", "a_giftcards", "w_kidcart", "a_bench", "w_balloons", "a_keymaker", "a_photo", "a_watercooler"]


## The pony waits at every door, before anything else gets a place there.
func _by_the_doors(f: float, ins: Array) -> void:
	for n in ins.size():
		var q: float = ins[n]
		var s := 1.0 if n % 2 == 0 else -1.0
		for off: float in [8.9, 9.6, 10.4]:
			if put("w_pony", f + 0.75, q + s * off, Vector2(1, 0), Vector3.ZERO, {}, WAY) or put("w_pony", f + 0.75, q - s * off, Vector2(1, 0), Vector3.ZERO, {}, WAY):
				break


func _far_front(f: float, lo: float) -> void:
	# Empty bottles, then coffee. The front may be a step further back here.
	while f < m.front + 14.0 and not _inside(m.rect(f + 0.2, f + 3.5, 3.0, 4.0)):
		f += 0.25
	var at := 1.0
	var n := 0
	while at + 1.1 < lo - 14.0 and n < 7:
		n += int(put("w_bottles", f + 0.6, at + 0.55, Vector2(1, 0), Vector3(1.0, 1.88, 0.8), {}, WAY))
		at += 1.1
	if n > 0:
		signs.append(["BOTTLE RETURN", f + 2.6, 1.0 + n * 0.55, true, minf(3.6, n * 1.1)])
		for k in 2:
			put("w_bottlebin", f + 3.2, 1.8 + k * 1.9, Vector2(1, 0))
	at += 0.6
	while at + 3.0 < lo - 9.8:
		if put("w_coffeebar", f + 3.0, at + 1.5, Vector2(1, 0), Vector3(3.0, 1.05, 0.8), {}, WAY):
			signs.append(["COFFEE", f + 3.2, at + 1.5, true, 2.6])
			put("w_beans", f + 0.5, at + 1.5, Vector2(1, 0), Vector3.ZERO, {}, WAY)
			break
		at += 0.7


# ------------------------------------------------------------------ overhead

## Boards on the floor of the fresh market.
func _extra(kit: AllMartMaker, z: float) -> void:
	kit.at = Transform3D.IDENTITY
	kit.shift = Vector2.ZERO
	var tone: Color = [Color(0.60, 0.44, 0.30, K.PLANKS / 255.0), Color(0.68, 0.54, 0.38, K.PLANKS / 255.0), Color(0.50, 0.38, 0.28, K.PLANKS / 255.0)][_theme % 3]
	const S := 1.5
	for a: Array in _market:
		for i in int((float(a[1]) - float(a[0])) / S):
			for j in int((float(a[3]) - float(a[2])) / S):
				var p := float(a[0]) + i * S
				var q := float(a[2]) + j * S
				var c := []
				for o: Vector2 in [Vector2(0, 0), Vector2(S, 0), Vector2(S, S), Vector2(0, S)]:
					var f := m.point(p + o.x, q + o.y)
					if _room_at(f) != _room_at(m.point(p + S * 0.5, q + S * 0.5)) or _room_at(f) < 0:
						break
					var uv := fr.to_uv(f)
					c.append(Vector3(uv.x, z + 0.012, uv.y))
				if c.size() == 4:
					kit.quad(c[0], c[1], c[2], c[3], Vector3.UP, tone, Vector2(p, q), Vector2(p + S, q), Vector2(p + S, q + S), Vector2(p, q + S))


## Not where the stock room is only a passage, such as between the office and a corner of the building.
func _roomy(p: float, q: float) -> bool:
	for k in 8:
		var off := Vector2.from_angle(k * PI / 8.0) * 1.9
		if _room_at(m.point(p + off.x, q + off.y)) != _room and _room_at(m.point(p - off.x, q - off.y)) != _room:
			return false
	return true
