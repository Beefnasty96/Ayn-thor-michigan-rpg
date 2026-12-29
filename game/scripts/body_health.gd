class_name BodyHealth
extends RefCounted
## The player's body as in Project Zomboid: 17 parts, each with its own health, its own wounds and its own bandage,
## treated one by one. How the player is as a whole follows from the parts, the blood lost and illness.
## The state and the rules are here. Survivor lets time pass and takes the blows, Abilities works out what an injury
## keeps the player from doing, HealthPage shows it all.
## Times are minutes of play. They are the healing times of Project Zomboid, which counts them in its own days.

signal hurt_now(part: String, kind: String, much: float)
signal healed(part: String, kind: String)
signal infected_now(part: String)    ## germs got into a wound
signal threw_up
signal died(cause: String)
signal changed                       ## something to draw anew: a wound, a bandage

## How much of its damage each part passes on to the whole, and whether a splint fits. (Project Zomboid's shares.)
const PARTS := {
	"head": {"name": "Head", "share": 0.60, "deadly": true},
	"neck": {"name": "Neck", "share": 0.70, "deadly": true, "bleeds": 5.0},
	"chest": {"name": "Chest", "share": 0.40},
	"belly": {"name": "Belly", "share": 0.40},
	"groin": {"name": "Groin", "share": 0.40},
	"upper_arm_l": {"name": "Left upper arm", "share": 0.30, "splint": true},
	"upper_arm_r": {"name": "Right upper arm", "share": 0.30, "splint": true},
	"forearm_l": {"name": "Left forearm", "share": 0.20, "splint": true},
	"forearm_r": {"name": "Right forearm", "share": 0.20, "splint": true},
	"hand_l": {"name": "Left hand", "share": 0.10, "splint": true},
	"hand_r": {"name": "Right hand", "share": 0.10, "splint": true},
	"thigh_l": {"name": "Left thigh", "share": 0.30, "splint": true},
	"thigh_r": {"name": "Right thigh", "share": 0.30, "splint": true},
	"lower_leg_l": {"name": "Left lower leg", "share": 0.20, "splint": true},
	"lower_leg_r": {"name": "Right lower leg", "share": 0.20, "splint": true},
	"foot_l": {"name": "Left foot", "share": 0.20, "splint": true},
	"foot_r": {"name": "Right foot", "share": 0.20, "splint": true},
}

## time: minutes to heal, from and to, if it is cared for. harm: what it takes from its part. holds: so much of that
## doesn't come back before it has healed. bleeds: percent of all blood a minute, and clots: how fast that ends by
## itself. pain: of 100. stops: how much the part can be used less. open: germs can get in. order: worst first.
const KINDS := {
	"bullet": {"name": "Bullet wound", "time": [17.0, 23.0], "harm": 45.0, "holds": 30.0, "bleeds": 10.0, "clots": 0.0, "pain": 42.0, "stops": 0.40, "open": true, "order": 0},
	"deep": {"name": "Deep wound", "time": [15.0, 20.0], "harm": 35.0, "holds": 26.0, "bleeds": 9.0, "clots": 0.0, "pain": 36.0, "stops": 0.30, "open": true, "order": 1},
	"glass": {"name": "Glass in the wound", "time": [15.0, 20.0], "harm": 22.0, "holds": 18.0, "bleeds": 6.0, "clots": 0.05, "pain": 30.0, "stops": 0.30, "open": true, "order": 2},
	"bite": {"name": "Bite", "time": [50.0, 80.0], "harm": 28.0, "holds": 22.0, "bleeds": 7.0, "clots": 0.15, "pain": 32.0, "stops": 0.25, "open": true, "order": 3},
	"cut": {"name": "Laceration", "time": [10.0, 20.0], "harm": 17.0, "holds": 12.0, "bleeds": 4.0, "clots": 0.5, "pain": 18.0, "stops": 0.13, "open": true, "order": 4},
	"burn": {"name": "Burn", "time": [50.0, 100.0], "harm": 28.0, "holds": 22.0, "bleeds": 0.0, "clots": 0.0, "pain": 38.0, "stops": 0.25, "open": true, "order": 5},
	"fracture": {"name": "Broken bone", "time": [50.0, 80.0], "harm": 35.0, "holds": 30.0, "bleeds": 0.0, "clots": 0.0, "pain": 46.0, "stops": 0.62, "open": false, "order": 6},
	"scratch": {"name": "Scratch", "time": [7.0, 15.0], "harm": 8.0, "holds": 5.0, "bleeds": 1.2, "clots": 1.0, "pain": 8.0, "stops": 0.04, "open": true, "order": 7},
	"bruise": {"name": "Bruise", "time": [4.0, 8.0], "harm": 14.0, "holds": 0.0, "bleeds": 0.0, "clots": 0.0, "pain": 12.0, "stops": 0.10, "open": false, "order": 8},
}
## How dirty a wound is when it is made, 0 to 1. Only what is dirty gets infected.
const DIRT := {"bite": 1.0, "scratch": 0.8, "cut": 0.8, "deep": 0.8, "bullet": 0.7, "glass": 0.7, "burn": 0.5}
## Chance that the illness gets in through what a zombie did, percent.
const TURNS := {"scratch": 7.0, "cut": 25.0, "bite": 100.0}
const TURNING := [120.0, 180.0]      ## minutes from the bite to the end: two to three days there
const STATES := [[99.5, "OK"], [90.0, "Slightly hurt"], [80.0, "Lightly injured"], [70.0, "Injured"], [60.0, "Moderately injured"], [50.0, "Badly injured"],
	[40.0, "Very badly injured"], [20.0, "Critical"], [10.0, "Highly critical"], [0.0, "Dying"]]

