class_name Animal
extends RefCounted
## One animal: what it is, where it is and what it is up to. Wildlife keeps them, moves them on and draws them.

enum {FEED, LOOK, GO, ALERT, FLEE, CLIMB, SIT, FLY, SOAR, FALL, DYING, DEAD}

## How each kind lives. manner: how it behaves; walk, run: m/s (0: at the pace its legs were made for); shy: from how far it
## notices somebody who walks; tough: joules it takes; lb: of meat.
const NATURE := {
	"doe": {"name": "doe", "manner": "deer", "run": 12.5, "shy": 34.0, "tough": 900.0, "lb": 48.0},
	"buck": {"name": "buck", "manner": "deer", "run": 13.0, "shy": 40.0, "tough": 1150.0, "lb": 70.0},
	"fawn": {"name": "fawn", "manner": "deer", "run": 10.5, "shy": 30.0, "tough": 350.0, "lb": 16.0},
	"gray_squirrel": {"name": "gray squirrel", "manner": "squirrel", "run": 5.6, "shy": 9.0, "tough": 20.0, "lb": 0.8},
	"black_squirrel": {"name": "black squirrel", "manner": "squirrel", "run": 5.6, "shy": 9.0, "tough": 20.0, "lb": 0.8},
	"fox_squirrel": {"name": "fox squirrel", "manner": "squirrel", "run": 5.4, "shy": 8.0, "tough": 24.0, "lb": 1.1},
	"red_squirrel": {"name": "red squirrel", "manner": "squirrel", "run": 5.8, "shy": 8.0, "tough": 14.0, "lb": 0.4},
	"rabbit": {"name": "cottontail rabbit", "manner": "rabbit", "run": 8.5, "shy": 13.0, "tough": 30.0, "lb": 1.6},
	"hen_red": {"name": "red hen", "manner": "hen", "run": 3.6, "shy": 3.2, "tough": 40.0, "lb": 4.0},
	"hen_white": {"name": "white hen", "manner": "hen", "run": 3.6, "shy": 3.2, "tough": 40.0, "lb": 4.0},
	"hen_barred": {"name": "barred hen", "manner": "hen", "run": 3.6, "shy": 3.2, "tough": 40.0, "lb": 4.2},
	"hen_buff": {"name": "buff hen", "manner": "hen", "run": 3.6, "shy": 3.2, "tough": 40.0, "lb": 4.4},
	"hen_black": {"name": "black hen", "manner": "hen", "run": 3.6, "shy": 3.2, "tough": 40.0, "lb": 4.2},
	"rooster": {"name": "rooster", "manner": "hen", "run": 3.9, "shy": 3.2, "tough": 50.0, "lb": 5.0},
	"chick": {"name": "chick", "manner": "hen", "run": 2.2, "shy": 2.2, "tough": 5.0, "lb": 0.0},
	"turkey": {"name": "wild turkey", "manner": "game", "run": 6.0, "shy": 24.0, "tough": 130.0, "lb": 12.0},
	"turkey_hen": {"name": "wild turkey hen", "manner": "game", "run": 6.0, "shy": 24.0, "tough": 100.0, "lb": 7.0},
	"pheasant": {"name": "pheasant", "manner": "game", "run": 4.6, "shy": 11.0, "tough": 40.0, "lb": 1.7},
	"grouse": {"name": "ruffed grouse", "manner": "game", "run": 3.0, "shy": 8.0, "tough": 25.0, "lb": 0.9},
	"robin": {"name": "robin", "manner": "song", "shy": 7.0, "tough": 8.0, "lb": 0.0},
	"jay": {"name": "blue jay", "manner": "song", "shy": 9.0, "tough": 8.0, "lb": 0.0},
	"cardinal": {"name": "cardinal", "manner": "song", "shy": 9.0, "tough": 8.0, "lb": 0.0},
	"cardinal_hen": {"name": "cardinal", "manner": "song", "shy": 9.0, "tough": 8.0, "lb": 0.0},
	"goldfinch": {"name": "goldfinch", "manner": "song", "shy": 8.0, "tough": 5.0, "lb": 0.0},
	"chickadee": {"name": "chickadee", "manner": "song", "shy": 4.5, "tough": 5.0, "lb": 0.0},
	"sparrow": {"name": "house sparrow", "manner": "song", "shy": 5.5, "tough": 5.0, "lb": 0.0},
	"bluebird": {"name": "bluebird", "manner": "song", "shy": 10.0, "tough": 5.0, "lb": 0.0},
	"redwing": {"name": "red-winged blackbird", "manner": "song", "shy": 12.0, "tough": 8.0, "lb": 0.0},
	"woodpecker": {"name": "woodpecker", "manner": "song", "shy": 8.0, "tough": 6.0, "lb": 0.0},
	"dove": {"name": "mourning dove", "manner": "song", "shy": 9.0, "tough": 10.0, "lb": 0.3},
	"starling": {"name": "starling", "manner": "flock", "shy": 15.0, "tough": 8.0, "lb": 0.0},
	"pigeon": {"name": "pigeon", "manner": "flock", "shy": 4.5, "tough": 14.0, "lb": 0.5},
	"crow": {"name": "crow", "manner": "flock", "shy": 22.0, "tough": 18.0, "lb": 0.5},
	"gull": {"name": "herring gull", "manner": "flock", "shy": 11.0, "tough": 30.0, "lb": 0.8},
	"goose": {"name": "Canada goose", "manner": "flock", "shy": 12.0, "tough": 110.0, "lb": 5.5},
	"mallard": {"name": "mallard", "manner": "flock", "shy": 15.0, "tough": 40.0, "lb": 1.5},
	"mallard_hen": {"name": "mallard hen", "manner": "flock", "shy": 15.0, "tough": 40.0, "lb": 1.4},
	"loon": {"name": "loon", "manner": "flock", "shy": 26.0, "tough": 60.0, "lb": 3.0},
	"heron": {"name": "great blue heron", "manner": "flock", "shy": 24.0, "tough": 40.0, "lb": 2.0},
	"crane": {"name": "sandhill crane", "manner": "flock", "shy": 34.0, "tough": 60.0, "lb": 4.0},
	"hawk": {"name": "red-tailed hawk", "manner": "soar", "shy": 0.0, "tough": 25.0, "lb": 0.8},
	"vulture": {"name": "turkey vulture", "manner": "soar", "shy": 0.0, "tough": 30.0, "lb": 1.0},
	"eagle": {"name": "bald eagle", "manner": "soar", "shy": 0.0, "tough": 50.0, "lb": 2.5},
	"monarch": {"name": "monarch butterfly", "manner": "flutter"}, "swallowtail": {"name": "tiger swallowtail", "manner": "flutter"},
	"black_swallowtail": {"name": "black swallowtail", "manner": "flutter"}, "cabbage_white": {"name": "cabbage white", "manner": "flutter"},
	"sulphur": {"name": "sulphur butterfly", "manner": "flutter"}, "mourning_cloak": {"name": "mourning cloak", "manner": "flutter"},
	"karner_blue": {"name": "Karner blue", "manner": "flutter"}, "red_admiral": {"name": "red admiral", "manner": "flutter"}}
