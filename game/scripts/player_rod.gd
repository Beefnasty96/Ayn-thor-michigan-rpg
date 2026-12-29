class_name PlayerRod
extends PlayerAxe
## A fishing rod in the player's hands: casting, waiting for a bite, the fight with the fish, and the fish in the hands at last.
## Which fish bites is worked out in Fish, what there is to put on the hook in Tackle; what one sees of it on the screen is FishingHud.
##   RT / left mouse   hold and let go: cast.  Line in the water: reel.  Something bites: set the hook
##   LT / right mouse  line in the water: bring it all in.  In a fight: give line
##   B / R             the next bait or lure.  With a fish in the hands: let it go (RT keeps it)
## From a boat it works as well, as long as that is slow; the boat stays where it is meanwhile.

enum {IDLE, CHARGE, FLY, WAIT, BITE, FIGHT, BACK, SHOW}

signal said(what: String)
signal caught(it: Dictionary, new: bool, best: bool)      ## a fish is out of the water
signal decided(it: Dictionary, kept: bool)

const MOVE := "axe_ready"
const HIGHER := Vector3(-0.02, 0.145, 0.06)
const CHARGES := 1.1                 ## seconds to the farthest cast
const SHORTEST := 0.22               ## of the farthest cast
const WINDOW := 1.5                  ## seconds in which the hook can be set
const FIRST := 2.5                   ## seconds nothing bites at first
const LIFTS := 2.6                   ## so near to the player a fish is out of the water, meters
const SHORE := 14.0                  ## a fish that comes to the shore within so many meters is as good as landed
const SNAPS := 0.45                  ## seconds a line stands more than it can hold
const SLACK := 3.2                   ## seconds without a pull until the hook falls out
const JUMPERS := ["bass", "trout", "salmon", "pike", "furry", "gar"]
const LINE_COLOR := Color(0.92, 0.95, 0.96, 0.75)
const SPEEDY := 1.6                  ## m/s: faster boats are not for fishing

var main: Node                       ## the game: for the ripples and the ground
var state := IDLE
var item := {}                       ## the rod
var log := {}                        ## species -> {"n": how many, "lb", "in", "q": of the best one}
var bait := {}                       ## what goes on the hook, one of Tackle.choices()
var power := 0.0                     ## of the cast, 0 to 1
var end := Vector3.ZERO              ## where the hook is, or the fish, in the scene
var tension := 0.0                   ## of what the line holds; over 1 it snaps
var tired := 0.0                     ## the fish, 0 to 1
var running := false                 ## it swims away with all it has
var fish := {}                       ## the one on the hook
var sure := false                    ## a fish bites at once (tests)
var rng := RandomNumberGenerator.new()

var _kind := ""                      ## bait_kind of the first choice
var _t := 0.0                        ## in this state
var _from := Vector3.ZERO            ## of a cast
var _way := Vector2.ZERO
var _due := 0.0                      ## how much luck is still needed until something bites
var _look := 0.0
var _mean := INF                     ## seconds until a bite, where the hook is now
var _at := {}                        ## Fish.place() there
var _twitch := 0.0                   ## of the bobber
var _lively := 0.0                   ## the lure moves as it should
var _over := 0.0
var _loose := 0.0
var _turn := 0.0                     ## seconds until the fish thinks again
var _aside := 1.0
var _jump := -1.0
var _down := false                   ## RT was held already
var _was_down := false
var _splash := 0.0
var _click := 0.0
var _level := 0.0                    ## of the water
var _drift := Vector3.ZERO
var _mesh_key := ""
var _pull := Vector3.ZERO
var _lift := 0.6                     ## how high the rod points
var _lean := 0.08                    ## and how far to the right
var _line: MeshInstance3D
var _strip := ImmediateMesh.new()
var _float: MeshInstance3D           ## bobber, or the lure
var _float_key := ""
var _shown: MeshInstance3D           ## the fish
var _mats := []


func _taken(p: Player) -> void:
	p.rod = self
	ready_move = MOVE
	rng.randomize()


func _ready() -> void:
	_line = MeshInstance3D.new()
	_line.mesh = _strip
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = LINE_COLOR
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line.material_override = m
	_float = MeshInstance3D.new()
	_shown = MeshInstance3D.new()
	for n: MeshInstance3D in [_line, _float, _shown]:
		n.top_level = true
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	_line.extra_cull_margin = 100.0
	GunSound.prepare(["reel", "drip", "paddle"])


func _ids() -> Array:
	return Tackle.RODS