const COMES_BACK := 5.0              ## what a part gets back a minute, up to what its wounds allow
const BLOOD_BACK := 1.5              ## and blood, once nothing bleeds
const GERMS := 0.07                  ## chance a minute that a wound that is all dirty gets infected
const SOILS := 0.05                  ## how much dirtier an open wound gets a minute without a bandage ...
const SOILS_DIRTY := 0.15            ## ... and under a dirty one. Under a clean one it stays as it is.
const SPREADS := 0.07                ## how fast an infection gets worse a minute (all the way is 1), ...
const SPREADS_BANDAGED := 0.04       ## ... with a clean bandage ...
const FIGHTS_CLEAN := 0.07           ## ... and how much of it goes away while the disinfectant works, ...
const FIGHTS_PILLS := 0.12           ## ... and with antibiotics
const IN_BLOOD := 0.6                ## an infection worse than this gets into the blood
const BLOOD_TAKES := 45.0            ## health that blood poisoning takes at its worst
const FOOD_WAITS := 3.0              ## minutes until spoiled food is felt
const FOOD_TAKES := 40.0             ## health that one all rotten meal takes
const BANDAGE_LASTS := 8.0           ## minutes until it is dirty, without any first aid skill
const SAFE := 10.0                   ## minutes that disinfecting keeps dirt and germs away
## How sore a muscle is, 0 to 100, when each step begins.
const STRAINS := [[8.0, "Minor muscle strain"], [25.0, "Muscle strain"], [50.0, "Severe muscle strain"], [75.0, "Extreme muscle strain"]]
const STRAIN_TAKES := 0.45           ## how much of what a part can do is gone at the worst
const STRAIN_HURTS := 42.0           ## and how much it hurts
const RESTS := 6.0                   ## what goes away a minute in somebody who doesn't fight ...
const RESTS_FIGHTING := 1.5          ## ... and in the half minute after they did
const SEEPS := 0.3                   ## less blood than this a minute isn't worth a word, and stays in the body
const PILLS := 8.0                   ## minutes painkillers work
const PILLS_TAKE := 40.0             ## and how much pain they take away
const SLEEPY := 30.0                  ## minutes in which a sleeping pill lets somebody fall asleep
const RINSED := 0.35                  ## how dirty a wound still is after it was rinsed with water


class Wound:
	var kind := "scratch"
	var whole := 10.0                    ## minutes it took to heal at first ...
	var left := 10.0                     ## ... and still takes
	var size := 1.0                      ## against the usual one of its kind
	var bleeding := 0.0                  ## percent of all blood a minute, before any bandage
	var lodged := false                  ## a bullet or glass is still in there
	var stitched := false
	var splinted := false
	var brace := 1.0                     ## how much faster it heals with this splint or these stitches: 1 for mid grade ones
	var safe := 0.0                      ## minutes in which no germs get in
	var dirt := 0.0                      ## how dirty it is, 0 to 1
	var germs := 0.0                     ## how infected it is, 0 to 1
	var sore := 0.0                      ## pain from being treated, wears off

	func open_part() -> float:
		return clampf(left / maxf(whole, 0.01), 0.0, 1.0)

	func needs_cleaning() -> bool:
		return safe <= 0.0 and (dirt > 0.1 or germs > 0.0)

	func needs_stitches() -> bool:
		return kind in ["deep", "bullet", "glass"] and not stitched

	## A laceration heals without, but sooner with.
	func can_be_stitched() -> bool:
		return not lodged and (needs_stitches() or (kind == "cut" and not stitched and open_part() > 0.25))


class Part:
	var id := ""
	var left := 100.0                    ## its health
	var wounds: Array[Wound] = []
	var bandaged := false
	var clean := 0.0                     ## minutes until the bandage is dirty
	var strain := 0.0                    ## how sore its muscles are, 0 to 100

	func wound(kind: String) -> Wound:
		for w in wounds:
			if w.kind == kind:
				return w
		return null

	func dirty() -> bool:
		return bandaged and clean <= 0.0


