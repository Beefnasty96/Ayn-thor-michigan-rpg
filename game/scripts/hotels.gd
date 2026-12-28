class_name Hotels
extends RefCounted
## Every hotel, motel and inn in Michigan, built like the real one: its own wings and heights. The chains have parody names, the
## others and the famous ones their real names. What is known about each is in res://data/hotels/{ri}_{rj}.json (tools/hotels.py). A hotel
## is a set of Hospital's (which puts the wings on the map and opens the ways between them); here is what hotels do their own way.
##
## The data of a hotel, beside what every set has: "k" kind: m motel, l low with corridors, h full hotel, s suites with kitchens, i inn
## like a house, c casino, r resort, w water park; "br" number of the chain in BRANDS or -1, "r" its real name if that is another.
## A wing's "u" is for each floor "lobby,pool,..." (the rest are guest rooms), or the hall it is (HALLS). "m": [[wall, rooms, which one
## is the office or -1], ...] of a motel's wing, whose rooms have their doors outside; "up": which floor of the motel it is, each
## stands on the one below with a gallery along its doors (HotelExterior); "g": 1 with a pitched roof.

const KIND := "hotel"
const MOTEL_HIGH := 2.75           ## from one floor of a motel to the next
const HALLS := ["casino", "water", "ballroom", "dining", "pool"]
const ROOM_BAYS := 2               ## a motel's room is a door and a window wide
const EAVE := 0.12                 ## of a pitched roof over the ceiling

## Walls, "l" in the data, as Hospital.LOOKS: walls, their foot, how high that goes, windows. The roof, if it is pitched.
const LOOKS := {
	"beige": [[Surfaces.STUCCO_JOINTS, Color(0.83, 0.75, 0.61)], [Surfaces.LEDGESTONE, Color(0.60, 0.53, 0.44)], 1.3, Facade.PUNCHED],
	"sand": [[Surfaces.STUCCO, Color(0.80, 0.71, 0.56)], [Surfaces.BRICK_NORMAN, Color(0.55, 0.37, 0.28)], 3.0, Facade.PUNCHED],
	"cream": [[Surfaces.STUCCO, Color(0.88, 0.84, 0.73)], [Surfaces.CMU_SPLIT, Color(0.62, 0.56, 0.47)], 0.9, Facade.APARTMENT],
	"stucco": [[Surfaces.STUCCO_ROUGH, Color(0.84, 0.72, 0.56)], [Surfaces.STUCCO, Color(0.62, 0.44, 0.33)], 0.9, Facade.PUNCHED],
	"white": [[Surfaces.STUCCO, Color(0.90, 0.89, 0.85)], [Surfaces.CMU_PAINTED, Color(0.46, 0.52, 0.58)], 0.8, Facade.APARTMENT],
	"tudor": [[Surfaces.HALF_TIMBER, Color(0.88, 0.83, 0.72)], [Surfaces.BRICK, Color(0.52, 0.31, 0.25)], 1.1, Facade.APARTMENT],
	"bright": [[Surfaces.FIBER_CEMENT, Color(0.86, 0.87, 0.86)], [Surfaces.METAL_PANEL, Color(0.30, 0.34, 0.38)], 3.0, Facade.PUNCHED],
	"glass": [[Surfaces.METAL_PANEL, Color(0.58, 0.66, 0.72)], [Surfaces.GRANITE, Color(0.36, 0.37, 0.40)], 1.0, Facade.CURTAIN],
	"tan": [[Surfaces.LAP_WIDE, Color(0.76, 0.69, 0.56)], [Surfaces.BRICK_TUMBLED, Color(0.55, 0.42, 0.33)], 1.2, Facade.APARTMENT],
	"brick": [[Surfaces.BRICK, Color(0.56, 0.32, 0.25)], [Surfaces.SANDSTONE, Color(0.76, 0.70, 0.58)], 1.2, Facade.PUNCHED],
	"stone": [[Surfaces.ASHLAR, Color(0.76, 0.71, 0.61)], [Surfaces.RUSTICATED, Color(0.60, 0.56, 0.49)], 1.6, Facade.PUNCHED],
	"log": [[Surfaces.LOGS, Color(0.60, 0.42, 0.27)], [Surfaces.BOULDERS, Color(0.54, 0.51, 0.47)], 1.2, Facade.HOUSE],
	"victorian": [[Surfaces.LAP_NARROW, Color(0.93, 0.93, 0.90)], [Surfaces.LAP_BEADED, Color(0.80, 0.83, 0.80)], 0.8, Facade.SHUTTERS],
	"shingle": [[Surfaces.SHAKES, Color(0.60, 0.58, 0.52)], [Surfaces.FIELDSTONE, Color(0.58, 0.55, 0.50)], 1.0, Facade.HOUSE],
	"alpine": [[Surfaces.HALF_TIMBER, Color(0.92, 0.89, 0.80)], [Surfaces.FIELDSTONE, Color(0.62, 0.57, 0.50)], 1.2, Facade.SHUTTERS],
	"yellow": [[Surfaces.BRICK_PAINTED, Color(0.86, 0.74, 0.46)], [Surfaces.FIELDSTONE, Color(0.62, 0.58, 0.51)], 0.9, Facade.SHUTTERS],
	"block": [[Surfaces.CMU_PAINTED, Color(0.80, 0.86, 0.82)], [Surfaces.CMU_PAINTED, Color(0.34, 0.52, 0.50)], 0.8, Facade.APARTMENT],
	"knotty": [[Surfaces.CEDAR_BOARDS, Color(0.60, 0.44, 0.30)], [Surfaces.FIELDSTONE, Color(0.60, 0.56, 0.50)], 0.9, Facade.HOUSE],
}
const PITCHED := {"log": Color(0.27, 0.36, 0.29), "victorian": Color(0.35, 0.36, 0.39), "alpine": Color(0.44, 0.27, 0.21), "tudor": Color(0.31, 0.26, 0.24), "white": Color(0.36, 0.40, 0.46), "block": Color(0.44, 0.30, 0.27),
	"knotty": Color(0.30, 0.37, 0.30), "brick": Color(0.33, 0.31, 0.31), "shingle": Color(0.31, 0.32, 0.33)}