## (There is no scene of it: it is made here, see _fit().)
func _give(c: Character, in_hand: bool) -> MeshInstance3D:
	var a := BoneAttachment3D.new()
	a.bone_name = "magazine"
	c.skeleton.add_child(a)
	var g := MeshInstance3D.new()
	if _mats.is_empty():
		for k in 2:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/rod.gdshader")
			m.set_shader_parameter("in_hand", k == 0)
			_mats.append(m)
	g.material_override = _mats[0 if in_hand else 1]
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.extra_cull_margin = 4.0
	a.add_child(g)
	_mesh_key = ""
	return g


## The rod that is in the hands now, and what goes on its hook.
func _fit() -> void:
	item = player.tool(Tackle.RODS)
	if item.is_empty():
		return
	var key := "%s %d" % [item.id, int(item.get("v", 0))]
	if key != _mesh_key:
		_mesh_key = key
		var kit := FurnitureKit.new()
		TackleModels.rod(kit, item.id, int(item.get("v", 0)))
		_near.mesh = kit.main.mesh()
		_far.mesh = _near.mesh
		for m: ShaderMaterial in _mats:
			m.set_shader_parameter("far", TackleModels.reach(item.id))


func usable() -> bool:
	return (player.vehicle == null or in_boat()) and player.hauling == null and not player.flying and not player.climbing() and not player.placing and not player.swimming()


## In a boat that hardly moves?
func in_boat() -> bool:
	return player.vehicle is Boat and absf(player.vehicle.speed) < SPEEDY


func put(in_hands: bool) -> void:
	if not in_hands and out:
		_stop()
	super(in_hands)
	_was_down = true
	if out:
		_fit()
		choose()


## Everything back to how it was before the cast.
func _stop() -> void:
	if state == SHOW and not fish.is_empty():
		keep()
	fish = {}
	_to(IDLE)
	tension = 0.0
	_shown.visible = false


func _to(what: int) -> void:
	state = what
	_t = 0.0
	if what != SHOW and what != FIGHT:
		_shown.visible = false


# ------------------------------------------------------------------ bait

## What is there to put on the hook.
func choices() -> Array:
	return Tackle.choices(player.carry.every()) if player.carry != null else []


## Takes the bait that was chosen last, or the first there is.
func choose() -> void:
	var all := choices()
	bait = {}
	for it: Dictionary in all:
		if bait.is_empty() or Tackle.kind_of(it) == _kind:
			bait = it
	if not bait.is_empty():
		_kind = Tackle.kind_of(bait)


## B: the next one, or what is on the hook goes back into the water.
func press() -> void:
	if state == SHOW:
		release()
		return
	if state != IDLE:
		said.emit("Bring your line in first: hold %s." % _key("LT", "right click"))
		return
	var all := choices()
	if all.is_empty():
		said.emit("You have no bait or lure on you. Worms turn up when you dig.")
		return
	var now := -1
	for q in all.size():
		if Tackle.kind_of(all[q]) == _kind:
			now = q
	bait = all[(now + 1) % all.size()]
	_kind = Tackle.kind_of(bait)


static func _key(pad: String, other: String) -> String:
	return pad if not Input.get_connected_joypads().is_empty() else other


## "Nightcrawlers x 8"
func bait_says() -> String:
	if bait.is_empty():
		return "no bait"
	var n := 0
	for it: Dictionary in player.carry.every():
		if Tackle.bait_of(it) != "" and Tackle.kind_of(it) == _kind:
			n += int(it.get("n", 1)) if not Foods.has(it.id) or Fish.is_a(it) else Foods.portions(it)
	return "%s%s" % ["Small fish" if _kind == "small fish" else "Cut fish" if _kind == "cut fish" else Items.title(bait), " x %d" % n if n > 1 else ""]


## Takes one off what is carried.
func _use_bait() -> void:
	if bait.is_empty() or Tackle.is_lure(bait.id):
		return
	if Tackle.BAITS.has(bait.id):
		player.carry.use(bait.id)
	elif Fish.whole(bait) or Foods.take_bite(bait):
		player.carry.take_out(bait)
	else:
		player.carry.tell()
	choose()


func _has(id: String) -> bool:
	return player.carry != null and player.carry.has(id)


## Why nobody can cast now, or "".
func why_not() -> String:
	choose()
	if Stars.worn_out(item):
		return "Your %s is worn out." % Items.low(Items.title(item))
	if Tackle.line(item) <= 0:
		var spool := player.carry.best(["braided_line", "fishing_line"])
		if spool.is_empty():
			return "There is no line left on your rod. You need a spool of fishing line."
		player.carry.take_out(spool)
		Tackle.wind(item, spool)
		said.emit("You wind new line onto your rod.")
	if bait.is_empty():
		return "You have no bait or lure on you. Worms turn up when you dig."
	if not Tackle.is_lure(bait.id) and not _has("fish_hooks"):
		return "You need a fish hook for that bait."
	return ""