var parts := {}                      ## id -> Part, in the order of PARTS
var lost := 0.0                      ## percent of the blood
var pills := 0.0                     ## minutes painkillers still work
var antibiotics := 0.0
var drowsy := 0.0                    ## minutes a sleeping pill still makes them sleepy
var ill := -1.0                      ## how far the zombies' illness has got, 0 to 1, or -1
var turning := 150.0                 ## minutes it takes in all
var blood := 0.0                     ## how far an infected wound has poisoned the blood, 0 to 1
var gut := 0.0                       ## how sick spoiled food has made them: 1 is one rotten meal
var eaten := 0.0                     ## what of it is still to come ...
var eaten_in := 0.0                  ## ... and in how many minutes
var starving := 0.0                  ## health that hunger takes, and how much slower wounds heal for it (Nourishment)
var heals := 1.0
var dead := false
var cause := ""                      ## of death
var safe := false                    ## nothing can hurt them (other automated tests)
var _fought := 0.0                   ## minutes in which sore muscles don't rest yet
var skill := 0                       ## first aid, 0 to 10
var needle := true                   ## there is something to stitch with (Survivor looks)
var came_off := Stars.MID            ## how good the splint was that they took off last
var filth := {}                      ## part -> how dirty the clothes over it are, 0 to 1 (Survivor)
var _last := ""                      ## what hurt them last, for the cause
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	begin()


## A whole body, as a new survivor has.
func begin() -> void:
	parts.clear()
	for id: String in PARTS:
		var p := Part.new()
		p.id = id
		parts[id] = p
	lost = 0.0
	pills = 0.0
	antibiotics = 0.0
	drowsy = 0.0
	ill = -1.0
	blood = 0.0
	gut = 0.0
	eaten = 0.0
	eaten_in = 0.0
	dead = false
	cause = ""
	starving = 0.0
	heals = 1.0
	_last = ""
	_fought = 0.0
	filth = {}
	changed.emit()


## The part a bone of the models belongs to.
static func part_of_bone(bone: String) -> String:
	var side := bone.right(2) if bone.ends_with("_l") or bone.ends_with("_r") else ""
	match bone.get_slice("_", 0):
		"head": return "head"
		"neck": return "neck"
		"clavicle": return "chest"
		"spine": return "belly" if bone == "spine_01" else "chest"
		"pelvis", "Root": return "groin"
		"upperarm": return "upper_arm" + side
		"lowerarm": return "forearm" + side
		"thigh": return "thigh" + side
		"calf": return "lower_leg" + side
		"foot", "ball": return "foot" + side
	return "hand" + (side if side != "" else "_r")


func use_seed(seed_: int) -> void:
	_rng.seed = seed_


# ------------------------------------------------------------------ how they are

## The player as a whole, 0 (dead) to 100.
func health() -> float:
	if dead:
		return 0.0
	var h := 100.0 - lost - fever() * 100.0 - blood * BLOOD_TAKES - gut * FOOD_TAKES - starving
	for id: String in parts:
		h -= (100.0 - parts[id].left) * float(PARTS[id].share)
	return clampf(h, 0.0, 100.0)


static func state_of(h: float) -> String:
	for s: Array in STATES:
		if h >= float(s[0]):
			return s[1]
	return "Dying"


static func part_state(left: float) -> String:
	return "Unhurt" if left > 99.5 else "Slight damage" if left > 80.0 else "Damaged" if left > 55.0 else "Badly damaged" if left > 25.0 else "Ruined"


## All that hurts together, 0 to 100, after painkillers.
func pain() -> float:
	var calm := 1.0
	for id: String in parts:
		calm *= 1.0 - pain_of(id) / 100.0
	return clampf(100.0 * (1.0 - calm) - (PILLS_TAKE if pills > 0.0 else 0.0), 0.0, 100.0)


func pain_of(id: String) -> float:
	var p: Part = parts[id]
	var calm := 1.0
	for w in p.wounds:
		var much: float = KINDS[w.kind].pain * w.size * (0.25 + 0.75 * w.open_part())
		much *= (1.0 + w.germs) * (0.75 if p.bandaged else 1.0) * (0.55 if w.splinted else 1.0) * (1.25 if w.lodged else 1.0)
		calm *= 1.0 - clampf(much + w.sore, 0.0, 95.0) / 100.0
	calm *= 1.0 - STRAIN_HURTS * clampf((p.strain - STRAINS[0][0]) / (100.0 - STRAINS[0][0]), 0.0, 1.0) / 100.0
	return 100.0 * (1.0 - calm)


## Percent of the blood lost a minute, now.
func bleeding() -> float:
	var sum := 0.0
	for id: String in parts:
		sum += bleeding_of(id)
	return sum


func bleeding_of(id: String) -> float:
	var p: Part = parts[id]
	var sum := 0.0
	for w in p.wounds:
		if w.bleeding > 0.0:
			sum += w.bleeding * (0.1 if w.stitched else 1.0)
	return sum * float(PARTS[id].get("bleeds", 1.0)) * (0.15 if p.dirty() else 0.03 if p.bandaged else 1.0)


