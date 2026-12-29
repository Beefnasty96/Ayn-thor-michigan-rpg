class_name Mood
extends RefCounted
## How somebody feels: boredom and sadness, 0 to 100. Both grow by themselves. Boredom comes from standing about and goes with
## anything that is fun; sadness comes slowly, sooner to those who are bored, hungry or hurt. A bored survivor learns less,
## a sad one is slow and weak. Reading (Books, BookReader), cooking, a good meal, fighting and sleep help.
## Survivor calls pass_time(); Abilities, Stamina and Skills ask what it does.

const BORES := 100.0 / 7200.0        ## a second of doing nothing: two hours until it can't get worse
const SADDENS := 100.0 / 21600.0     ## six hours, if nothing makes it faster
const START := 8.0
## Times BORES, for what somebody does.
const IDLE := 1.0
const ACTIVE := 0.35                 ## on their feet outside, riding, digging
const BUSY := 0.0                    ## with a book, or in a fight
const SLEEP_BORED := -3.0 / 3600.0   ## asleep, a second
const SLEEP_SAD := -1.5 / 3600.0
const BOREDOM := [[25.0, "A little bored"], [45.0, "Bored"], [65.0, "Very bored"], [85.0, "Bored to tears"]]
const SADNESS := [[25.0, "A little sad"], [45.0, "Sad"], [65.0, "Very sad"], [85.0, "Miserable"]]
## Boredom -> how much of what they practice sticks.
const KEEN := [[45.0, 1.0], [65.0, 0.88], [100.0, 0.70]]
## Sadness -> how fast the hands are, how strong the arms, how soon breath comes back.
const SPRY := [[45.0, 1.0], [65.0, 0.90], [100.0, 0.75]]
const MIGHT := [[65.0, 1.0], [100.0, 0.90]]
const BREATH := [[45.0, 1.0], [100.0, 0.80]]
## The second and the third time a book is not what it was.
const AGAIN := [1.0, 0.40, 0.15]
## Cooking: [boredom, sadness] less for a dish that turns out well. The same dish again within the hour does less each time.
const COOKED := [10.0, 5.0]
const BURNT := 3.0
## Each thing to nibble: sadness less for 200 calories, or for a drink.
const TREATS := {"candy_bar": 3.0, "cookies": 3.0, "ice_cream": 4.0, "ice_cream_bar": 4.0, "donut": 3.0, "muffin": 2.5, "pie": 3.5, "cream_pie": 3.5, "cake": 3.5, "chips": 2.0, "popcorn_bag": 2.0, "soda_can": 1.5,
	"soda_bottle": 1.5, "energy_drink": 1.5, "beer_bottle": 2.5, "wine": 3.0, "whipped_cream": 2.0, "honey": 1.5, "coffee": 1.5}
const HOT_MEAL := [1.5, 3.0]         ## [boredom, sadness] less for 200 calories of something cooked
const ROTTEN := 4.0                  ## more sadness for a bite of it
const TIRES := 3600.0                ## seconds until the same thing is as good as new

var boredom := START
var sadness := START
var endless := false                 ## nothing changes (other automated tests)
var read := {}                       ## id of a book -> how often they finished it
var at := {}                         ## id of a book -> how far they are in it, 0 to 1
var worse := 1.0                     ## what else makes them sad: hunger and wounds, see Survivor
var _had := {}                       ## dish or treat -> how often lately


func begin() -> void:
	boredom = START
	sadness = START
	read = {}
	at = {}
	worse = 1.0
	_had = {}


## less: how many points of each go away (or come, below 0).
func cheer(bored: float, sad: float) -> void:
	if endless:
		return
	boredom = clampf(boredom - bored, 0.0, 100.0)
	sadness = clampf(sadness - sad, 0.0, 100.0)


## how: IDLE, ACTIVE or BUSY.
func pass_time(seconds: float, how := IDLE) -> void:
	if endless:
		return
	boredom = minf(boredom + BORES * how * seconds, 100.0)
	sadness = minf(sadness + SADDENS * gloom() * seconds, 100.0)
	_forget(seconds)