# ------------------------------------------------------------------ what happens

func _act(can: bool) -> void:
	var delta := get_process_delta_time()
	if not out or not can:
		if state != IDLE:
			_stop()
		return
	_fit()
	if item.is_empty():
		return
	_t += delta
	_down = Input.is_action_pressed("fire")
	var gives := Input.is_action_pressed("aim")
	var pressed := _down and not _was_down
	_was_down = _down
	match state:
		IDLE:
			if pressed:
				var why := why_not()
				if why != "":
					said.emit(why)
				else:
					power = 0.0
					_to(CHARGE)
		CHARGE:
			power = pingpong(_t / CHARGES, 1.0)
			if not _down:
				_cast()
		FLY:
			_fly()
		WAIT:
			_wait(delta, gives)
		BITE:
			if pressed or (gives and _t > 0.12):
				_hook()
			elif _t > window():
				_missed()
		FIGHT:
			_fight(delta, _down, gives)
		BACK:
			_reel(delta, 9.0)
			if _flat(end - _tip()).length() < 1.2:
				_to(IDLE)
		SHOW:
			if pressed and _t > 0.5:
				keep()


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## How far this one casts.
func farthest() -> float:
	return float(Tackle.ROD[item.id][0]) * lerpf(0.75, 1.0, Stars.fit(item)) * Stars.by(item, [0.88, 1.0, 1.12]) * (1.12 if _has("sinkers") else 1.0) * (1.0 + 0.025 * player.skills.level("fishing"))


func _cast() -> void:
	var look := -player.camera.global_basis.z
	if player.third_person and player.vehicle == null:
		look = -player.global_basis.z
	_way = _flat(look).normalized()
	_from = _tip()
	var far := farthest() * lerpf(SHORTEST, 1.0, power)
	end = _from + Vector3(_way.x, 0, _way.y) * far
	var w := bullets.streamer.to_world(end)
	var wet := Fish.wet(bullets.streamer, w)
	var ground := bullets.streamer.surface_at(w, _from.y + 1.0)
	end.y = maxf(wet[0] if not wet.is_empty() else -INF, ground[0] if not ground.is_empty() else -INF)
	if not is_finite(end.y):
		end.y = _from.y - 2.0
	# Something in its way?
	var a := _from
	for k in range(1, 9):
		var b := _arc(k / 8.0)
		var hit := bullets.sight(a, b, _skip())
		if not hit.is_empty() and k < 8:
			end = hit.position
			break
		a = b
	_near_hold.hold("axe_chop", 0.10, true)
	_far_hold.hold("axe_chop", 0.10, true)
	_pace(1.7)
	_sound.stream = GunSound.get_sound("swish")
	_sound.pitch_scale = 1.25
	_sound.play()
	_to(FLY)


func _skip() -> Array:
	var out_ := [player.get_rid()]
	if player.vehicle != null:
		out_.append(player.vehicle.get_rid())
	return out_


func _arc(t: float) -> Vector3:
	var far := _flat(end - _from).length()
	return _from.lerp(end, t) + Vector3.UP * sin(t * PI) * (0.6 + far * 0.10)


func _fly() -> void:
	var secs := 0.35 + _flat(end - _from).length() * 0.028
	if _t < secs:
		return
	_rest(0.3)
	var world: WorldStreamer = bullets.streamer
	var w := world.to_world(end)
	var wet := Fish.wet(world, w)
	if wet.is_empty() or end.y > wet[0] + 0.4:
		said.emit("That was no water.")
		_to(BACK)
		return
	_level = wet[0]
	end.y = _level
	_drift = Vector3(wet[1], 0, -wet[2]) if absf(wet[1]) + absf(wet[2]) > 0.01 else Vector3.ZERO
	_splash_at(end, 0.5)
	_settle()
	_to(WAIT)


## Finds out who lives where the hook is now.
func _settle() -> void:
	_at = Fish.place(bullets.streamer, bullets.streamer.to_world(end))
	_due = rng.randf_range(0.12, 1.0) + rng.randf() * 0.8
	_look = 1.0
	_mean = _bites_in()


## Which letter of FishList is on the hook.
func letter() -> String:
	return Tackle.bait_of(bait) if not bait.is_empty() else ""


func _heavy() -> bool:
	return item.id in ["lake_rod", "casting_rod"]