## The chains, in the order of BRANDS in tools/hotel_brands.py: [its name there, color of its sign, of the letters, second color, what it says about itself].
const BRANDS := [
	["Horriday Inn Express", "1d4f91", "ffffff", "6bb13d", "STAY DUMB"],
	["Horriday Inn", "14713f", "ffffff", "f2a900", "THE WORST SURPRISE IS EVERY SURPRISE"],
	["Hamsterton Inn", "1f3f7a", "ffffff", "c8242f", "FREE WHEEL IN EVERY ROOM"],
	["Discomfort Inn", "f0a01e", "1d2c55", "1d2c55", "BEDS LIKE A PARKING LOT"],
	["Low Quality Inn", "0d6b4e", "ffffff", "f3c13a", "WE NAMED IT HONESTLY"],
	["Worst Western", "17356f", "ffffff", "c9202c", "IT GETS NO WORSE"],
	["Motel 6 Feet Under", "1f4aa0", "ffffff", "c8242f", "WE'LL LEAVE THE LID OFF FOR YOU"],
	["Studio 6 Feet Under", "6b2f86", "ffffff", "f0b429", "FOR A LONGER REST"],
	["Super Ate", "f4c20d", "a3171f", "a3171f", "WE ATE BEFORE YOU CAME"],
	["Dazed Inn", "f3c51d", "1f3d7c", "e2701f", "WHERE AM I"],
	["Leaky Roof Inn", "b01f24", "ffffff", "3c3c3c", "BRING A BUCKET"],
	["Unfairfield Inn", "0f5d8c", "ffffff", "e8a33d", "LIFE ISN'T EITHER"],
	["Graveyard by Scarriott", "23402f", "f4efe0", "a7b64a", "QUIET NEIGHBORS"],
	["Resistance Inn by Scarriott", "123c5a", "ffffff", "d96f2b", "IT IS FUTILE"],
	["ClownePlace Suites by Scarriott", "d44a1c", "ffffff", "f5c542", "HONK FOR SERVICE"],
	["Sinkhole Suites by Scarriott", "3e6f58", "ffffff", "c7d36f", "GROUND FLOOR AND LOWER"],
	["Smelta Hotels by Scarriott", "2a2f36", "ffffff", "9aa5ad", "HOT METAL COLD ROOMS"],
	["JayWalk Scarriott", "3a2c22", "e4cd9a", "b08d57", "CROSS WHERE YOU LIKE"],
	["Scarriott", "8f1226", "ffffff", "d9b36c", "CHECK IN IF YOU DARE"],
	["Hellton Garbage Inn", "1c6a44", "ffffff", "e6b422", "PICKUP ON TUESDAYS"],
	["Homeworse Suites by Hellton", "1f6f9c", "ffffff", "e89a2f", "LIKE HOME BUT WORSE"],
	["Home2Late Suites by Hellton", "79b82a", "ffffff", "2b5f8a", "DOORS LOCK AT NINE"],
	["TroubleTree by Hellton", "2b4d3b", "ffffff", "b98d4a", "WARM COOKIE COLD STARE"],
	["Embarrassy Suites by Hellton", "263a63", "ffffff", "c39b45", "WE SAW THAT"],
	["Fals by Hellton", "ffd21f", "22314e", "2aa7c9", "TOTALLY REAL"],
	["Short Circuit by Hellton", "f26b2a", "ffffff", "34323c", "DO NOT TOUCH THE LAMP"],
	["Canopee by Hellton", "e7b02c", "2c2c2c", "3b8686", "PLEASE USE THE RESTROOM"],
	["Hellton", "1a2f55", "ffffff", "b9985a", "ABANDON ALL HOPE"],
	["Riott Place", "f28c28", "ffffff", "2c4f74", "BREAK SOMETHING"],
	["Riott House", "a42b2b", "ffffff", "eec64e", "THE POLICE KNOW US"],
	["Riott Regency", "2d3e6b", "ffffff", "aab4c8", "UPSCALE UNREST"],
	["Decaymont Inn", "1b7f8c", "ffffff", "f0c04a", "FRESHLY AGED SINCE FOREVER"],
	["La Cucaracha Inn", "f0b323", "6a2b16", "3f7f4f", "THEY CHECKED IN FIRST"],
	["Ramadamage", "9b1c2e", "ffffff", "d8b26a", "DEPOSIT REQUIRED"],
	["Knightmare Inn", "20205a", "f3d469", "b3262d", "SLEEP TIGHT SCREAM LIGHT"],
	["Econo Louse", "d3222a", "ffffff", "1f4c9a", "TINY GUESTS STAY FREE"],
	["Roadkill Inn", "1c4d8a", "ffffff", "e6b830", "FRESH DAILY"],
	["No Sleep Inn", "5b2a86", "ffffff", "69b96c", "COFFEE ALL NIGHT"],
	["Expired Stay America", "1a6e54", "ffffff", "f2f2ea", "BEST BEFORE 1998"],
	["Scandalwood Suites", "8c2742", "ffffff", "e5c98c", "WE WON'T TELL"],
	["Strayridge Suites", "2f6e6a", "ffffff", "d58a34", "DOGS AND DADS WELCOME"],
	["AmeriCan't", "1e4a8c", "ffffff", "c02631", "BECAUSE WE CANNOT"],
	["America's Worst Value Inn", "c51f30", "ffffff", "233a7a", "PAY MORE GET LESS"],
	["Contrary Inn & Suites", "2c5b38", "f4ecd2", "b5402b", "NO WE DON'T"],
	["Gravelodge", "2e6cb0", "ffffff", "f2b431", "SLEEPY BEAR SLEEPS FOREVER"],
	["Microbetel Inn", "2f8f5b", "ffffff", "e9d14d", "SMALL ROOMS SMALLER GUESTS"],
	["Radishson", "a3203f", "ffffff", "4d8f3a", "ROOTED IN HOSPITALITY"],
	["Scareaton", "39234f", "ffffff", "b69a5b", "BOO"],
	["The Wastin", "2b2b2b", "ffffff", "9d8b66", "A HEAVENLY WASTE OF MONEY"],
	["Frowne Plaza", "6c1d45", "ffffff", "c8a5b7", "SMILING COSTS EXTRA"],
	["Four Pints by Scareaton", "1e4f79", "ffffff", "e8a020", "THEN BED"],
	["Coward Johnson", "f07f21", "ffffff", "12a0a8", "28 FLAVORS OF FEAR"],
	["Dreary Inn", "3c5a5a", "ffffff", "a63a3a", "FREE HOT RAIN 5:30 TO 7"],
	["Wrongate", "a6322d", "ffffff", "56616b", "TURN AROUND"],
	["Thornhawk Suites", "5a3b22", "f2e2bf", "5a8a46", "MIND THE HEDGE"],
	["MudSpring Suites", "4f8a3a", "ffffff", "6d4c33", "SPRINGS IN EVERY MATTRESS"],
	["Not My Place", "d8512a", "ffffff", "3b3b3b", "NOT MY PROBLEM"],
	["Livid Hotels", "e0452c", "ffffff", "3a3a44", "DON'T TALK TO US"],
	["Scambria", "2d2f73", "ffffff", "3fb0c4", "RESORT FEE FEE"],
	["Carrion Inn", "c9782a", "ffffff", "2f3b55", "THE VULTURES LOVE IT"],
	["PainStay Suites", "2f7d86", "ffffff", "d9a13b", "OUCH"],
	["Subhuman Studios", "3a6b35", "ffffff", "dfc24a", "NO QUESTIONS ASKED"],
	["Oddly Hotels", "5fa844", "ffffff", "36454f", "PRIME NUMBERS ONLY"],
	["Hotel Indigone", "2f2a66", "ffffff", "7fb2d6", "IT WAS HERE YESTERDAY"],
	["Unsure Stay", "2a5ea8", "ffffff", "f0b030", "MAYBE"],
	["Mediocre Wolf Lodge", "5a3a22", "f1dfb4", "3f6b45", "HOWL AT A REASONABLE VOLUME"],
	["No AC Hotels by Scarriott", "262626", "ffffff", "c0392b", "OPEN A WINDOW"],
	["Aloof Hotels", "3a3a3a", "e9e23a", "d03f7f", "WHATEVER"],
	["Elephant by Wastin", "5c6e78", "ffffff", "8fb24a", "WE NEVER FORGET A BILL"],
	["Goner Hotels", "1f8a70", "ffffff", "f4b23c", "LAST ONE OUT GET THE LIGHTS"],
	["OH NO Rooms", "e01f2d", "ffffff", "2b2b2b", "OH NO"],
	["HomeClowne Studios", "2c66a8", "ffffff", "ee7f2d", "THE NOSE STAYS ON"],
	["The Ominous", "1c1c24", "d9c07a", "6c1f24", "YOU WERE EXPECTED"],
	["Budget Ghost", "f2f2ee", "2c4d8c", "c0333a", "TRANSPARENT PRICES"],
	["Scottish Sins", "12503a", "ffffff", "b3262d", "CONFESS AT CHECKOUT"],
	["Cobbled Stone Hotel", "54402f", "efe2c4", "8a8a80", "TWISTED ANKLES WELCOME"],
	["Grandstay... Away", "7a2634", "ffffff", "d9b871", "PLEASE"],
	["Victory Sin", "b3242c", "ffffff", "e6b93a", "EVERYBODY LOSES"],
	["Magnuson't Hotel", "7a1f2b", "ffffff", "8f9aa0", "PROBABLY FINE"],
	["Value Lace", "3f8d4c", "ffffff", "e7c94c", "FRILLS COST EXTRA"],
	["MGM Bland", "1d5a43", "e7cf8a", "c9a24b", "BEIGE NIGHTS"],
	["Ritz-Carcass", "20304c", "e4d3a2", "b29a5a", "DEAD ELEGANT"],
	["Atwell't Suites", "287a8a", "ffffff", "e7a93d", "COULD BE WORSE"],
	["So-Nasty Simply Suites", "e2582a", "ffffff", "45425a", "SIMPLY DON'T LOOK UNDER THE BED"],
	["Windbag Garden", "2d6b3d", "ffffff", "dba63b", "ASK US ANYTHING THEN SIT DOWN"],
]
## Colors of the others: sign, letters, second color.
const OWN := [["1f4f4a", "fff4d8", "d9a441"], ["7a1f24", "fff3d6", "e0b04a"], ["203a5e", "ffffff", "c9973c"], ["2f5a34", "fff6dc", "c7582c"], ["5b3a26", "f6e6c4", "6f8f4e"], ["c2491f", "fff6e2", "26505a"],
	["1d7a86", "ffffff", "f08a3c"], ["37304f", "f4e7b8", "b0475a"]]