## How much of what the part normally does it can do, 0 to 1. A bandage and a splint help.
func use_of(id: String) -> float:
	var p: Part = parts[id]
	var use := 1.0
	for w in p.wounds:
		var less: float = KINDS[w.kind].stops * minf(w.size, 1.4) * (0.35 + 0.65 * w.open_part())
		if w.splinted:
			less *= 0.70 - 0.035 * skill
		elif p.bandaged:
			less *= 0.75
		use *= 1.0 - clampf(less, 0.0, 0.85)
	use *= 1.0 - STRAIN_TAKES * clampf((p.strain - STRAINS[0][0]) / (100.0 - STRAINS[0][0]), 0.0, 1.0)
	return clampf(use, 0.12, 1.0)


## The worst strain of any muscle, 0 to 100.
func strain() -> float:
	return parts.values().reduce(func(most, p): return maxf(most, p.strain), 0.0)


## Hard work for the muscles of a part. It takes no health, but it hurts, and makes the part weaker until it has rested.
func tire(id: String, much: float) -> void:
	if dead or safe or much <= 0.0 or not parts.has(id):
		return
	var p: Part = parts[id]
	var was := _step(p.strain, STRAINS.map(func(s): return s[0]))
	p.strain = minf(p.strain + much, 100.0)
	_fought = 0.5
	if _step(p.strain, STRAINS.map(func(s): return s[0])) != was:
		changed.emit()


func arm(side: String) -> float:
	return use_of("upper_arm_" + side) * use_of("forearm_" + side) * use_of("hand_" + side)


func leg(side: String) -> float:
	return use_of("thigh_" + side) * use_of("lower_leg_" + side) * use_of("foot_" + side)


func has(kind: String, among: Array = PARTS.keys()) -> bool:
	return among.any(func(id): return parts[id].wound(kind) != null)


func infected() -> bool:
	return parts.values().any(func(p): return p.wounds.any(func(w): return w.germs > 0.0))


## How bad the illness of the zombies already is, 0 to 1: nothing at first, then it takes all health.
func fever() -> float:
	return 0.0 if ill < 0.0 else smoothstep(0.70, 1.0, ill)


## 0 well, 1 queasy, 2 nauseous, 3 sick, 4 fever: from whatever is worst, and nobody tells the player which.
func sickness() -> int:
	return maxi(_step(ill, [0.25, 0.45, 0.65, 0.82]), maxi(_step(blood, [0.12, 0.35, 0.60, 0.85]), _step(gut, [0.10, 0.30, 0.60, 1.30])))


static func _step(x: float, steps: Array) -> int:
	return steps.filter(func(s): return x >= float(s)).size()


## How wounds are cared for: 0 fine, 1 one is dirty, 2 infected, 3 badly infected, 4 it is in the blood.
func soiled() -> int:
	if blood > 0.12:
		return 4
	var worst := 0
	for p: Part in parts.values():
		for w in p.wounds:
			worst = maxi(worst, 3 if w.germs > 0.5 else 2 if w.germs > 0.0 else 1 if w.dirt > 0.3 and w.safe <= 0.0 else 0)
	return worst


## The hurt ones, first what needs help most.
func hurt_parts() -> Array:
	var out := parts.values().filter(func(p): return not p.wounds.is_empty() or p.bandaged or p.left < 99.5 or p.strain >= float(STRAINS[0][0]))
	var worst := func(p: Part) -> float:
		return bleeding_of(p.id) * 100.0 + (60.0 if not todo(p.id).is_empty() else 0.0) + (100.0 - p.left) + p.strain * 0.3
	out.sort_custom(func(a, b): return worst.call(a) > worst.call(b))
	return out


# ------------------------------------------------------------------ getting hurt

## Hurts one part. `much` is what it takes from the part's 100 (0: what is usual for this kind).
func hurt(id: String, much := 0.0, kind := "bruise", by := "") -> void:
	if dead or safe or not PARTS.has(id) or not KINDS.has(kind):
		return
	var k: Dictionary = KINDS[kind]
	if much <= 0.0:
		much = float(k.harm) * _rng.randf_range(0.8, 1.25)
	var p: Part = parts[id]
	var size := clampf(much / float(k.harm), 0.4, 2.2)
	var w := p.wound(kind)
	if w == null:
		w = Wound.new()
		w.kind = kind
		w.size = size
		w.whole = _rng.randf_range(k.time[0], k.time[1]) * (0.5 + 0.5 * size)
		w.left = w.whole
		p.wounds.append(w)
		p.wounds.sort_custom(func(a, b): return KINDS[a.kind].order < KINDS[b.kind].order)
	else:
		# The same again: it gets larger, and starts over.
		w.size = clampf(sqrt(w.size * w.size + size * size), 0.4, 2.5)
		w.left = minf(w.whole, w.left + w.whole * 0.5)
		w.stitched = false
	w.bleeding = maxf(w.bleeding, float(k.bleeds) * size) + minf(w.bleeding, float(k.bleeds) * size) * 0.5
	w.lodged = w.lodged or kind in ["glass", "bullet"]
	w.dirt = maxf(w.dirt, float(DIRT.get(kind, 0.0)))
	w.safe = 0.0
	if float(k.bleeds) > 0.0 and p.bandaged:
		p.clean = 0.0                    # torn and soaked
	# What a part can't take any more, the rest of the body does.
	var rest := maxf(much - p.left, 0.0)
	p.left = maxf(p.left - much, 0.0)
	lost += rest * float(PARTS[id].share) * 0.6
	_last = by if by != "" else {"fracture": "a broken bone", "bullet": "a bullet", "burn": "burns", "bite": "a bite"}.get(kind, "your injuries")
	hurt_now.emit(id, kind, much)
	changed.emit()
	_see_if_dead()