func _bites_in() -> float:
	if _at.is_empty():
		return INF
	var eager := Stars.by(bait, [0.8, 1.0, 1.3]) * (1.0 + 0.06 * player.skills.level("fishing"))
	if bait.id == "trout_fly":
		eager *= 2.0 if item.id == "fly_rod" else 0.8
	if _has("sinkers") and _at.ft > 12.0 and not Tackle.is_lure(bait.id):
		eager *= 1.35
	return Fish.patience(_at, letter(), eager, _heavy())


func window() -> float:
	return WINDOW * (1.45 if _has("bobber") and not Tackle.is_lure(bait.get("id", "")) else 1.0) * (1.0 + 0.04 * player.skills.level("fishing"))


func _wait(delta: float, gives: bool) -> void:
	var lure := Tackle.is_lure(bait.id)
	if _down or gives:
		_reel(delta, 5.0 if gives else float(Tackle.ROD[item.id][2]) * (0.6 if lure else 1.0))
		_tick(delta, 1.6 if gives else 1.0)
	elif _drift != Vector3.ZERO:
		# The current takes it along until the line is tight.
		var to := end + _drift * delta * 0.5
		if _flat(to - _tip()).length() < farthest() * 1.1 and not Fish.wet(bullets.streamer, bullets.streamer.to_world(to)).is_empty():
			end = to
	if _flat(end - _tip()).length() < 1.8 or not _wet_here():
		_to(IDLE if _flat(end - _tip()).length() < 3.0 else BACK)
		return
	# Lures have to move, those in LAZY by jerks; bait lies still.
	var slow: bool = bait.id in ["jig", "rubber_worm"]
	var moving := _down and not gives
	_lively = minf(_lively + delta, 1.2) if moving else maxf(_lively - delta, 0.0)
	var good := (not _down and not gives) if not lure else (_lively > 0.0 and not moving) or moving and _lively < 1.1 if slow else moving
	_look -= delta
	if _look <= 0.0:
		_look = 2.0
		var here := Fish.place(bullets.streamer, bullets.streamer.to_world(end))
		if not here.is_empty():
			_at = here
			_mean = _bites_in()
	_twitch = maxf(_twitch - delta, 0.0)
	if _t < (FIRST if not lure else 0.6) and not sure:
		return
	if good:
		var was := _due
		# (A lure is only good while it moves, and it soon is back: it catches faster.)
		_due -= delta / _mean * (3.0 if lure else 1.0) if _mean < INF else 0.0
		if not lure and was > 0.10 and _due <= 0.10:
			_twitch = 0.35                       # something plays with it
			_splash_at(end, 0.12)
	if _due <= 0.0 or sure:
		_bite()


func _wet_here() -> bool:
	return not Fish.wet(bullets.streamer, bullets.streamer.to_world(end)).is_empty()


func _bite() -> void:
	var skill_ := float(player.skills.level("fishing"))
	var sp := Fish.who(_at, letter(), rng, _heavy(), 1.0 + 0.12 * skill_ + (0.3 if Stars.of(bait) == 2 else 0.0))
	if sp == "":
		_due = 1.0
		return
	fish = Fish.one(sp, rng, clampf(0.05 * skill_ + (0.15 if item.id == "lake_rod" else 0.0), 0.0, 0.7))
	_splash_at(end, 0.35)
	bullets.noise("drip", end, 0.0)
	Input.start_joy_vibration(0, 0.5, 0.2, 0.25)
	_to(BITE)


func _missed() -> void:
	fish = {}
	if not Tackle.is_lure(bait.id) and rng.randf() < 0.7:
		_use_bait()
		said.emit("It got away with your bait.")
		_to(BACK)
		return
	said.emit("It got away.")
	_settle()
	_to(WAIT)


func _hook() -> void:
	_to(FIGHT)
	tired = 0.0
	tension = 0.35
	_over = 0.0
	_loose = 0.0
	_jump = -1.0
	_aside = 1.0 if rng.randf() < 0.5 else -1.0
	running = float(fish.lb) > 0.4
	_turn = rng.randf_range(0.8, 1.6)
	_kick = 0.02
	_dress_fish()
	Input.start_joy_vibration(0, 0.3, 0.6, 0.2)


## What it pulls with, of what the line holds: 0 to 2.
func strength() -> float:
	var pounds := pow(float(fish.lb), 0.75) * (1.0 + Fish.fight(fish.sp)) * 1.6
	return 2.0 * (1.0 - exp(-pounds / (Tackle.holds(item) * Stars.fit(item) * (1.0 + 0.03 * player.skills.level("fishing"))) / 2.0))


## Seconds until it has no strength left, if one keeps the line tight.
func lasts() -> float:
	return clampf(1.5 + 24.0 * strength() + 1.6 * sqrt(float(fish.lb)), 2.0, 60.0) * (1.0 - 0.03 * player.skills.level("fishing"))


