class_name Fish
extends RefCounted
## The rules of fishing: which fish live where, which of them takes what is on the hook, how long and heavy it is, and how many stars it gets.
## The fish themselves are in FishList, the rod and the fight in PlayerRod, hooks and lures in Tackle.
##
## A fish is an item: {"id": "fish", "sp": the species, "in": inches, "lb": pounds, "q": 0 to 2 for one to three stars, "born": Foods.clock
## when it was caught}. The stars say how big it is for its kind: small, good, trophy. What is cut from it is {"id": "fish_cut", "sp", "lb", ...}.

const ID := "fish"
const CUT := "fish_cut"
const CALLED := ["Small one", "Good size", "Trophy"]
const DOES := ["small for its kind", "a good size for its kind", "one of the biggest of its kind"]

const TROPHY := 0.09                 ## how often a fish is longer than usual ...
const YOUNG := 0.10                  ## ... or shorter
const LEGEND := 0.0035               ## how often something bites that nobody will believe, where it could be
const MINNOW := 6.0                  ## inches: up to here a fish is bait for others
const TINY := 6.0                    ## the usual length up to which it is a small kind, that hardly gets a hook into its mouth
const MEAT := 0.42                   ## of a fish is on its fillets
const PIECE := 0.75                  ## pounds of a fillet at most, ...
const PIECES := 12                   ## ... of so many at most
const WHOLE := 13.0                  ## inches: what is longer doesn't go into a pan in one piece
const NORTH := 420000.0              ## y of the map, about Clare
const FOOT := 0.3048
const ROAM := 9.0                     ## meters: so far fish come out of deeper water
const BROOK := 9.0                   ## meters: water that ends this near on both sides is a stream

const WATERS := {"S": "Lake Superior", "M": "Lake Michigan", "H": "Lake Huron", "E": "Lake Erie", "C": "Lake St. Clair", "l": "a lake", "p": "a pond", "r": "a river", "s": "a stream"}

## Cube of the inches for a pound, for those without a record.
const SLIM := {"sunfish": 1300.0, "crappie": 1500.0, "bass": 1700.0, "perch": 2400.0, "darter": 3000.0, "pike": 3700.0, "stout": 2100.0, "trout": 2700.0, "salmon": 2500.0, "whitefish": 2900.0, "grayling": 2900.0,
	"slim": 4000.0, "catfish": 2100.0, "carp": 1500.0, "sucker": 2500.0, "minnow": 2700.0, "shiner": 2500.0, "shortgar": 6300.0, "herring": 2700.0, "lamprey": 11600.0, "loach": 5200.0, "topminnow": 2700.0,
	"stickleback": 3200.0, "sculpin": 2200.0, "goby": 2200.0}
## Calories in 100 grams of the raw meat (USDA FoodData Central), by shape; all others are as lean as a perch.
const RICH := {"trout": 141.0, "salmon": 179.0, "whitefish": 134.0, "carp": 127.0, "catfish": 95.0, "eel": 184.0, "sturgeon": 105.0, "herring": 197.0, "sucker": 92.0, "pike": 88.0, "bass": 114.0, "drum": 119.0, "furry": 148.0, "paddle": 120.0}
const LEAN := 91.0


static func has(sp: String) -> bool:
	return FishList.ALL.has(sp) or FishList.LEGENDS.has(sp)


static func row(sp: String) -> Array:
	return FishList.ALL[sp] if FishList.ALL.has(sp) else FishList.LEGENDS.get(sp, FishList.ALL.yellow_perch)


static func legend(sp: String) -> bool:
	return FishList.LEGENDS.has(sp)


static func name_of(sp: String) -> String:
	return row(sp)[0]


static func shape(sp: String) -> String:
	return row(sp)[9]


static func fight(sp: String) -> float:
	return row(sp)[12]


# ------------------------------------------------------------------ sizes

## Pounds of one that long, neither fat nor thin.
static func pounds(sp: String, inches: float) -> float:
	var r := row(sp)
	if float(r[4]) > 0.0:
		return float(r[4]) * pow(inches / float(r[3]), 3.1)
	return pow(inches, 3.0) / float(SLIM.get(r[9], 2500.0))


## Pounds of the heaviest anybody caught, 0 if nobody weighed it.
static func record(sp: String) -> float:
	return row(sp)[4]


## How many stars one that long gets, 0 to 2.
static func stars(sp: String, inches: float) -> int:
	var r := row(sp)
	return 2 if inches >= float(r[2]) else 1 if inches >= lerpf(r[1], r[2], 0.5) else 0