const SWIMS := ["goose", "mallard", "mallard_hen", "loon", "gull"]
const WINGS := ["song", "flock", "game", "soar", "flutter"]

var key: String
var a: Dictionary                ## what it looks like: WildlifeModels.all
var nature: Dictionary
var manner: String
var size: float                  ## its scale
var p: Vector3                   ## in the scene
var v := Vector3.ZERO            ## while it flies
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var speed := 0.0
var state := FEED
var left := 0.0                  ## seconds until it does something else
var goal := Vector3.ZERO
var herd: Dictionary             ## {"all": [Animal], "home": place in the scene, "roam": meters, "patch": key}
var tree := {}                   ## the one it is on: {"at", "r": thickness, "high"}
var around := 0.0                ## where on the trunk, and how high
var up := 0.0
var lean := Vector3.UP           ## which way the trunk goes there
var swims := false
var health := 1.0
var bleeds := 0.0                ## how much, 0 to 1
var lame := false
var doomed := INF                ## seconds until it falls
var floor_y := NAN               ## stands on this instead of the ground
var number := 0                  ## in its patch
var hop := 0.0                   ## seconds left of a jump over a fence
var swerve := 0.0
var swerve_left := 0.0
var think := 0.0
var owed := 0.0                  ## seconds it is behind
var gone := false                ## flew off
var leaves := false              ## flies away for good
var bolts := false               ## runs as soon as `left` is over
var fright := Vector3.INF        ## where something loud was
var ahead := 0.0                 ## seconds until it looks where it is going
var over := -INF                 ## as high it has to fly here
var swell := 0.0                 ## how fast what it stands on rises, for its pitch
var circle := 40.0               ## how far around `goal` it soars
var silent := 0.0
var rng := RandomNumberGenerator.new()
# What is drawn:
var clip := {}
var frame := 0.0
var rate := 1.0
var row := 0.0
var old_row := 0.0
var fade := 1.0
var fade_in := 5.0               ## per second
var shade := 1.0