## What a zombie did went into the blood. True if that made them ill, which nobody notices for a while.
func catch_illness(kind: String) -> bool:
	if ill >= 0.0 or safe or _rng.randf() * 100.0 >= float(TURNS.get(kind, 0.0)):
		return false
	ill = 0.0
	turning = _rng.randf_range(TURNING[0], TURNING[1])
	return true


## Eating what isn't good any more. `how`: 0 fresh, 0.5 raw meat or a little off, 1 rotten. It takes a while to be felt.
## One rotten meal makes somebody sick for a quarter of an hour; three of them can kill.
func eat_spoiled(how: float) -> void:
	if dead or safe or how <= 0.2:
		return
	if eaten <= 0.0 and gut <= 0.0:
		eaten_in = FOOD_WAITS
	eaten += clampf(how, 0.0, 1.0) * _rng.randf_range(0.8, 1.0)


## Landing after a fall from so many meters. Up to 2 m does nothing, 6 m (two floors) can break both legs, and hardly
## anybody gets up again after 8.
func fall(meters: float) -> void:
	if meters < 2.0 or dead or safe:
		return
	var by := "a fall from %d ft" % roundi(meters * 3.281)
	var hard := (meters - 2.0) / 9.0                   # 1 at 11 m
	for side: String in ["l", "r"]:
		var share := _rng.randf_range(0.7, 1.3)
		hurt("foot_" + side, (6.0 + 45.0 * hard) * share, "bruise", by)
		hurt("lower_leg_" + side, (5.0 + 55.0 * hard) * share, "bruise", by)
		if meters > 4.5:
			hurt("thigh_" + side, 45.0 * hard * share, "bruise", by)
		if _rng.randf() < smoothstep(2.4, 6.5, meters) * 0.85:
			hurt(["lower_leg_", "lower_leg_", "foot_", "thigh_"][_rng.randi() % 4] + side, 0.0, "fracture", by)
	if meters > 5.5:
		for id: String in ["belly", "chest", "groin"]:
			hurt(id, 60.0 * hard * hard * _rng.randf_range(0.7, 1.3), "bruise", by)
		hurt("head", 60.0 * hard * hard * hard * _rng.randf_range(0.6, 1.4), "bruise", by)
		if _rng.randf() < hard * 0.6:
			hurt("chest", 0.0, "fracture", by)


## A vehicle stopped or turned so many meters per second within a moment. 6 m/s (13 mph) does nothing much.
func crash(change: float, belted := false, by := "a crash") -> void:
	var hard := (change - 6.0) / 21.0 * (0.55 if belted else 1.0)      # 1 at 60 mph into a wall
	if hard <= 0.0 or dead or safe:
		return
	var where := ["chest", "head", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "belly", "lower_leg_l", "lower_leg_r", "hand_l", "hand_r", "upper_arm_l", "upper_arm_r"]
	var hits := 2 + int(hard * 6.0 + _rng.randf())
	for n in hits:
		var id: String = where[mini(int(absf(_rng.randfn(0.0, 0.38)) * where.size()), where.size() - 1)]
		var much := (9.0 + 38.0 * hard) * _rng.randf_range(0.5, 1.4) * (0.65 if id == "head" else 1.0)
		var roll := _rng.randf()
		hurt(id, much, "bruise" if roll > 0.35 or much < 14.0 else "cut", by)
		if _rng.randf() < hard * 0.45 and id != "head":
			hurt(id, 0.0, "fracture", by)


# ------------------------------------------------------------------ treating it