## One of them. luck: 0 as usual, up to 1 for more of the big ones.
static func one(sp: String, rng: RandomNumberGenerator, luck := 0.0) -> Dictionary:
	var r := row(sp)
	var lo: float = r[1]
	var hi: float = r[2]
	var x := rng.randf()
	var inches := lo + (hi - lo) * minf(pow((rng.randf() + rng.randf()) * 0.5, lerpf(1.05, 0.75, luck)), 0.995)
	var big := TROPHY * (1.0 + 1.6 * luck)
	if x < big:
		inches = lerpf(hi, float(r[3]) * 1.01, pow(rng.randf(), 2.6))
	elif x > 1.0 - YOUNG * (1.0 - 0.7 * luck):
		inches = lo * rng.randf_range(0.62, 1.0)
	inches = snappedf(inches, 0.1)
	var lb := pounds(sp, inches) * clampf(rng.randfn(1.0, 0.05), 0.88, 1.12)
	return {"id": ID, "sp": sp, "in": inches, "lb": snappedf(lb, 0.01) if lb >= 0.1 else maxf(snappedf(lb, 0.001), 0.001), "q": stars(sp, inches), "born": Foods.clock}


## The water at a point of the world (WorldStreamer.water_at), [] where the ground is above it:
## the map's shores lie up to ten meters inside its water.
static func wet(world: WorldStreamer, at: Vector2) -> PackedFloat32Array:
	var w := world.water_at(at)
	if not w.is_empty():
		var ground := world.height_at(at)
		if not is_nan(ground) and w[0] - ground < 0.05:
			return PackedFloat32Array()
	return w


## Meters of water there, and what fish from deeper water near by make of it.
static func _deep(world: WorldStreamer, at: Vector2, level: float) -> float:
	var out := 0.0
	for k in 7:
		var p := at if k == 6 else at + Vector2.from_angle(TAU * k / 6.0) * ROAM
		var ground := world.height_at(p)
		if not is_nan(ground) and not world.water_at(p).is_empty():
			out = maxf(out, (level - ground) * (1.0 if k == 6 else 0.7))
	return out


# ------------------------------------------------------------------ where

## What kind of water this is, for who lives in it: {"w": letter of WATERS, "ft": how deep, "lon", "lat", "north", "up"}, or {} on land.
static func place(world: WorldStreamer, at: Vector2) -> Dictionary:
	var there := wet(world, at)
	if there.is_empty():
		return {}
	var ll: Vector2 = world.catalog.world_to_lonlat(at)
	var kind: String = RideSurface.WATERS[int(there[3])]
	return {"w": great_lake(ll.x, ll.y) if kind == "g" else "s" if kind == "r" and _narrow(world, at) else kind, "ft": maxf(_deep(world, at, there[0]) / FOOT, 0.5),
		"lon": ll.x, "lat": ll.y, "north": at.y > NORTH, "up": upper(ll.x, ll.y)}


## Is there land near on both sides?
static func _narrow(world: WorldStreamer, at: Vector2) -> bool:
	for k in 6:
		var d := Vector2.from_angle(PI * k / 6.0) * BROOK
		if world.water_at(at + d).is_empty() and world.water_at(at - d).is_empty():
			return true
	return false


## Which of the Great Lakes, by where one is. (C: Lake St. Clair with the rivers above and below it.)
static func great_lake(lon: float, lat: float) -> String:
	if lat > 46.25 and lon < -84.35:
		return "S"
	if lon < -84.73:
		return "M"
	return "E" if lat < 42.07 else "C" if lat < 42.99 else "H"


static func upper(lon: float, lat: float) -> bool:
	return lat > 45.86 or (lon < -86.4 and lat > 45.0)


## How common a kind is there, 0 for not at all.
static func common(sp: String, p: Dictionary) -> float:
	var r := row(sp)
	var many := 0.0
	for part: String in String(r[5]).split(" "):
		if part[0] == p.w:
			many = float(part.substr(1))
	if many <= 0.0 or (r[13] == "up" and not p.up):
		return 0.0
	if r[13] == "north" and not p.north and not p.w in ["S", "H", "M"]:
		many *= 0.12
	elif r[13] == "south" and p.north:
		many *= 0.04
	return many


## How much they like it that deep, 0 to 1.
static func at_home(sp: String, feet: float) -> float:
	var r := row(sp)
	if feet < float(r[6]):
		return exp(-(float(r[6]) - feet) / (float(r[6]) * 0.35 + 1.5))
	return exp(-(feet - float(r[7])) / (float(r[7]) * 0.7 + 6.0)) if feet > float(r[7]) else 1.0


## How much they want this bait, 0 to 1. bait: a letter, see FishList.
static func wants(sp: String, bait: String) -> float:
	var at := String(row(sp)[8]).find(bait)
	if at < 0:
		return 0.0
	return maxf(1.0 - 0.13 * at, 0.35)