func _init(who: String, seed_: int) -> void:
	key = who
	a = WildlifeModels.all[WildlifeModels.by_key[who]]
	nature = NATURE[who]
	manner = nature.manner
	rng.seed = seed_
	size = float(a.scale) * rng.randf_range(0.93, 1.07)
	shade = rng.randf_range(0.88, 1.10)
	yaw = rng.randf() * TAU
	think = rng.randf() * 0.4
	silent = rng.randf_range(1.0, 25.0)
	play("idle", 0.0)
	frame = rng.randf() * float(clip.n)


func alive() -> bool:
	return state < FALL


## Start a move, melting out of the one before.
func play(move: String, over := 0.2, at_rate := 1.0) -> void:
	rate = at_rate
	var next: Dictionary = a.clips.get(move, a.clips.idle)
	if is_same(next, clip):
		return
	old_row = row
	fade = 1.0 if over <= 0.0 or clip.is_empty() else 0.0
	fade_in = 1.0 / maxf(over, 0.01)
	clip = next
	frame = 0.0
	row = clip.row


func animate(delta: float) -> void:
	frame += delta * rate * float(clip.n) / float(clip.secs)
	if clip.loop:
		frame = fposmod(frame, float(clip.n))
	else:
		frame = minf(frame, float(clip.n))
	row = float(clip.row) + frame
	fade = minf(fade + delta * fade_in, 1.0)


## Walks at the pace that fits its legs, so that no foot slides.
func stride(move: String, meters_per_second: float) -> void:
	var c: Dictionary = a.clips[move]
	var own := float(c.get("stride", 0.3)) / float(c.secs) * size / float(a.scale)
	play(move, 0.16, clampf(meters_per_second / own, 0.35, 3.0))


func pace(move: String) -> float:
	var c: Dictionary = a.clips[move]
	return float(c.get("stride", 0.3)) / float(c.secs)


func place() -> Transform3D:
	var b: Basis
	if state == CLIMB or (state == SIT and not tree.is_empty() and tree.has("r")):
		# On a trunk: the bark is its ground, and forward is up or down.
		var out := Vector3(sin(around), 0, cos(around))
		out = (out - lean * out.dot(lean)).normalized()
		var ahead := lean * (1.0 if pitch >= 0.0 else -1.0)
		b = Basis(out.cross(ahead), out, ahead)
	else:
		b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
		if roll != 0.0:
			b = b * Basis(Vector3.BACK, roll)
	return Transform3D(b.scaled(Vector3.ONE * size), p)


func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


## The stretches of its body on the way from one point to another: [{"enter", "exit", "normal", "zone"}], nearest first.
func passes(from: Vector3, to: Vector3) -> Array:
	var there := place()
	var out := []
	var r := int(row)
	for h: Array in a.hits:
		var m := there * WildlifeModels.bone(a, r, h[0])
		var e := m * Vector3(h[1], h[2], h[3])
		var f := m * Vector3(h[4], h[5], h[6])
		var thick: float = h[7] * size
		var near := Geometry3D.get_closest_points_between_segments(from, to, e, f)
		var d := near[0].distance_to(near[1])
		if d >= thick:
			continue
		var way := (to - from).normalized()
		var half := sqrt(thick * thick - d * d)
		out.append({"enter": near[0] - way * half, "exit": near[0] + way * half, "normal": (near[0] - way * half - near[1]).normalized(), "zone": h[8], "at": from.distance_to(near[0]) - half, "animal": self})
	out.sort_custom(func(x, y): return x.at < y.at)
	return out


func is_flapping() -> bool:
	return is_same(clip, a.clips.get("fly"))


func middle() -> Vector3:
	return p + Vector3.UP * (a.box.position.y + a.box.size.y * 0.55) * size / float(a.scale)


func reach() -> float:
	return (a.box.size.length() * 0.6 + 0.1) * size / float(a.scale)