func _fight(delta: float, reels: bool, gives: bool) -> void:
	var p := strength() * lerpf(1.0, 0.25, tired)
	_turn -= delta
	if _turn <= 0.0:
		running = not running and rng.randf() < lerpf(0.95, 0.25, tired) and float(fish.lb) > 0.15
		_turn = rng.randf_range(1.0, 2.4) if running else rng.randf_range(1.2, 3.0) * lerpf(1.0, 1.8, tired)
		if rng.randf() < 0.5:
			_aside = -_aside
		if running and _jump < 0.0 and tired < 0.8 and Fish.shape(fish.sp) in JUMPERS and rng.randf() < 0.35 and _flat(end - _tip()).length() > 5.0:
			_jump = 0.0
			_splash_at(end, 1.0)
	var pull := p * (1.0 if running else 0.32)
	var aim := pull + (0.42 if running else 0.24) if reels and not gives else pull * 0.42 if gives else pull * 0.85
	tension = lerpf(tension, aim, 1.0 - exp(-delta * (3.2 if aim > tension else 5.0)))
	tired = minf(tired + delta * clampf(0.35 + tension, 0.3, 1.3) / lasts(), 1.0)
	player.exert(delta * (0.3 + 1.2 * minf(tension, 1.0)), delta * 1.5, delta * 1.0)
	# Where it goes: away, to the side, or towards the player.
	var off := _flat(end - _tip())
	var far := off.length()
	var out_ := off / maxf(far, 0.01)
	var fast := (0.8 + 2.6 * minf(p, 1.3)) if running else 0.0
	if gives:
		fast *= 1.25
	var comes := float(Tackle.ROD[item.id][2]) * lerpf(1.0, 0.25, clampf(p * (1.0 if running else 0.45), 0.0, 1.0)) if reels and not gives else 0.0
	var step := (out_ * (fast * 0.75 - comes) + out_.orthogonal() * _aside * (0.35 + fast * 0.55) * (1.0 - tired * 0.6)) * delta
	var to := end + Vector3(step.x, 0, step.y)
	var world: WorldStreamer = bullets.streamer
	if Fish.wet(world, world.to_world(to)).is_empty():
		if comes > 0.0 and far < SHORE and Fish.wet(world, world.to_world(end - Vector3(out_.x, 0, out_.y) * 0.4)).is_empty():
			_landed_it()
			return
		_aside = -_aside
		to = end - Vector3(out_.x, 0, out_.y) * comes * delta
		if Fish.wet(world, world.to_world(to)).is_empty():
			to = end
	end = to
	if reels:
		_tick(delta, 1.0)
	elif running:
		_tick(delta, 2.2)                # the drag gives line
	_splash -= delta
	if _splash <= 0.0:
		_splash = rng.randf_range(0.25, 0.7) if running else rng.randf_range(0.7, 1.6)
		_splash_at(end, clampf(sqrt(float(fish.lb)) * 0.18 + (0.15 if running else 0.0), 0.08, 1.0))
	if _jump >= 0.0:
		_jump += delta
		if _jump > 0.9:
			_jump = -1.0
			_splash_at(end, 1.0)
			bullets.noise("paddle", end, -4.0)
	# How it can end.
	_over = _over + delta if tension > 1.0 else 0.0
	_loose = _loose + delta if tension < 0.10 and not reels and float(fish.lb) > 0.15 else 0.0
	if _over > SNAPS:
		_snap()
	elif _loose > SLACK * (1.5 if _has("landing_net") else 1.0):
		said.emit("The %s threw the hook." % _called())
		fish = {}
		_to(BACK)
	elif far > farthest() * 1.9 + 15.0:
		said.emit("It took all of your line.")
		_snap()
	elif _flat(end - _tip()).length() < LIFTS * (1.35 if _has("landing_net") else 1.0) + 0.5 * float(fish["in"]) * FishModel.INCH and (tired > 0.45 or p < 0.45 or _has("landing_net")):
		_landed_it()


func _called() -> String:
	return Fish.name_of(fish.sp).to_lower() if not Fish.legend(fish.sp) else "thing"


## The line breaks: what was on it is gone.
func _snap() -> void:
	var lost := "hook"
	if Tackle.is_lure(bait.id):
		lost = Items.low(Items.title(bait))
		player.carry.take_out(bait)
	else:
		_use_bait()
		player.carry.use("fish_hooks")
	item["line"] = Tackle.line(item) - 1
	said.emit("The line snapped! You lost your %s.%s" % [lost, "" if item.line > 0 else " No line is left on the rod."])
	bullets.noise("squeak", _tip(), -6.0)
	Input.start_joy_vibration(0, 0.8, 0.8, 0.25)
	fish = {}
	tension = 0.0
	choose()
	_to(IDLE)
	_near_hold.pause = 0.05