const BOARDS := ["COLOR TV", "HBO OUR TREAT", "KITCHENETTES", "CLEAN ROOMS MOSTLY", "SMOKING ROOMS", "TRUCKERS WELCOME", "HUNTERS WELCOME", "SNOWMOBILERS WELCOME", "HEATED POOL SOMETIMES", "WEEKLY RATES", "AIR CONDITIONED", "FREE ICE",
	"FREE LOCAL CALLS", "AMERICAN OWNED", "PETS OK KIDS EXTRA", "NEW CARPET IN 9", "CONGRATS JEN AND MIKE", "PHONES IN ROOMS", "FISH CLEANING STATION", "NO PARTIES GARY"]
const KINDS := {"m": "MOTEL", "l": "HOTEL", "h": "HOTEL", "s": "SUITES", "i": "INN", "c": "CASINO", "r": "RESORT", "w": "WATER PARK"}


static func brand(h: Dictionary) -> Array:
	return BRANDS[int(h.br)] if int(h.br) >= 0 else []


## Colors of its sign, the letters on it, and the second one.
static func colors(h: Dictionary) -> Array:
	var c: Array = brand(h).slice(1, 4) if int(h.br) >= 0 else OWN[absi(hash([h.x, h.y0, "sign"])) % OWN.size()]
	return c.map(func(s): return Color(String(s)))