## What can be done for a part now: [[id, text], ...], in the order it should be done: take out what is in there, clean it,
## stitch it, and put a clean bandage on. Under a bandage nothing can be done. What the player has for it is up to Medicine.options().
## Stitches take a needle and thread (Sewing.for_wound()): without them a wound that needs some can still be cleaned and bandaged.
func treatments(id: String) -> Array:
	var p: Part = parts[id]
	var out := []
	var open := p.wounds.filter(func(w): return KINDS[w.kind].open)
	var below := p.wounds.any(func(w): return w.lodged or (needle and w.needs_stitches()))
	if p.bandaged:
		if below:
			out.append(["unwrap", "Take off the bandage"])
		if not open.is_empty():
			out.append(["redo", "Clean it and put on a new bandage"])
		if not below:
			out.append(["unwrap", "Take off the bandage"])
	elif not open.is_empty():
		for w: Wound in open:
			if w.lodged:
				out.append(["pull", "Take out the bullet" if w.kind == "bullet" else "Take out the glass"])
				break
		if open.any(func(w): return w.safe < SAFE * 0.5):
			out.append(["clean", "Clean and disinfect"])
		# (Without a needle only what can't do without is mentioned, after what can be done.)
		var must := open.any(func(w): return w.needs_stitches() and not w.lodged)
		if needle and open.any(func(w): return w.can_be_stitched()):
			out.append(["stitch", "Stitch the wound" if must else "Stitch the laceration"])
		out.append(["bandage", "Put on a clean bandage"])
		if must and not needle:
			out.append(["stitch", "Stitch the wound"])
	for w in p.wounds:
		if w.kind == "fracture" and PARTS[id].get("splint", false):
			out.append(["unsplint", "Take off the splint"] if w.splinted else ["splint", "Put on a splint"])
	return out


## Those of them that are needed, not only possible.
func todo(id: String) -> Array:
	var p: Part = parts[id]
	var dirty := p.wounds.any(func(w): return KINDS[w.kind].open and w.needs_cleaning())
	var below := p.wounds.any(func(w): return w.lodged or (needle and w.needs_stitches()))
	return treatments(id).filter(func(t):
		match t[0]:
			"pull", "splint", "bandage":
				return true
			"stitch":
				return needle
			"clean":
				return dirty
			"redo":
				return not below and (dirty or p.dirty())
			"unwrap":
				return below
		return false)


## Seconds each takes without any skill.
const TAKES := {"bandage": 3.0, "unwrap": 1.2, "clean": 2.5, "redo": 6.0, "stitch": 7.0, "pull": 5.0, "splint": 6.0, "unsplint": 1.5, "pills": 1.2, "antibiotics": 1.2,
	"sleep": 1.2, "rag": 4.0, "rinse": 4.0}
## Experience for it, as in Project Zomboid.
const TEACHES := {"bandage": 5.0, "clean": 5.0, "redo": 8.0, "stitch": 15.0, "pull": 15.0, "splint": 15.0, "rag": 2.0, "rinse": 3.0}


## Does it, all at once: the time it takes has passed already. Returns the first aid experience it was worth.
## `cloth`: how clean what goes around it is, 1 a sterile bandage, 0 a dirty rag: that stops the blood, but brings dirt. For stitches:
## 1 a sterile needle, 0 one out of a sewing kit, which brings dirt into a wound nobody disinfected. For everything else how good it is, 1 for mid grade.
func treat(id: String, what: String, cloth := 1.0) -> float:
	var worth: float = TEACHES.get(what, 0.0)
	if what == "pills":
		pills = PILLS * cloth
		changed.emit()
		return 0.0
	if what == "antibiotics":
		antibiotics = PILLS * cloth
		changed.emit()
		return 0.0
	if what == "sleep":
		drowsy = SLEEPY * cloth
		changed.emit()
		return 0.0
	var p: Part = parts[id]
	var stands_for: String = {"rag": "bandage", "rinse": "clean"}.get(what, what)
	if not treatments(id).any(func(t): return t[0] == stands_for):
		return 0.0
	match what:
		"bandage", "rag":
			_wrap(p, cloth)
		"unwrap":
			p.bandaged = false
			p.clean = 0.0
		"clean":
			if not p.wounds.any(func(w): return KINDS[w.kind].open and w.safe <= 0.0):
				worth = 0.0
			_wash(p, cloth)
		"rinse":
			for w in p.wounds:
				if KINDS[w.kind].open:
					w.dirt = minf(w.dirt, RINSED)
					w.sore = maxf(w.sore, 4.0)
		"redo":
			if not todo(id).any(func(t): return t[0] == "redo"):
				worth = 0.0
			_wash(p)
			_wrap(p, cloth)
		"stitch":
			for w in p.wounds:
				if w.can_be_stitched():
					w.stitched = true
					if cloth < 0.5 and w.safe <= 0.0:
						w.dirt = maxf(w.dirt, 0.6)
					w.sore = maxf(w.sore, 22.0 - skill)
					w.brace = maxf(cloth, 1.0) if cloth >= 0.5 else 1.0
		"pull":
			for w in p.wounds:
				if w.lodged:
					w.lodged = false
					w.sore = maxf(w.sore, 25.0 - skill)
					w.bleeding = maxf(w.bleeding, float(KINDS[w.kind].bleeds) * w.size * 0.7)
					if w.kind == "bullet":
						worth = 20.0
		"splint", "unsplint":
			for w in p.wounds:
				if w.kind == "fracture":
					w.splinted = what == "splint"
					if w.splinted:
						w.brace = cloth
					else:
						came_off = Stars.CHEAP if w.brace < 0.99 else Stars.QUALITY if w.brace > 1.01 else Stars.MID
						w.brace = 1.0
	changed.emit()
	return worth