func _landed_it() -> void:
	_use_bait()
	Stars.use(item, 1.0 + minf(strength(), 1.0))
	Stars.use(player.tool(["landing_net"]))
	_splash_at(end, 0.7)
	bullets.noise("paddle", end, -6.0)
	tension = 0.0
	var sp: String = fish.sp
	var had: Dictionary = log.get(sp, {})
	var best: bool = had.is_empty() or float(fish.lb) > float(had.lb)
	log[sp] = {"n": int(had.get("n", 0)) + 1, "lb": fish.lb if best else had.lb, "in": fish["in"] if best else had["in"], "q": maxi(int(fish.q), int(had.get("q", 0)))}
	player.skills.gain("fishing", 5.0 + (9.0 if had.is_empty() else 0.0) + 4.0 * int(fish.q) + 2.0 * sqrt(float(fish.lb)) + (120.0 if Fish.legend(sp) else 0.0))
	player.mood.cheer(4.0 + 4.0 * int(fish.q) + (4.0 if had.is_empty() else 0.0), 1.5 + 2.0 * int(fish.q) + (25.0 if Fish.legend(sp) else 0.0))
	_to(SHOW)
	caught.emit(fish, had.is_empty(), best)


## Into the bag, or on the ground if it is too heavy; from a boat into its hold.
func keep() -> void:
	var it := fish
	fish = {}
	_to(IDLE)
	_was_down = true
	it["born"] = Foods.clock
	if player.carry.take(it):
		said.emit("You keep the %s." % Items.title(it).to_lower() if not Fish.legend(it.sp) else "You keep it.")
	elif player.vehicle is MotorBoat:
		(player.vehicle as MotorBoat).state.trunk.append(it)
		(player.vehicle as MotorBoat).state.touched = true
		said.emit("It goes into the boat: it is too heavy to carry with the rest.")
	elif player.vehicle != null:
		said.emit("It is too heavy to carry with the rest. It goes back into the water.")
	else:
		main.searcher.stash.put_down(it, player.global_position)
		said.emit("It is too heavy to carry with the rest. It lies at your feet.")
	choose()
	decided.emit(it, true)


func release() -> void:
	if fish.is_empty():
		return
	var it := fish
	fish = {}
	_to(IDLE)
	_splash_at(end, 0.6)
	said.emit("You let it go.")
	player.mood.cheer(0.0, 1.0)
	decided.emit(it, false)


# ------------------------------------------------------------------ line, water, noises

func _reel(delta: float, fast: float) -> void:
	var off := _flat(end - _tip())
	var to := off.normalized() * maxf(off.length() - fast * delta, 0.0)
	end.x = _tip().x + to.x
	end.z = _tip().z + to.y
	if state == BACK:
		end.y = lerpf(end.y, _tip().y - 0.6, minf(delta * 3.0, 1.0))


func _tick(delta: float, fast: float) -> void:
	_click -= delta * fast
	if _click <= 0.0:
		_click = 0.16
		_sound.stream = GunSound.get_sound("reel")
		_sound.pitch_scale = randf_range(0.95, 1.05) * (0.9 + 0.1 * fast)
		_sound.play()


func _splash_at(at: Vector3, much: float) -> void:
	if main == null:
		return
	var ripples: Ripples = main.boats.ripples
	ripples.add(Vector3(at.x, _level, at.z), 0.06 + 0.10 * much, 0.45 + 0.4 * much, 1.4 + much, 0.35 + 0.5 * much, _drift)
	if much > 0.3:
		bullets.puff(Vector3(at.x, _level + 0.03, at.z), Vector3.UP, Color(0.78, 0.85, 0.88), int(5 + 12 * much), 1.0 + 1.6 * much)
	if much > 0.45 or state == FLY:
		bullets.noise("paddle" if much > 0.7 else "drip", at, -12.0 + 8.0 * much)


## Where the line leaves the rod.
func _tip() -> Vector3:
	var g := _near if not player.third_person else _far
	if item.is_empty() or g == null or not g.is_inside_tree():
		return player.global_position + Vector3.UP * 1.6
	return g.global_transform * (Vector3(0, TackleModels.reach(item.id), 0) + _pull)


func shift(by: Vector3) -> void:
	end -= by
	_from -= by