## One line about itself: the chains' own, or what a motel has.
static func slogan(h: Dictionary) -> String:
	if int(h.br) >= 0:
		return brand(h)[4]
	if int(h.y) > 0:
		return "SINCE %d" % int(h.y)
	return BOARDS[absi(hash([h.x, h.y0])) % BOARDS.size()] if h.k == "m" else ""


static func hall_of(b: Dictionary) -> String:
	var u := String(b.hosp.w.u[0])
	return u if u in HALLS else ""


## Do the rooms of a wing have their doors outside?
static func is_motel(b: Dictionary) -> bool:
	return Hospital.is_wing(b) and b.hosp.w.has("m")


## Which floor of a motel a wing is; the ones over the first have a gallery.
static func up(b: Dictionary) -> int:
	return int(b.hosp.w.get("up", 0))


## Does another floor of a motel stand on this one?
static func has_over(b: Dictionary) -> bool:
	var w: Dictionary = b.hosp.w
	return w.has("m") and b.hosp.h.bld.any(func(bld): return bld.w.any(func(o): return int(o.get("up", 0)) == int(w.get("up", 0)) + 1 and o.o == w.o))


static func rooms_on(w: Dictionary, k: int) -> PackedStringArray:
	return String(w.u[mini(k, w.u.size() - 1)]).split(",", false)