func sleep(seconds: float) -> void:
	cheer(-SLEEP_BORED * seconds, -SLEEP_SAD * seconds)
	_forget(seconds)


## How much faster than by itself sadness comes now, 1 to 3.
func gloom() -> float:
	return minf(1.0 + 1.5 * clampf((boredom - 25.0) / 60.0, 0.0, 1.0) + worse - 1.0, 3.0)


func _forget(seconds: float) -> void:
	for what: String in _had.keys():
		_had[what] -= seconds / TIRES
		if _had[what] <= 0.0:
			_had.erase(what)


## How good something still is that they may have had before, 1 to 0.2, and remembers it.
func _fresh(what: String, much := 1.0) -> float:
	var f := maxf(1.0 - 0.25 * float(_had.get(what, 0.0)), 0.2)
	_had[what] = float(_had.get(what, 0.0)) + much
	return f


# ------------------------------------------------------------------ what helps

func cooked(dish: String) -> void:
	var f := _fresh("cook " + dish)
	cheer(COOKED[0] * f, COOKED[1] * f)


func burnt() -> void:
	cheer(0.0, -BURNT)


## A bite or a gulp. bad: see Foods.bite().
func ate(it: Dictionary, kcal: float, bad: float) -> void:
	if bad >= 0.5:
		cheer(0.0, -ROTTEN)
		return
	var much := clampf(kcal / 200.0, 0.0, 3.0)
	if it.has("cooked") and not it.has("burnt"):
		var f := _fresh("eat " + String(it.id), much * 0.5)
		cheer(HOT_MEAL[0] * much * f, HOT_MEAL[1] * much * f)
	elif TREATS.has(it.id):
		much = maxf(much, 0.5)
		cheer(0.0, float(TREATS[it.id]) * much * _fresh("eat " + String(it.id), much * 0.5))


## Reads on, `share` of the whole book. True when that was the end of it.
func reads(id: String, share: float) -> bool:
	var from: float = at.get(id, 0.0)
	share = clampf(share, 0.0, 1.0 - from)
	var e := effect(id)
	cheer(e[0] * share, e[1] * share)
	at[id] = from + share
	if from + share < 1.0 - 0.00001:
		return false
	at.erase(id)
	read[id] = int(read.get(id, 0)) + 1
	return true


## [boredom, sadness] less from reading this now, from the first to the last page.
func effect(id: String) -> Array:
	var e := Books.effect(id)
	var f: float = AGAIN[mini(int(read.get(id, 0)), AGAIN.size() - 1)]
	return [e[0] * f, e[1] * f]


# ------------------------------------------------------------------ what it does

func bored() -> int:
	return _step(boredom, BOREDOM)


func sad() -> int:
	return _step(sadness, SADNESS)


static func _step(x: float, steps: Array) -> int:
	return steps.filter(func(s): return x >= float(s[0])).size()


## Factor for what practice teaches.
func keen() -> float:
	return Abilities.along(KEEN, boredom)


## Factor for how fast somebody reloads, bandages, digs.
func spry() -> float:
	return Abilities.along(SPRY, sadness)


func might() -> float:
	return Abilities.along(MIGHT, sadness)


func breath() -> float:
	return Abilities.along(BREATH, sadness)


func say_bored() -> String:
	return BOREDOM[bored() - 1][1] if bored() > 0 else "Not bored"


func say_sad() -> String:
	return SADNESS[sad() - 1][1] if sad() > 0 else "Cheerful" if sadness < 5.0 else "In good spirits"


# ------------------------------------------------------------------ on the disk

func save() -> Dictionary:
	return {"boredom": boredom, "sadness": sadness, "read": read, "at": at, "had": _had}


func restore(from: Dictionary) -> void:
	begin()
	boredom = clampf(float(from.get("boredom", START)), 0.0, 100.0)
	sadness = clampf(float(from.get("sadness", START)), 0.0, 100.0)
	for what: Array in [["read", read], ["at", at], ["had", _had]]:
		if from.get(what[0]) is Dictionary:
			(what[1] as Dictionary).merge(from[what[0]])