func _show(can: bool, delta: float) -> void:
	super(can, delta)
	if arms.visible:
		# Higher than an axe, so that one sees the hands and the reel.
		arms.global_position += player.camera.global_basis * HIGHER
	var seen := out and can and _raise > 0.3 and not item.is_empty()
	# How high the rod points, and how it bends.
	var to: float = {IDLE: 0.62, CHARGE: 0.62 + 1.5 * smoothstep(0.0, 1.0, minf(_t * 3.0, 1.0)), FLY: lerpf(1.6, 0.25, minf(_t * 6.0, 1.0)), WAIT: 0.38, BITE: 0.30, FIGHT: 0.85 if _down else 0.55, BACK: 0.55, SHOW: 1.05}[state]
	_lift = lerpf(_lift, to, 1.0 - exp(-delta * (18.0 if state == FLY else 8.0)))
	_lean = lerpf(_lean, -0.26 if state == SHOW else 0.08, 1.0 - exp(-delta * 6.0))
	if not seen:
		for n: Node3D in [_line, _float, _shown]:
			n.visible = false
		return
	for g: MeshInstance3D in [_near, _far]:
		var held := (g.get_parent() as Node3D).global_position
		var b := player.camera.global_basis if g == _near else Basis(Vector3.UP, player.global_rotation.y)
		var y := (-b.z * cos(_lift) + b.y * sin(_lift) + b.x * (_lean if g == _near else 0.0)).normalized()
		var x := (b.x - y * b.x.dot(y)).normalized()
		if item.id in ["casting_rod", "lake_rod"]:
			x = -x                           # its reel sits on top
		g.global_transform = Transform3D(Basis(x, y, x.cross(y)), held)
	var g := _near if not player.third_person else _far
	var reach_ := TackleModels.reach(item.id)
	var tip := g.global_transform * Vector3(0, reach_, 0)
	var want := Vector3.ZERO
	if state in [FIGHT, BITE, WAIT, SHOW]:
		var hard: float = clampf(tension, 0.0, 1.1) * 0.42 if state == FIGHT else 0.05 if state == WAIT else 0.12 if state == BITE else clampf(float(fish.get("lb", 0.0)) / Tackle.holds(item), 0.03, 0.8) * 0.30
		var there := (end - tip).normalized() if state != SHOW else Vector3.DOWN
		want = g.global_basis.inverse() * there * hard * reach_ * float(Tackle.ROD[item.id][4])
		want.y = minf(want.y, 0.0) - 0.15 * Vector2(want.x, want.z).length()
	elif state == FLY and _t < 0.2:
		want = Vector3(0, -0.02, 0.10 if x_up() else -0.10) * reach_
	_pull = _pull.lerp(want, 1.0 - exp(-delta * 9.0))
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("pull", _pull)
	tip = _tip()
	_draw_end(tip, delta)


func x_up() -> bool:
	return item.id in ["casting_rod", "lake_rod"]


## What is at the end of the line, and the line.
func _draw_end(tip: Vector3, _delta: float) -> void:
	var lure: bool = not bait.is_empty() and Tackle.is_lure(bait.id)
	var bobs := not lure and _has("bobber")
	var key := "" if bait.is_empty() else String(bait.id) + str(bait.get("v", 0)) if lure else "bobber" if bobs else "worm"
	if key != _float_key:
		_float_key = key
		var kit := FurnitureKit.new()
		if lure:
			TackleModels.draw(kit, bait.id, int(bait.get("v", 0)))
		elif bobs:
			TackleModels.draw(kit, "bobber", 0)
		elif key != "":
			TackleModels._worm(kit, Vector3(-0.02, 0, 0), 0.04, 0.0, Color(0.62, 0.32, 0.28, TackleModels.K.ENAMEL / 255.0))
		_float.mesh = kit.main.mesh() if key != "" else null
		_float.material_override = WorldAssets.loose_material()
	var hangs := tip + Vector3.DOWN * 0.45
	var at := hangs
	var sag := 0.0
	match state:
		FLY: at = _arc(clampf(_t / (0.35 + _flat(end - _from).length() * 0.028), 0.0, 1.0))
		WAIT, BITE:
			at = end
			at.y = _level + (-0.012 if bobs else -0.05 if not lure or bait.id != "topwater_frog" else 0.0) + sin(_time * 2.1) * 0.008
			if state == BITE:
				at.y -= 0.10 + 0.05 * sin(_time * 17.0)
			elif _twitch > 0.0:
				at.y -= 0.03 * absf(sin(_twitch * 18.0))
			sag = 0.55 if not _down else 0.12
		FIGHT:
			at = end
			at.y = _level - 0.10
		BACK: at = end
	_float.visible = key != "" and state != FIGHT and state != SHOW
	if _float.visible:
		var way := _flat(tip - at)
		var turn := Basis(Vector3.UP, atan2(-way.y, way.x)) if lure and state != IDLE else Basis.IDENTITY
		if lure and state in [IDLE, CHARGE]:
			turn = Basis(Vector3.BACK, PI * 0.5)          # it hangs by its nose
		var size := 1.0 if state in [IDLE, CHARGE] else clampf(player.camera.global_position.distance_to(at) / 7.0, 1.0, 4.0)       # (one has to see it out there)
		_float.global_transform = Transform3D(turn.scaled(Vector3.ONE * size), at)
	if not fish.is_empty() and state in [FIGHT, SHOW]:
		at = _draw_fish(tip, at)
	_draw_line(tip, at, sag)