static func class_of(_bld: Dictionary) -> String:
	return "hotel"


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l, LOOKS.cream).duplicate(true)
	var n := absi(hash([h.x, h.y0]))
	var c: Color = out[0][1]
	out[0][1] = Color.from_hsv(fposmod(c.h + (n % 7 - 3) * 0.006, 1.0), clampf(c.s * (0.8 + (n / 7 % 5) * 0.1), 0.0, 1.0), clampf(c.v * (0.93 + (n / 35 % 6) * 0.025), 0.0, 1.0))
	if h.k == "m" and int(h.br) < 0:
		# Each owner painted the foot of the walls in a color of their own.
		var second: Color = colors(h)[n % 2 * 2]
		if h.l in ["white", "block", "cream"]:
			out[1][1] = second.lerp(Color(0.7, 0.7, 0.68), 0.25)
	if up(b) > 0:
		out[1] = out[0]
	return out


## Roof of a wing with a pitched one, or null.
static func roof(b: Dictionary) -> Variant:
	if not b.has("g"):
		return null
	var h: Dictionary = b.hosp.h
	var c: Color = PITCHED.get(h.l, Color(0.36, 0.33, 0.31))
	if int(h.br) >= 0 and brand(h)[0] == "Leaky Roof Inn":
		c = Color(0.55, 0.16, 0.14)
	return Surfaces.tint(Surfaces.ROOF_SEAM if h.l in ["log", "alpine"] else Surfaces.SHINGLE_ARCH, c)


static func style(b: Dictionary, region: Rect2, area: float) -> String:
	if is_motel(b) or hall_of(b) != "":
		return "hall"
	return InteriorBuilder._style(KIND, region, area)