## Everybody who could bite: {species: how likely}. heavy: the hook and the line are for big fish.
static func around(p: Dictionary, bait: String, heavy := false) -> Dictionary:
	var out := {}
	for sp: String in FishList.ALL:
		var x := common(sp, p)
		if x <= 0.0:
			continue
		x *= at_home(sp, p.ft) * wants(sp, bait)
		if float(row(sp)[2]) <= TINY:
			x *= 0.05 if heavy else 0.22
		if x > 0.001:
			out[sp] = x
	return out


## Those nobody believes in that could be there.
static func legends(p: Dictionary, bait := "") -> Array:
	var out := []
	for sp: String in FishList.LEGENDS:
		if bait != "" and wants(sp, bait) <= 0.0:
			continue
		for e: Array in row(sp)[5]:
			if String(e[0]).contains(p.w) and p.lon >= e[1] and p.lon <= e[2] and p.lat >= e[3] and p.lat <= e[4]:
				out.append(sp)
				break
	return out


## Who bites: a species, or "" if nobody there wants that. rare: how much likelier than usual the made up ones are.
static func who(p: Dictionary, bait: String, rng: RandomNumberGenerator, heavy := false, rare := 1.0) -> String:
	var strange := legends(p, bait)
	if not strange.is_empty() and rng.randf() < LEGEND * rare:
		return strange[rng.randi() % strange.size()]
	var all := around(p, bait, heavy)
	var sum := 0.0
	for sp: String in all:
		sum += all[sp]
	var x := rng.randf() * sum
	for sp: String in all:
		x -= all[sp]
		if x <= 0.0:
			return sp
	return ""


## Seconds until somebody bites, on average. eager: how good the bait and the angler are, 1 as usual.
static func patience(p: Dictionary, bait: String, eager := 1.0, heavy := false) -> float:
	var sum := 0.0
	var all := around(p, bait, heavy)
	for sp: String in all:
		sum += all[sp]
	return minf(9.0 + 900.0 / (sum + 8.0), 90.0) / maxf(eager, 0.2) if sum > 0.01 else INF


# ------------------------------------------------------------------ as an item

static func is_a(it: Dictionary) -> bool:
	return it.get("id", "") in [ID, CUT] and it.has("sp")


static func whole(it: Dictionary) -> bool:
	return it.get("id", "") == ID and it.has("sp")


static func title(it: Dictionary) -> String:
	return name_of(it.sp) + (" fillet" if it.id == CUT else "")


## "Fried fish": "Fried walleye".
static func dish(it: Dictionary, called: String) -> String:
	var n := name_of(it.sp)
	return called.replace("fish", n if legend(it.sp) else n.to_lower())


## "18.4 in, 3.2 lb"
static func size_of(it: Dictionary) -> String:
	return "%s in, %s" % [String.num(float(it.in), 1).trim_suffix(".0"), weigh(it.lb)]


static func weigh(lb: float) -> String:
	return "%.1f oz" % (lb * 16.0) if lb < 0.1 else "%d oz" % roundi(lb * 16.0) if lb < 0.95 else "%.1f lb" % lb


## As Foods.of(): [grams one can eat, calories in 100 grams, portions, days it keeps, kind].
static func food(it: Dictionary) -> Array:
	var grams := float(it.lb) * Foods.GRAMS * (1.0 if it.id == CUT else MEAT)
	return [maxf(grams, 0.5), RICH.get(shape(it.sp), LEAN), clampi(roundi(grams / 180.0), 1, 60), 2, "r"]


static func too_long(it: Dictionary) -> bool:
	return whole(it) and float(it.in) > WHOLE


## Is it worth cutting fillets from?
static func cuts(it: Dictionary) -> bool:
	return whole(it) and not it.has("cooked") and not it.has("left") and float(it.in) >= 7.0


static func cut_secs(it: Dictionary) -> float:
	return 4.0 + 0.35 * minf(float(it.lb), 40.0)


## The fillets of a fish.
static func fillets(it: Dictionary) -> Array:
	var lb := float(it.lb) * MEAT
	var n := clampi(ceili(lb / PIECE), 2, PIECES)
	var out := []
	for _k in n:
		var f := {"id": CUT, "sp": it.sp, "lb": maxf(snappedf(lb / n, 0.01), 0.01), "q": it.q, "born": it.get("born", 0.0)}
		if it.has("spoiled"):
			f["spoiled"] = it.spoiled
		out.append(f)
	return out


## A small fish is bait.
static func is_bait(it: Dictionary) -> bool:
	return whole(it) and not it.has("cooked") and float(it.in) <= MINNOW


## A line for the lists.
static func about(it: Dictionary) -> String:
	var out := ""
	if whole(it):
		out = "%s.  " % size_of(it)
		if legend(it.sp):
			out += "%s  " % row(it.sp)[13]
		elif record(it.sp) > 0.0:
			out += "The Michigan record is %s.  " % weigh(record(it.sp))
		if is_bait(it):
			out += "Small enough for bait.  "
	return out