func _wash(p: Part, good := 1.0) -> void:
	for w in p.wounds:
		if KINDS[w.kind].open:
			w.dirt = 0.0
			w.safe = SAFE * good
			w.sore = maxf(w.sore, 8.0)


func _wrap(p: Part, cloth: float) -> void:
	p.bandaged = true
	p.clean = BANDAGE_LASTS * (1.0 + 0.15 * skill) * cloth
	if cloth < 0.5:
		for w in p.wounds:
			w.dirt = maxf(w.dirt, 1.0 - cloth)


# ------------------------------------------------------------------ time

## Lets time go by.
func pass_time(seconds: float) -> void:
	if dead:
		return
	var min_ := seconds / 60.0
	var flowing := bleeding()
	lost = lost + flowing * min_ if flowing > SEEPS else maxf(lost - BLOOD_BACK * heals * min_, 0.0)
	if flowing > SEEPS:
		_last = _last if _last.begins_with("blood loss") else "blood loss (%s)" % _last if _last != "" else "blood loss"
	pills = maxf(pills - min_, 0.0)
	antibiotics = maxf(antibiotics - min_, 0.0)
	drowsy = maxf(drowsy - min_, 0.0)
	var feverish := sickness() >= 3
	_fought = maxf(_fought - min_, 0.0)
	for id: String in parts:
		var p: Part = parts[id]
		p.strain = maxf(p.strain - (RESTS_FIGHTING if _fought > 0.0 else RESTS) * min_, 0.0)
		if p.wounds.is_empty() and not p.bandaged and p.left >= 100.0:
			continue
		if p.bandaged:
			var soaks: float = 1.0 + p.wounds.reduce(func(sum, w): return sum + w.bleeding * (0.1 if w.stitched else 1.0), 0.0) * 0.25
			soaks += 1.5 * float(filth.get(id, 0.0))
			var was := p.clean
			p.clean = maxf(p.clean - min_ * soaks, 0.0)
			if was > 0.0 and p.clean <= 0.0 and not p.wounds.is_empty():
				changed.emit()
		var held := 0.0
		for w: Wound in p.wounds.duplicate():
			_heal(p, w, min_, feverish)
			if w.left <= 0.0:
				p.wounds.erase(w)
				healed.emit(id, w.kind)
				changed.emit()
				continue
			held += float(KINDS[w.kind].holds) * w.size * (0.3 + 0.7 * w.open_part())
		if p.wounds.is_empty() and p.bandaged:
			p.bandaged = false           # nothing below it any more
			changed.emit()
		var most := maxf(100.0 - held, 4.0)
		if p.left < most:
			p.left = minf(p.left + COMES_BACK * (0.4 if feverish else 1.0) * heals * min_, most)
	_sicken(min_)
	if ill >= 0.0:
		ill = minf(ill + min_ / turning, 1.0)
		if ill >= 1.0:
			_die("the bite" if has("bite") else "the zombies' infection")
			return
	_see_if_dead()


## What infected wounds and spoiled food do to the whole body.
func _sicken(min_: float) -> void:
	var flows := 0.0
	for p: Part in parts.values():
		for w in p.wounds:
			flows += maxf(w.germs - IN_BLOOD, 0.0) / (1.0 - IN_BLOOD)
	blood = clampf(blood + (minf(flows, 1.5) / 12.0 - (0.10 if antibiotics > 0.0 else 0.0 if flows > 0.0 else 0.06)) * min_, 0.0, 1.0)
	if eaten > 0.0:
		eaten_in -= min_
		if eaten_in <= 0.0:
			var now := minf(eaten, 0.35 * min_)
			eaten -= now
			gut += now
	elif gut > 0.0:
		gut = maxf(gut - 0.055 * min_, 0.0)
	if gut > 0.3 and _rng.randf() < 0.7 * min_:
		gut = maxf(gut - 0.06, 0.0)          # that helps a little
		threw_up.emit()