static func hall(b: Dictionary, planner: FloorPlanner, region: Rect2, front: int) -> Array:
	if is_motel(b):
		return HotelRooms.motel(b, planner, region)
	return [FloorPlanner.cell(region, "ho_" + hall_of(b), front, {"hub": true, "big": true})]


# ------------------------------------------------------------------ doors of a motel

## The doors along a motel's walls, one for each room. Two rooms' doors are side by side, as they mostly are.
static func motel_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var out := []
	var fl: float = b.hosp.z
	var c := colors(b.hosp.h)
	var n_ := absi(hash([b.hosp.h.x, "doors"]))
	var leaf := Color([c[0], c[2], Color(0.86, 0.85, 0.80), c[0].lerp(Color(0.5, 0.5, 0.5), 0.3)][n_ % 4], [InteriorBuilder.DOOR_FLUSH, InteriorBuilder.DOOR_PANELS, InteriorBuilder.DOOR_FLUSH][n_ / 4 % 3] / 16.0)
	for row: Array in b.hosp.w.m:
		var q := int(row[0])
		if q >= ring.size():
			continue
		var n := int(row[1])
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		var bw := (seg - 2.0 * Facade.MARGIN) / (n * ROOM_BAYS)
		for i in n:
			var bay := i * ROOM_BAYS + (1 if i % 2 == 0 else 0)
			var s := Facade.MARGIN + (bay + 0.5) * bw - InteriorBuilder.DOOR_W * 0.5
			var d := InteriorBuilder._door_at(ring, area, q, s, fl, t)
			d["use"] = "main" if i == int(row[2]) else "room"
			if d.use == "room":
				d["look"] = leaf
			d["room"] = [q, i, n]
			d.ground = fl - 0.03                    # it opens to the walkway or the gallery (HotelExterior)
			d["level"] = true
			out.append(d)
	return out


## Number on a room's door: 1xx downstairs, 2xx upstairs.
static func number(b: Dictionary, d: Dictionary) -> int:
	var n := 0
	for row: Array in b.hosp.w.m:
		if int(row[0]) == int(d.room[0]):
			break
		n += int(row[1])
	var before := 0
	for bld: Dictionary in b.hosp.h.bld:
		for w: Dictionary in bld.w:
			if w.o == b.hosp.w.o:
				return (up(b) + 1) * 100 + before + n + int(d.room[1]) + 1
			if w.has("m") and int(w.get("up", 0)) == 0:
				for row: Array in w.m:
					before += int(row[1])
	return 100 + n


# ------------------------------------------------------------------ windows

## Guest rooms have one window each; the ends of a wing are mostly plain. [street level, above, bays that must be (motels)].
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var o: Array = b.o
	var n := o.size() / 2
	var hall_ := hall_of(b)
	var st: int = look(b)[3]
	var out := []
	if is_motel(b):
		for q in n:
			out.append([Facade.NONE, Facade.NONE])
		for row: Array in b.hosp.w.m:
			if int(row[0]) < n:
				out[int(row[0])] = [Facade.HOUSE if st == Facade.SHUTTERS else st, Facade.NONE, int(row[1]) * ROOM_BAYS]
		return out
	for q in n:
		var seg := Vector2(o[q * 2], o[q * 2 + 1]).distance_to(Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1]))
		var luck := absi(hash([h.x, b.hosp.id, q])) % 100
		var low := st
		var high := st
		match hall_:
			"casino", "ballroom":
				low = Facade.NONE
				high = low
			"water": low = Facade.HIGH if seg > 11.0 and luck < 60 else Facade.NONE
			"pool": low = Facade.FRONT if seg > 9.0 and luck < 55 else Facade.NONE
			"dining": low = Facade.FRONT if seg > 8.0 and luck < 70 else Facade.NONE
			_:
				if luck < (70 if seg < 14.0 and h.k != "i" else 10):
					low = Facade.NONE
					high = Facade.NONE
				if seg < 14.0 and b.hosp.w.f > 1 and luck >= 45:
					high = st
		out.append([low, high])
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") != "main":
			continue
		var seg := Vector2(o[d.q * 2], o[d.q * 2 + 1]).distance_to(Vector2(o[(d.q + 1) % n * 2], o[(d.q + 1) % n * 2 + 1]))
		if not h.k in ["i", "m"]:
			out[d.q][0] = Facade.SHOP if seg < 9.0 else Facade.FRONT
	return out