func _dress_fish() -> void:
	var kit := FurnitureKit.new()
	FishModel.draw(kit, fish.sp, float(fish["in"]))
	_shown.mesh = kit.main.mesh()
	_shown.material_override = WorldAssets.loose_material()


## The fish at the line: under the water, in the air when it jumps, and in front of the player. Returns where its mouth is.
func _draw_fish(tip: Vector3, at: Vector3) -> Vector3:
	var long := float(fish["in"]) * FishModel.INCH
	_shown.visible = true
	if state == SHOW:
		# Held up by the line, its side to the eyes; a small one near, a big one farther away.
		var cam := player.camera.global_transform
		var away := clampf(long * 1.25, 0.42, 3.2)
		var right := cam.basis.x
		var ahead := Vector3(-cam.basis.z.x, 0, -cam.basis.z.z).normalized()
		var from := cam.origin
		if player.third_person:
			from = player.eyes()
			ahead = Vector3(-player.global_basis.z.x, 0, -player.global_basis.z.z).normalized()
		var sway := sin(_time * 1.7) * 0.10 + sin(_time * 9.0) * 0.05 * exp(-_t * 0.5)
		var mid := from + ahead * away + right * (-0.16 * away) + Vector3.UP * (-0.02 * away)
		var up := (Vector3.UP + right * sway * 0.35).normalized()
		var out_ := (cam.origin - mid).normalized()
		out_ = (out_ - up * out_.dot(up)).normalized().rotated(up, sway)
		# Its nose is +x, its side +z.
		var show_ := Basis(up, out_.cross(up).normalized(), out_)
		_shown.global_transform = Transform3D(show_, mid)
		return mid + up * long * 0.48
	var off := _flat(end - tip).normalized()
	var way := Vector3(off.x, 0, off.y)
	if not running:
		way = -way
	way = way.rotated(Vector3.UP, 0.7 * _aside * (1.0 if running else -1.0) + sin(_time * 11.0) * 0.12)
	var y := _level - 0.06 - long * 0.10 - 0.25 * (1.0 - tired)
	if _jump >= 0.0:
		var t := _jump / 0.9
		y = _level + sin(t * PI) * clampf(0.35 + long, 0.4, 1.3) - 0.1
		way = (way * 1.0 + Vector3.UP * cos(t * PI) * 1.5).normalized()
	var side := way.cross(Vector3.UP).normalized()
	_shown.global_transform = Transform3D(Basis(way, side.cross(way).normalized(), side), Vector3(end.x, y, end.z))
	return Vector3(end.x, y, end.z) + way * long * 0.48


## A thin ribbon that always faces the camera.
func _draw_line(a: Vector3, b: Vector3, sag: float) -> void:
	_line.visible = true
	_line.global_transform = Transform3D(Basis.IDENTITY, a)
	_strip.clear_surfaces()
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var eye := player.camera.global_position
	var n := 14 if sag > 0.0 else 2
	var drop := minf(sag, maxf(a.y - b.y, 0.0) * 0.45)
	for q in n + 1:
		var t := float(q) / n
		var p := a.lerp(b, t) - Vector3.UP * drop * sin(t * PI)
		var d := (b - a).cross(p - eye).normalized() * clampf(p.distance_to(eye) * 0.0007, 0.0006, 0.02)
		_strip.surface_add_vertex(p - a + d)
		_strip.surface_add_vertex(p - a - d)
	_strip.surface_end()


# ------------------------------------------------------------------ on the disk

func save() -> Dictionary:
	return {"log": log, "bait": _kind}


func restore(was: Dictionary) -> void:
	log = {}
	var kept: Dictionary = was.get("log", {})
	for sp: String in kept:
		if Fish.has(sp) and kept[sp] is Dictionary:
			log[sp] = {"n": int(kept[sp].get("n", 1)), "lb": float(kept[sp].get("lb", 0.0)), "in": float(kept[sp].get("in", 0.0)), "q": int(kept[sp].get("q", 0))}
	_kind = String(was.get("bait", ""))


## How many of the real kinds they have caught.
func kinds() -> int:
	return log.keys().filter(func(sp): return not Fish.legend(sp)).size()