func _heal(p: Part, w: Wound, min_: float, feverish: bool) -> void:
	var k: Dictionary = KINDS[w.kind]
	w.bleeding *= exp(-(float(k.clots) + (0.8 if p.bandaged and not w.needs_stitches() else 0.0) + (1.5 if w.stitched else 0.0)) * min_)
	if w.bleeding < 0.05:
		w.bleeding = 0.0
	w.sore = maxf(w.sore - 8.0 * min_, 0.0)
	w.safe = maxf(w.safe - min_, 0.0)
	var pace := 1.0
	if w.lodged:
		pace = 0.0
	elif w.kind == "fracture":
		pace = (1.0 + 0.25 * skill) * w.brace if w.splinted else 0.35 if PARTS[p.id].get("splint", false) else 0.7
	elif k.open:
		pace = 1.0 if p.bandaged else 0.4
		if w.needs_stitches():
			pace *= 0.35
		elif w.stitched and w.kind == "cut":
			pace *= 1.6 * w.brace
	if w.germs > 0.0:
		pace *= 0.5
	if feverish:
		pace *= 0.3
	w.left -= min_ * pace * heals
	if not k.open:
		return
	# Dirt gets in as long as it can, and germs with it.
	if w.safe <= 0.0 and (not p.bandaged or p.dirty()):
		w.dirt = minf(w.dirt + (SOILS_DIRTY if p.dirty() else SOILS) * (1.0 + 3.0 * float(filth.get(p.id, 0.0))) * min_, 1.0)
	if w.germs > 0.0:
		var fought := (FIGHTS_CLEAN if w.safe > 0.0 else 0.0) + (FIGHTS_PILLS if antibiotics > 0.0 else 0.0)
		var spreads := SPREADS_BANDAGED if p.bandaged and not p.dirty() else SPREADS
		w.germs = clampf(w.germs + (-fought if fought > 0.0 else spreads) * min_, 0.0, 1.0)
	elif w.safe <= 0.0 and antibiotics <= 0.0 and _rng.randf() < GERMS * w.dirt * (0.3 if w.kind == "scratch" else 1.0) * min_:
		w.germs = 0.05
		infected_now.emit(p.id)
		changed.emit()


func _see_if_dead() -> void:
	if dead:
		return
	for id: String in parts:
		if PARTS[id].get("deadly", false) and parts[id].left <= 0.0:
			_die(_last)
			return
	if health() <= 0.0:
		if starving > 30.0 and starving > maxf(lost, maxf(gut * FOOD_TAKES, blood * BLOOD_TAKES)):
			_die("hunger")
			return
		# Of what took the most.
		var by_food := gut * FOOD_TAKES
		var by_germs := blood * BLOOD_TAKES
		_die("spoiled food" if by_food > maxf(lost, by_germs) and by_food > 30.0 else "an infected wound" if by_germs > lost and by_germs > 20.0 else _last)


## Too many hands at once.
func drag_down() -> void:
	if not dead and not safe:
		_die("a crowd of zombies that dragged you down")


## Nothing is left of them.
func starve() -> void:
	if not dead and not safe:
		_die("hunger")


func _die(of: String) -> void:
	dead = true
	cause = of if of != "" else "your injuries"
	died.emit(cause)


# ------------------------------------------------------------------ keeping it

func save() -> Dictionary:
	var out := {"lost": lost, "pills": pills, "antibiotics": antibiotics, "drowsy": drowsy, "ill": ill, "turning": turning, "last": _last, "parts": {},
		"blood": blood, "gut": gut, "eaten": eaten, "eaten_in": eaten_in}
	for id: String in parts:
		var p: Part = parts[id]
		if p.wounds.is_empty() and not p.bandaged and p.left >= 100.0 and p.strain <= 0.0:
			continue
		out.parts[id] = {"left": p.left, "strain": p.strain, "bandaged": p.bandaged, "clean": p.clean, "wounds": p.wounds.map(func(w):
			return {"kind": w.kind, "whole": w.whole, "left": w.left, "size": w.size, "bleeding": w.bleeding, "lodged": w.lodged,
				"stitched": w.stitched, "splinted": w.splinted, "safe": w.safe, "dirt": w.dirt, "germs": w.germs, "sore": w.sore, "brace": w.brace})}
	return out


func restore(from: Dictionary) -> void:
	begin()
	lost = clampf(float(from.get("lost", 0.0)), 0.0, 99.0)
	pills = float(from.get("pills", 0.0))
	antibiotics = float(from.get("antibiotics", 0.0))
	drowsy = float(from.get("drowsy", 0.0))
	ill = clampf(float(from.get("ill", -1.0)), -1.0, 1.0)
	turning = maxf(float(from.get("turning", 150.0)), 1.0)
	_last = String(from.get("last", ""))
	blood = clampf(float(from.get("blood", 0.0)), 0.0, 1.0)
	gut = clampf(float(from.get("gut", 0.0)), 0.0, 2.5)
	eaten = clampf(float(from.get("eaten", 0.0)), 0.0, 5.0)
	eaten_in = float(from.get("eaten_in", 0.0))
	var kept: Dictionary = from.get("parts", {})
	for id: String in kept:
		if not parts.has(id):
			continue
		var p: Part = parts[id]
		p.left = clampf(float(kept[id].get("left", 100.0)), 0.0, 100.0)
		p.bandaged = bool(kept[id].get("bandaged", false))
		p.clean = float(kept[id].get("clean", 0.0))
		p.strain = clampf(float(kept[id].get("strain", 0.0)), 0.0, 100.0)
		for was: Dictionary in kept[id].get("wounds", []):
			if not KINDS.has(was.get("kind", "")):
				continue
			var w := Wound.new()
			for key: String in was:
				if key in w:
					w.set(key, was[key])
			p.wounds.append(w)
	changed.emit()
