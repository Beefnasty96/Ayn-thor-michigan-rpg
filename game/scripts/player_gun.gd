class_name PlayerGun
extends Node3D
## The gun in the player's hands, whichever it is (see Guns): aiming, the trigger, recoil, reloading, and how it all looks in first and
## third person. The bullets themselves fly in bullets.gd. What is in the gun is written in its item, nowhere else.
##   RT / left mouse   fire                 LT / right mouse   aim
##   B / R             the next sensible thing: a fuller magazine, single rounds into the gun, or rounds into empty magazines
##   hold D-pad right / B key   single shots, bursts, full auto
##   D-pad up, down / wheel while aiming   the power of a scope

const HIP := Vector3(0.095, -0.125, -0.33)     ## where a pistol is on screen, from the eyes, meters
const HIP_LONG := Vector3(0.085, -0.150, -0.215)
const DOWN := Vector3(0.10, -0.42, -0.30)      ## put away
const FOV := 75.0
const FOV_AIM := 55.0
const RELOAD_IN := 0.72              ## how far through the reload of a pistol the new magazine is in
const FILL := 0.42                   ## seconds for every round into a magazine
const SPREAD := 0.0061               ## radians: how wide buckshot scatters from a modified choke, standard deviation

signal fired
signal said(text: String)

var player: Player
var bullets: Bullets
var item := {}                       ## the gun, one of the things in carry.list, or {}
var out := true                      ## in the hands, not put away
var aim := 0.0                       ## 0 at the hip, 1 with the sights before the eye
var reloading := false
var pushing := false                 ## the free hand shoves a zombie away, see PlayerHands
var _took := Stars.MID               ## how good the round is they took out of a box last
var filling := false                 ## rounds go into magazines
var zoom := 0.0                      ## what power the scope is set to
var arms: Character                  ## first person
var near: GunModel
var far: GunModel                    ## in third person
var rounds: int:                     ## in the magazine
	get:
		return Guns.left(item.get("mag", {}))
	set(n):
		if not item.is_empty() and not (item.get("mag", {}) as Dictionary).is_empty():
			item.mag["in"] = []
			Guns.push(item.mag, _common(), n)
var chamber: bool:
	get:
		return String(item.get("chamber", "")) != ""
	set(on):
		if not item.is_empty():
			item["chamber"] = _common() if on else ""
var _near_hold: HoldLayer
var _far_hold: HoldLayer
var _near_hands: GunHands
var _far_hands: GunHands
var _in_hand: Transform3D            ## the gun in the arms' skeleton when aiming
var _zero := {}                      ## load -> [with the sights, from the hip]: how far up the barrel points
var _raise := 1.0
var _since := 10.0
var _kick := Vector2.ZERO            ## recoil: how far it turned up (radians) and slid back (meters)
var _kick_speed := Vector2.ZERO
var _view_kick := 0.0
var _sway := Vector2.ZERO
var _time := 0.0
var _step := 0.0
var _hold_fire := false
var _burst := 0                      ## shots still to come of a burst
var _act := ""                       ## what the hands do with a long gun: "mag", "cycle", "open", "shell", "close", "rack"
var _at := 0.0                       ## how far through it, 0 to 1
var _long_for := 1.0                 ## seconds
var _did := {}                       ## what of it has happened
var _off := 0.0                      ## how far it is held away from the face while a hand works the bolt
var _open := false                   ## the bolt stands open for loading
var _next_mag := {}                  ## what goes in
var _fill_left := 0.0
var _alert := 0.0                    ## third person: how long the gun stays up after a shot
var _raised := 0.0
var _shot_sound: AudioStreamPlayer
var _click: AudioStreamPlayer
var _light: OmniLight3D
var _laser: MeshInstance3D
var _beam: MeshInstance3D
var _look := ""                      ## what the models were last made for


func setup(p: Player, b: Bullets) -> void:
	player = p
	bullets = b
	p.gun = self
	item = Guns.fresh("pistol")
	item.mag = Guns.full_mag("mag_1911", "ammo_45")
	item.chamber = "ammo_45"
	_shot_sound = _speaker("shot", -3.0)
	_shot_sound.max_polyphony = 6
	_click = _speaker("dry", -10.0)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.72, 0.38)
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_laser = _dot_of_light(0.012)
	_beam = _line_of_light()
	GunSound.prepare(["shot_9", "shot_22", "shot_556", "shot_308", "shot_12", "shot_quiet", "shot_quiet_22", "pump", "bolt_open", "bolt_close", "round", "shell"])
	dress()


func _speaker(sound: String, db: float) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = GunSound.get_sound(sound)
	s.volume_db = db
	add_child(s)
	return s


func _say(sound: String) -> void:
	_click.stream = GunSound.get_sound(sound)
	_click.play()


func _common() -> String:
	var l := Guns.next_load(item)
	return l if l != "" else Guns.plain_load(Guns.ALL[item.id].cal)


# ------------------------------------------------------------------ which gun

## Another gun into the hands, one of the things the player carries. {}: none is left.
func wield(gun: Dictionary) -> void:
	if is_same(gun, item):
		refresh()
		return
	_stop()
	item = gun
	_since = 10.0
	aim = 0.0
	_open = false
	if item.is_empty():
		out = false
		return
	_fit()


## After somebody changed its parts.
func refresh() -> void:
	if not item.is_empty() and _look != _looks():
		_stop()
		_fit()


func _looks() -> String:
	return str([item.id, item.get("parts"), (item.get("mag", {}) as Dictionary).get("id", ""), item.get("paint", 0)])


## Get the arms and the body to hold the gun, again after the player changed bodies.
func dress() -> void:
	if arms != null:
		arms.queue_free()
	arms = Character.create(player.body.kind, player.body.outfit)
	arms.only_arms()
	add_child(arms)
	arms.top_level = true
	_near_hold = HoldLayer.on(arms)
	_near_hold.weight = 1.0
	_near_hold.hold("pistol_aim")
	_near_hands = GunHands.on(arms, _near_hold)
	_far_hold = HoldLayer.on(player.body)
	_far_hold.hold("pistol_ready")
	_far_hands = GunHands.on(player.body, _far_hold)
	near = null
	far = null
	if not item.is_empty():
		_fit()


## Models for the gun as it is now, in both pairs of hands.
func _fit() -> void:
	_look = _looks()
	_zero = {}
	for m: GunModel in [near, far]:
		if is_instance_valid(m):
			(m.get_parent() if m.get_parent() is BoneAttachment3D else m).queue_free()
	near = _model_for(arms, _near_hands, true)
	far = _model_for(player.body, _far_hands, false)
	if Guns.long(item):
		_in_hand = arms.transform.affine_inverse() * _skeleton_in(arms) * _near_hands.gun
	else:
		_in_hand = arms.transform.affine_inverse() * _skeleton_in(arms) * _near_hold.place_in("pistol_aim", "weapon_r")
	zoom = 0.0
	if near.optic.has("optic"):
		zoom = near.optic.optic[0] if near.optic.optic is Array else float(near.optic.optic)


func _model_for(c: Character, hands: GunHands, in_hand: bool) -> GunModel:
	var m := GunModel.create(item, in_hand)
	hands.weight = 0.0
	hands.model = null
	if not Guns.long(item):
		var a := BoneAttachment3D.new()
		a.bone_name = "weapon_r"
		c.skeleton.add_child(a)
		a.add_child(m)
		return m
	c.skeleton.add_child(m)
	hands.model = m
	hands.grip = m.right
	# The butt goes to the shoulder, the barrel straight ahead (a body looks along +z).
	var turn := Basis(Vector3.UP, PI)
	var to := hands.shoulder() + Vector3(0.075, 0.04, 0.075)
	hands.gun = Transform3D(turn, to - turn * m.butt)
	# Carried: across the body, the muzzle down to the left.
	var carried := turn * Basis.from_euler(Vector3(-0.55, 0.62, 0.0))
	hands.low = Transform3D(carried, to + Vector3(0.035, -0.225, 0.05) - carried * m.butt)
	hands.left = _left_hand(hands, m, 0.0)
	hands.left_curl = m.left.get("how", "under")
	return m


## The left hand on the fore-end, or on the grip under it.
func _left_hand(hands: GunHands, m: GunModel, pump: float) -> Transform3D:
	var at: Vector3 = m.left.at + Vector3(0, 0, 0.085 * pump if m.left.get("pump", false) else 0.0)
	if m.left.how == "fist":
		return hands.hand("l", at - Vector3(0.015, 0, 0) , Vector3(0.25, 0.05, -1.0), Vector3(1.0, 0.0, 0.25))
	return hands.hand("l", at, Vector3(0.72, -0.1, -0.72), Vector3(0.28, 1.0, 0.1))


func _skeleton_in(c: Character) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = c.skeleton
	while n != c:
		t = n.transform * t
		n = n.get_parent()
	return c.transform * t


func usable() -> bool:
	return player.vehicle == null and player.hauling == null and not player.flying and not player.climbing() and not player.placing


func loaded() -> int:
	return Guns.loaded(item) if not item.is_empty() else 0


## Take it out or put it away.
func put(in_hands: bool) -> void:
	out = in_hands and not item.is_empty()
	_stop()


## Whatever the hands were doing is over.
func _stop() -> void:
	reloading = false
	filling = false
	_act = ""
	_burst = 0
	_next_mag = {}
	if _near_hold != null:
		_near_hold.rate = 1.0
		_far_hold.rate = 1.0
		_near_hold.hold("pistol_aim", 0.05)


## The left hand lets go of the gun and pushes.
func push(rate: float) -> void:
	if filling or _act != "" and _act != "cycle":
		_stop()
	pushing = true
	for h: HoldLayer in [_near_hold, _far_hold]:
		h.hold("pistol_shove", 0.06, true)
		h.rate = rate


## Single shots, bursts, full auto: what the gun has.
func next_mode() -> void:
	if item.is_empty() or not out:
		return
	var m: Array = Guns.ALL[item.id].modes
	if m.size() < 2:
		return
	item["mode"] = (int(item.get("mode", 0)) + 1) % m.size()
	_say("dry")
	said.emit({Guns.SEMI: "Single shots", Guns.AUTO: "Full auto", Guns.BURST: "Bursts of three"}[Guns.mode(item)])


# ------------------------------------------------------------------ loading

## Magazines that fit, the fullest first.
func spares() -> Array:
	var all := player.carry.every().filter(func(it): return Guns.is_mag(it.id) and Guns.fits(it.id, item) and (it.id.begins_with("mag_r700") == (item.id == "rem_700"))) if player.carry != null else []
	all.sort_custom(func(a, b): return Guns.left(a) > Guns.left(b))
	return all


## Loose rounds of one kind that the player carries.
func loose(load_: String) -> int:
	var n := 0
	for it: Dictionary in player.carry.every() if player.carry != null else []:
		if it.id == load_:
			n += int(it.get("rounds", Guns.LOADS[load_].box)) * int(it.get("n", 1))
	return n


## What the gun would be loaded with now: what the player chose for it, or what there is most of.
func choice() -> String:
	var want := String(item.get("want", ""))
	if want != "" and loose(want) > 0:
		return want
	var best := ""
	var most := 0
	for l: String in Guns.LOADS:
		if Guns.LOADS[l].cal == Guns.ALL[item.id].cal and loose(l) > most:
			most = loose(l)
			best = l
	return best


## One round out of the boxes.
func _take_round(load_: String) -> bool:
	var boxes := player.carry.every().filter(func(it): return it.id == load_)
	boxes.sort_custom(func(a, b): return Stars.of(a) > Stars.of(b))      # the best first
	for it: Dictionary in boxes:
		_took = Stars.of(it)
		var n := int(it.get("rounds", Guns.LOADS[load_].box)) - 1
		it["rounds"] = n
		if n <= 0:
			if int(it.get("n", 1)) > 1:
				it.n = int(it.n) - 1
				it.rounds = Guns.LOADS[load_].box
			else:
				player.carry.take_out(it)
		return true
	return false


## B: whatever makes sense next.
func reload() -> void:
	if not out or item.is_empty() or pushing or not usable():
		return
	if filling:
		_end_fill()
		return
	if reloading or _act != "":
		return
	if Guns.tube(item):
		var room := Guns.holds(item, item.mag) - rounds
		if room > 0 and choice() != "":
			reloading = true
			_begin("open" if item.id == "rem_700" else "shell")
		elif not chamber and rounds > 0:
			_begin("cycle")
		elif room > 0:
			_no("No %s rounds left." % Guns.CALIBERS[Guns.ALL[item.id].cal].n)
		return
	var best: Dictionary = spares().front() if not spares().is_empty() else {}
	var have: Dictionary = item.get("mag", {})
	if not best.is_empty() and (Guns.left(best) > Guns.left(have) or have.is_empty()):
		_next_mag = best
		reloading = true
		_new_mag()
	elif not chamber and Guns.left(have) > 0:
		_begin("rack")
	elif choice() != "" and (not have.is_empty() or not spares().is_empty()) and _to_fill() != {}:
		filling = true
		_fill_left = 0.6
		_say("mag_out")
	elif not chamber or Guns.left(have) < Guns.holds(item, have):
		_no("No magazine for it." if have.is_empty() else "No %s rounds left." % Guns.CALIBERS[Guns.ALL[item.id].cal].n)


func _no(why: String) -> void:
	_say("dry")
	said.emit(why)


func _new_mag() -> void:
	if Guns.long(item):
		_begin("mag")
		return
	_did = {}
	var rate := player.able.reload_rate() / Guns.factor(item, "reload")
	_near_hold.hold("pistol_reload", 0.05)
	_far_hold.hold("pistol_reload", 0.15)
	_near_hold.rate = rate
	_far_hold.rate = rate
	_say("mag_out")


## The old magazine into the pocket, the new one into the gun.
func _swap() -> void:
	var old: Dictionary = item.get("mag", {})
	if player.carry != null:
		player.carry.take_out(_next_mag)
	item["mag"] = _next_mag
	_next_mag = {}
	if not old.is_empty() and player.carry != null:
		player.carry.list.append(old)
		player.carry.tell()
	if _look != _looks():
		_models_change()


func _models_change() -> void:
	_look = _looks()
	near.change(item)
	far.change(item)


func _end_reload() -> void:
	reloading = false
	_near_hold.hold("pistol_aim", 0.05)
	_near_hold.rate = 1.0
	_far_hold.rate = 1.0
	player.skills.gain("reloading", 5.0)


## The next magazine with room in it: the one in the gun first. {} if all are full.
func _to_fill() -> Dictionary:
	var have: Dictionary = item.get("mag", {})
	for m: Dictionary in ([have] if not have.is_empty() else []) + spares():
		if Guns.left(m) < int(Guns.MAGS[m.id].holds):
			return m
	return {}


func _fill(delta: float) -> void:
	if not usable() or not out or Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("aim") or player.sprinting:
		_end_fill()
		return
	_fill_left -= delta
	if _fill_left > 0.0:
		return
	var m := _to_fill()
	var l := choice()
	if m.is_empty() or l == "" or not _take_round(l):
		_end_fill()
		return
	Guns.push(m, l, 1, _took)
	_say("round")
	_fill_left = FILL / player.able.reload_rate()
	player.skills.gain("reloading", 0.25)


func _end_fill() -> void:
	filling = false
	player.carry.tell()
	# A gun without a magazine gets one now.
	if (item.get("mag", {}) as Dictionary).is_empty() and not spares().is_empty():
		_next_mag = spares()[0]
		reloading = true
		_new_mag()
	elif not chamber and rounds > 0:
		_begin("rack")
	else:
		_say("mag_in")


## How far the magazine that is being filled is: [rounds, room for].
func fill_state() -> Array:
	var m := _to_fill()
	return [Guns.left(m), int(Guns.MAGS[m.id].holds)] if not m.is_empty() else [0, 0]


# ------------------------------------------------------------------ shooting

func _pause() -> float:
	return float(Guns.ALL[item.id].rate) * (Guns.factor(item, "pull") if Guns.mode(item) == Guns.SEMI else 1.0)


## Pull the trigger once. False if nothing left the barrel.
func shoot() -> bool:
	if not out or item.is_empty() or not usable() or pushing or _raise < 0.9 or _since < _pause():
		return false
	if _act == "shell" and chamber:      # enough shells for now
		_stop()
	if reloading or filling or _act != "":
		return false
	if not chamber:
		if Guns.by_hand(item) and rounds > 0:
			_begin("cycle")
		elif not _hold_fire or _burst == 0:
			_say("dry")
		_burst = 0
		return false
	var what: String = item.chamber
	if not Stars.still and randf() < Guns.dud_chance(item):
		_dud()
		return false
	var load_: Dictionary = Guns.LOADS[what]
	var jams := not Stars.still and randf() < Guns.jam_chance(item)
	var scatters := Guns.moa(item, what)
	if Guns.by_hand(item) or jams:
		item.chamber = ""
		item.erase("cq")
	else:
		Guns.feed(item)
	Stars.use(item)
	_since = 0.0
	_alert = 2.5
	var from := muzzle()
	var way := _barrel(from.origin, what)
	# No two rounds or squeezes are the same. A match trigger moves the gun less.
	var steady := player.able.shaking() * Guns.factor(item, "sway")
	var loose_ := scatters * 0.0001454 + ((1.0 - aim) * (0.007 if not _has_laser() else 0.0035) + (0.0025 if player.third_person else 0.0)) * steady
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	way = way.rotated(side, randfn(0.0, loose_)).rotated(up, randfn(0.0, loose_))
	var speed := randfn(1.0, 0.012) * Guns.speed(what, Guns.inches(item))
	var pellets: Array = load_.get("pellets", [1, 1])
	var shot := []
	var wide := SPREAD * Guns.factor(item, "pattern") if pellets[0] > 1 else 0.0
	for _k in int(pellets[0]):
		var w := way
		if wide > 0.0:
			w = way.rotated(side, randfn(0.0, wide)).rotated(up, randfn(0.0, wide))
		shot.append(w * speed + player.velocity)
	bullets.volley(from.origin, shot, player, what, Guns.loud(item))
	if Guns.by_hand(item):
		item["spent"] = true             # its case stays in until the action opens
	else:
		_eject()
	_report()
	# Newton seconds against the weight of the gun, held below the barrel: the muzzle climbs, then settles.
	var hard := Guns.kick(item, what)
	_kick_speed += Vector2(hard * randf_range(0.91, 1.09) * lerpf(1.15, 1.0, aim), minf(Guns.impulse(what, Guns.inches(item)) * (0.44 if not Guns.long(item) else 0.13), 2.6))
	_view_kick += minf(hard / 6.8 * 0.9, 1.6)
	player.nudge(Vector2(randf_range(-0.00045, 0.00045), 0.0016) * hard)
	fired.emit()
	# Holding on to it isn't nothing either.
	var strain := clampf(hard / 6.8, 0.1, 1.6)
	player.exert(0.35 * strain, 0.5)
	player.strain(0.22 * strain, {"hand_r": 1.0, "forearm_r": 1.0, "upper_arm_r": 0.6, "hand_l": 0.7, "forearm_l": 0.7}, "aiming")
	if jams and rounds > 0:
		_burst = 0
		_no("It jammed. Reload to clear it.")
	return true


## The hammer falls on a round that doesn't go off: out with it. A pump or a bolt goes on by itself, everything else has to be racked.
func _dud() -> void:
	item.chamber = ""
	item.erase("cq")
	_since = 0.0
	_burst = 0
	_say("dry")
	if Guns.by_hand(item):
		item["spent"] = true
		_no("A dud.")
	else:
		_no("A dud. Reload to clear it.")


func _report() -> void:
	var cal: String = Guns.ALL[item.id].cal
	var quiet := Guns.quiet(item)
	_shot_sound.stream = GunSound.get_sound(("shot_quiet_22" if cal == "22" else "shot_quiet") if quiet else String(Guns.CALIBERS[cal].sound))
	_shot_sound.volume_db = (-9.0 if cal != "22" else -14.0) if quiet else {"22": -11.0, "9mm": -4.0, "45": -3.0}.get(cal, -1.0)
	_shot_sound.pitch_scale = randf_range(0.97, 1.03)
	_shot_sound.play()


func _eject() -> void:
	var m := far if player.third_person else near
	var t := (far.global_transform if player.third_person else player.camera.global_transform * _on_screen()) * m.port
	bullets.eject(t.orthonormalized(), player.velocity, String(Guns.CALIBERS[Guns.ALL[item.id].cal].case) if item.id != "pistol" else "")


## The end of the barrel in the world.
func muzzle() -> Transform3D:
	if player.third_person:
		var t := far.global_transform * Transform3D(Basis.IDENTITY, far.muzzle)
		# While the arms are still coming up, shoot from where the gun is going to be.
		var up := _raised > 0.95 and _far_hands.weight > 0.95 if Guns.long(item) else _far_hold.move == "pistol_aim" and _far_hold._fade >= 1.0
		if _far_hold.weight < 0.95 or not up:
			var c := player.camera.global_basis
			t = Transform3D(c, player.eyes() + c * Vector3(0.05, -0.12, -0.7))
		return t
	return player.camera.global_transform * _on_screen() * Transform3D(Basis.IDENTITY, near.muzzle)


## How far up the barrel points for this load: [with the sights, from the hip].
func _zeros(load_: String) -> Array:
	if not _zero.has(load_):
		var far_ := float(Guns.ALL[item.id].zero) * Ballistics.YARD * (2.0 if zoom >= 3.0 and item.id == "rem_700" else 1.0)
		var v := Guns.speed(load_, Guns.inches(item))
		_zero[load_] = [Ballistics.elevation(near.sight.x - near.bore.y, far_, v, load_), Ballistics.elevation(0.0, far_, v, load_)]
	return _zero[load_]


## Which way a bullet leaves: along the sights when aiming with them, or else toward the crosshair.
func _barrel(from: Vector3, load_: String) -> Vector3:
	var cam := player.camera.global_transform
	if aim > 0.95 and not player.third_person:
		var g := (cam * _on_screen()).basis.orthonormalized()
		return -g.z.rotated(g.x, _zeros(load_)[0])
	var way := (aim_point() - from).normalized()
	return way.rotated(way.cross(Vector3.UP).normalized(), _zeros(load_)[1])


## What is under the crosshair.
func aim_point() -> Vector3:
	var cam := player.camera.global_transform
	var a := cam.origin
	if player.third_person:              # nothing between the camera and the player
		a -= cam.basis.z * a.distance_to(player.eyes())
	var b := a - cam.basis.z * 150.0
	var hit := bullets.ray(a, b, [player.get_rid()])
	if not hit.is_empty():
		b = hit.position
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		for part in z.passes(a, b):
			if a.distance_to(part.enter) < a.distance_to(b):
				b = part.enter
	return b if a.distance_to(b) > 1.5 else a - cam.basis.z * 1.5


# ------------------------------------------------------------------ what the hands do with a long gun

func _begin(what: String) -> void:
	_act = what
	_at = 0.0
	_did = {} if chamber else {"need": true}
	var easy := player.able.reload_rate()
	var slow := Guns.factor(item, "reload")
	match what:
		"mag":
			_long_for = 2.3 / easy * slow
		"shell":
			_long_for = (0.62 if item.id == "rem_870" else 0.72) / easy * slow
		"cycle":
			_long_for = (0.52 if item.id == "rem_870" else 1.05) * Guns.factor(item, "pull") / sqrt(easy)
		_:
			_long_for = 0.6 / easy


func _once(what: String, from: float) -> bool:
	if _at >= from and not _did.has(what):
		_did[what] = true
		return true
	return false


static func _seg(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


## Goes on with it, and returns how everything stands: {"bolt", "lift", "pump", "charge", "mag", "hand", "tilt": Vector3, "left": [[where, how much], ...], "right": [...], "slide"}
func _work(delta: float) -> Dictionary:
	var s := {}
	if _act == "":
		if _open:
			s = {"lift": 1.0, "bolt": 1.0}
		return s
	_at += delta / _long_for
	var t := minf(_at, 1.0)
	var bag := Vector3(-0.10, -0.40, 0.12)
	match _act:
		"mag":
			var need: bool = _did.has("need")      # nothing in the chamber: the bolt has to go
			var away := _seg(t, 0.12, 0.28) * (1.0 - _seg(t, 0.36, 0.56))
			s["tilt"] = Vector3(0.16, 0.05, 0.42) * _seg(t, 0.0, 0.14) * (1.0 - _seg(t, 0.62, 0.86))
			var off := Vector3(0.02, -0.10, 0.02).lerp(bag, _seg(away, 0.25, 1.0)) * _seg(away, 0.0, 0.5)
			s["mag"] = off if away < 0.97 else null
			var on_mag := _seg(t, 0.0, 0.11) * (1.0 - _seg(t, 0.62, 0.72))
			s["left"] = ["mag", on_mag, off]
			if _once("out", 0.11):
				_say("mag_out")
			if _once("swap", 0.33):
				_swap()
			if _once("in", 0.57):
				_say("mag_in")
			if need:
				# The bolt was open: let it go.
				if item.id in ["ruger_1022", "rem_700"]:
					var on_bolt := _seg(t, 0.64, 0.72) * (1.0 - _seg(t, 0.90, 0.98))
					s["right"] = ["bolt", on_bolt]
					var back := _seg(t, 0.72, 0.79) * (1.0 - _seg(t, 0.82, 0.88))
					s["bolt"] = maxf(back, 0.0)
					s["lift"] = _seg(t, 0.68, 0.73) * (1.0 - _seg(t, 0.87, 0.91))
				else:
					s["left"] = ["catch", _seg(t, 0.66, 0.74) * (1.0 - _seg(t, 0.80, 0.92)), Vector3.ZERO] if t > 0.66 else s.left
				if _once("home", 0.84):
					Guns.feed(item)
					_say("slide")
			if _at >= (1.0 if need else 0.90):
				_act = ""
				_end_reload()
		"rack", "cycle":
			if item.id == "rem_870":
				var back := _seg(t, 0.0, 0.42) * (1.0 - _seg(t, 0.52, 0.95))
				s["pump"] = back
				s["bolt"] = back
				if _once("open", 0.36):
					_say("pump")
					_cycle_eject()
			elif item.id == "rem_700":
				var on_bolt := _seg(t, 0.0, 0.16) * (1.0 - _seg(t, 0.84, 1.0))
				s["right"] = ["bolt", on_bolt]
				s["lift"] = _seg(t, 0.16, 0.28) * (1.0 - _seg(t, 0.72, 0.82))
				s["bolt"] = _seg(t, 0.28, 0.44) * (1.0 - _seg(t, 0.52, 0.72))
				s["tilt"] = Vector3(0.0, -0.02, 0.10) * _seg(t, 0.1, 0.3) * (1.0 - _seg(t, 0.7, 0.95))
				if _once("lift", 0.2):
					_say("bolt_open")
				if _once("open", 0.42):
					_cycle_eject()
				if _once("shut", 0.66):
					_say("bolt_close")
			elif Guns.long(item):
				var back := _seg(t, 0.25, 0.55) * (1.0 - _seg(t, 0.62, 0.74))
				if item.id == "ruger_1022":
					s["right"] = ["bolt", _seg(t, 0.0, 0.25) * (1.0 - _seg(t, 0.8, 1.0))]
				else:
					s["charge"] = back
					s["right"] = ["bolt", _seg(t, 0.0, 0.25) * (1.0 - _seg(t, 0.8, 1.0))]
				s["bolt"] = back
				if _once("shut", 0.70):
					_say("slide")
			else:                        # a pistol: the slide back and home
				s["slide"] = _seg(t, 0.2, 0.55) * (1.0 - _seg(t, 0.62, 0.72))
				if _once("shut", 0.66):
					_say("slide")
			if _once("up", 0.74) and not chamber:
				Guns.feed(item)
			if _at >= 1.0:
				_act = ""
		"open":
			s["right"] = ["bolt", _seg(t, 0.0, 0.3)]
			s["lift"] = _seg(t, 0.3, 0.55)
			s["bolt"] = _seg(t, 0.55, 0.95)
			if _once("lift", 0.35):
				_say("bolt_open")
			if _at >= 1.0:
				if chamber:              # the round in it comes out, back into the magazine
					Guns.push(item.mag, item.chamber, 1, int(item.get("cq", Stars.MID)))
					item.chamber = ""
					item.erase("cq")
				else:
					_cycle_eject()
				_open = true
				_begin("shell")
		"shell":
			var into := _seg(t, 0.18, 0.60)
			var gone := _seg(t, 0.78, 1.0)
			s["tilt"] = Vector3(0.10, 0.05, 0.30) if item.id == "rem_870" else Vector3(-0.05, 0.0, -0.18)
			if _open:
				s["lift"] = 1.0
				s["bolt"] = 1.0
			var from := bag
			var over := Vector3(-0.03, 0.09, 0.0) if _open else Vector3(0.0, -0.06, 0.03)
			var off := from.lerp(over, into).lerp(Vector3.ZERO, _seg(t, 0.55, 0.76)).lerp(from, gone)
			s["left"] = ["load", 1.0, off]
			s["hand"] = off if t < 0.76 else null
			if _once("in", 0.72):
				var l := choice()
				if l != "" and _take_round(l):
					Guns.push(item.mag, l, 1, _took)
					_say("shell")
					player.skills.gain("reloading", 1.0)
			if _at >= 1.0:
				var more := choice() != "" and rounds < Guns.holds(item, item.mag) and usable() and not Input.is_action_pressed("fire") and not player.sprinting
				if more:
					_begin("shell")
				else:
					_open = false
					player.carry.tell()
					if item.id == "rem_700":
						_begin("close")
					elif not chamber:
						_begin("cycle")
						_did["open"] = true
					else:
						_act = ""
					reloading = false
		"close":
			s["right"] = ["bolt", 1.0 - _seg(t, 0.75, 1.0)]
			s["bolt"] = 1.0 - _seg(t, 0.05, 0.45)
			s["lift"] = 1.0 - _seg(t, 0.45, 0.70)
			if _once("shut", 0.40):
				_say("bolt_close")
			if _once("up", 0.45) and not chamber:
				Guns.feed(item)
			if _at >= 1.0:
				_act = ""
	return s


## The empty case out, once for every shot.
func _cycle_eject() -> void:
	if item.has("spent"):
		item.erase("spent")
		_eject()


## Where a hand is that isn't at its place, in the gun's space.
func _place(hands: GunHands, m: GunModel, which: String, off: Vector3) -> Transform3D:
	match which:
		"mag":
			return hands.hand("l", m.mag_at + off + Vector3(-0.012, 0.01, 0.0), Vector3(0.35, -0.10, -1.0), Vector3(1.0, 0.25, 0.3))
		"catch":
			return hands.hand("l", GunModel.spot("ar", 64, 18, -20) + Vector3(-0.004, 0, 0), Vector3(0.1, 0.45, -1.0), Vector3(1.0, 0.0, 0.1))
		"load":
			if _open:                    # from above
				return hands.hand("l", m.load_at + off + Vector3(-0.02, 0.03, 0.02), Vector3(0.75, -0.25, -0.5), Vector3(0.3, -1.0, 0.0))
			return hands.hand("l", m.load_at + off + Vector3(0.0, -0.02, 0.0), Vector3(0.45, 0.1, -0.9), Vector3(0.2, 1.0, 0.1))
	return hands.at_grip()


func _bolt_hand(hands: GunHands, m: GunModel, s: Dictionary) -> Transform3D:
	var at := m.bolt_at
	match item.id:
		"rem_700":
			var turn := Basis(Vector3.BACK, float(s.get("lift", 0.0)) * 1.15)
			var axis := Vector3(0, 0.014, 0)
			at = axis + turn * (at - axis) + Vector3(0, 0, 0.098 * float(s.get("bolt", 0.0)))
			return hands.hand("r", at + Vector3(0.012, 0.012, 0.012), Vector3(-0.35, 0.1, -1.0), Vector3(-0.6, -0.8, 0.0))
		"ruger_1022":
			at += Vector3(0, 0, 0.036 * float(s.get("bolt", 0.0)))
			return hands.hand("r", at + Vector3(0.012, 0.0, 0.0), Vector3(-0.3, 0.1, -1.0), Vector3(-1.0, -0.2, 0.0))
	at += Vector3(0, 0, 0.075 * float(s.get("charge", 0.0)))
	return hands.hand("r", at + Vector3(0.0, 0.012, 0.0), Vector3(-0.3, 0.0, -1.0), Vector3(-0.2, -1.0, 0.0))


## Both hands of one body, by what is going on.
func _set_hands(hands: GunHands, m: GunModel, s: Dictionary) -> void:
	var tilt: Vector3 = s.get("tilt", Vector3.ZERO)
	hands.moved = Transform3D(Basis.from_euler(tilt), Vector3(0.0, 0.0, 0.0))
	var place := _left_hand(hands, m, s.get("pump", 0.0))
	hands.left_curl = m.left.how
	if s.has("left"):
		place = place.interpolate_with(_place(hands, m, s.left[0], s.left[2]), s.left[1])
		if s.left[1] > 0.5:
			hands.left_curl = {"mag": "round", "catch": "flat", "load": "round"}[s.left[0]]
	hands.left = place
	hands.right_away = 0.0
	if s.has("right"):
		hands.right = _bolt_hand(hands, m, s)
		hands.right_away = s.right[1]
	hands.left_on = move_toward(hands.left_on, 0.0 if pushing else 1.0, 0.12)


# ------------------------------------------------------------------ on the screen

## The gun from the eyes, with everything that moves it.
func _on_screen() -> Transform3D:
	var up := smoothstep(0.0, 1.0, _raise)
	var ads := smoothstep(0.0, 1.0, aim)
	var long := Guns.long(item)
	var sighted := Vector3(0.0, -near.sight.x, -near.eye - near.sight.y) if near != null else Vector3.ZERO
	var at := DOWN.lerp((HIP_LONG if long else HIP).lerp(sighted, ads), up)
	var turn := Vector3(_sway.y, _sway.x, 0.0)
	turn += Vector3(-0.9 * (1.0 - up), 0, 0) + (Vector3(0.004, 0.030, 0.02) if long else Vector3(0.012, 0.035, 0.03)) * (1.0 - ads) * up
	# Steps.
	var moving := Vector2(player.velocity.x, player.velocity.z).length() if player.is_on_floor() else 0.0
	var bob := clampf(moving / Player.SPRINT_SPEED, 0.0, 1.0) * lerpf(1.0, 0.18, ads)
	at += Vector3(sin(_step) * 0.012, -absf(cos(_step)) * 0.014, 0) * bob
	if player.sprinting and _since > 0.4:
		at += Vector3(-0.02, -0.03, 0.03) * bob
		turn += Vector3(-0.25, 0.2, 0.05) * bob * (1.8 if long else 1.0)
	if pushing:                          # up to where one sees it: both hands are low in that move
		var t := _near_hold.time / _near_hold.length()
		at += (Vector3(-0.05, 0.14, -0.10) if not long else Vector3(0.05, -0.02, 0.05)) * smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.75, t)
	if filling:
		at += Vector3(0.0, -0.12, 0.0) * minf(1.0, _time)
		turn += Vector3(-0.35, 0.25, 0.2)
	at += Vector3(-0.045, -0.02, -0.15) * smoothstep(0.0, 1.0, _off)
	turn.x += _kick.x
	at += Vector3(0, _kick.x * 0.05, _kick.y)
	return Transform3D(Basis.from_euler(turn), at)


## Is the eye behind a scope that magnifies? Then ScopeView draws what it sees.
func scoped() -> bool:
	return zoom > 1.0 and aim > 0.93 and out and not player.third_person and usable() and not item.is_empty() and not reloading


## Where the reticle stands from the middle of the picture, in radians: the hands are never quite still.
func wander() -> Vector2:
	return Vector2(_sway.x, _sway.y + _kick.x)


func change_zoom(by: int) -> void:
	if near == null or not near.optic.get("optic") is Array:
		return
	var range_: Array = near.optic.optic
	zoom = clampf(zoom * (1.35 if by > 0 else 1.0 / 1.35), range_[0], range_[1])
	_zero = {}


## The angle the camera sees while aiming.
func _aim_fov() -> float:
	if zoom <= 1.0 or player.third_person:
		return FOV_AIM
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV * 0.5)) / zoom))


## How fast the view turns now, 1.0 without aiming.
func look_rate() -> float:
	if zoom > 1.0 and aim > 0.5 and not player.third_person:
		return lerpf(1.0, 0.75 / zoom, aim)
	return lerpf(1.0, 0.4, aim)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_alert -= delta
	if item.is_empty() or near == null:
		arms.visible = false
		aim = 0.0
		_raise = 0.0
		_far_hold.weight = move_toward(_far_hold.weight, 0.0, delta * 6.0)
		_light.visible = false
		_laser.visible = false
		_beam.visible = false
		return
	var long := Guns.long(item)
	var can := usable()
	if pushing and (not out or not can or _near_hold.time / _near_hold.length() >= 0.999):
		pushing = false
		_near_hold.hold("pistol_aim", 0.12)
		_near_hold.rate = 1.0
		_far_hold.rate = 1.0
	if reloading and not (out and can):
		_stop()
	var fps := can and not player.third_person
	_raise = move_toward(_raise, 1.0 if out and can else 0.0, delta * 4.5 * clampf(Guns.handling(item), 0.6, 1.1))
	var busy := reloading and not (_act == "cycle") or filling
	var want := out and can and not busy and not pushing and Input.is_action_pressed("aim")
	aim = move_toward(aim, 1.0 if want else 0.0, delta * 6.0 * player.able.aim_rate() * Guns.handling(item))
	if can:
		player.camera.fov = lerpf(FOV, _aim_fov(), smoothstep(0.0, 1.0, aim) if zoom <= 1.0 else smoothstep(0.80, 1.0, aim))
		var trigger := Input.is_action_pressed("fire")
		var how := Guns.mode(item)
		if trigger and not _hold_fire:
			_burst = 2 if shoot() and how == Guns.BURST else 0
		elif trigger and how == Guns.AUTO and _since >= _pause():
			shoot()
		elif _burst > 0 and _since >= _pause():
			_burst = _burst - 1 if shoot() else 0
		elif Guns.by_hand(item) and not chamber and rounds > 0 and _act == "" and not reloading and _since > 0.16 and _since < 5.0:
			_begin("cycle")
		_hold_fire = trigger
	if filling:
		_fill(delta)
	_spring(delta)
	if reloading and not long:
		_reload_steps()
	var s := _work(delta)
	_off = move_toward(_off, 1.0 if item.id == "rem_700" and (s.has("right") or _open) else 0.0, delta * 6.0)

	# The hands are never quite still.
	var calm := lerpf(0.010, 0.0016 if not long else 0.0012, aim) * (1.0 + 1.5 * minf(player.velocity.length() / 5.0, 1.0)) * player.able.shaking() * Guns.factor(item, "sway")
	if player.sneaking and player.velocity.length() < 0.3:
		calm *= 0.6
	_sway = Vector2(sin(_time * 0.9) + 0.6 * sin(_time * 2.3 + 1.0), sin(_time * 1.3 + 2.0) + 0.5 * sin(_time * 2.9)) * calm * 0.6
	_step += Vector2(player.velocity.x, player.velocity.z).length() * delta * 1.9

	# The slide or the bolt: back in 18 ms, home in 40 more. It stays back on an empty magazine.
	var slide := float(s.get("slide", 0.0))
	if not Guns.by_hand(item):
		if _since < 0.018:
			slide = _since / 0.018
		elif _since < 0.058:
			slide = 1.0 - (_since - 0.018) / 0.04
		var has_mag := not (item.get("mag", {}) as Dictionary).is_empty()
		if not chamber and _since > 0.018 and _act != "rack" and has_mag and rounds == 0 and item.id != "ruger_1022" and not s.has("bolt"):
			slide = 0.95
	s["slide"] = slide
	s["hammer"] = 1.0 - clampf(_since / 0.012, 0.0, 1.0)
	s["trigger"] = 1.0 if _since < 0.06 or (_hold_fire and can) else 0.0
	var flash := _since < 0.035
	var gone := (item.get("mag", {}) as Dictionary).is_empty()
	for pair: Array in [[near, _near_hold, _near_hands], [far, _far_hold, _far_hands]]:
		var m: GunModel = pair[0]
		var here := s.duplicate()
		if not long:
			here["mag"] = (pair[1] as HoldLayer).magazine_out() if not filling and not gone else null
		elif filling or gone and not s.has("mag"):
			here["mag"] = null
		if s.has("hand") and s.hand != null:
			here["hand"] = Transform3D(Basis.IDENTITY, m.load_at + (s.hand as Vector3))
		m.pose(here)
		if long:
			_set_hands(pair[2], m, s)
	near.flash.visible = flash and fps
	far.flash.visible = flash and not fps
	if flash:
		near.flash.rotation.z = randf() * TAU
		far.flash.rotation.z = near.flash.rotation.z
	_light.visible = flash and not Guns.quiet(item)
	_light.light_energy = 2.0
	arms.visible = fps and _raise > 0.02 and not scoped()
	near.visible = true
	far.visible = out and not player.ladder_hands()
	if arms.visible:
		_near_hands.weight = 1.0 if long else 0.0
		_near_hands.raised = 1.0
		arms.global_transform = player.camera.global_transform * _on_screen() * _in_hand.affine_inverse()
	if flash:
		_light.global_position = muzzle() * Vector3(0, 0.1, -0.7)   # not so near that it burns out the hands
	_point(can)

	# Third person.
	var up := out and can
	_far_hold.weight = move_toward(_far_hold.weight, 1.0 if up else 0.0, delta * 6.0)
	_far_hands.weight = _far_hold.weight if long else 0.0
	var ready_ := aim > 0.1 or _alert > 0.0 or _act != "" or reloading
	_raised = move_toward(_raised, 1.0 if ready_ else 0.0, delta * 5.0)
	_far_hands.raised = _raised
	if not reloading and not pushing or long and not pushing:
		_far_hold.hold("pistol_aim" if long or ready_ else "pistol_ready", 0.12)
	_far_hold.pitch = lerpf(_far_hold.pitch, (player.look_pitch() + _kick.x * 0.6) * (_raised if long else 1.0) if _far_hold.move == "pistol_aim" else 0.0, 1.0 - exp(-delta * 25.0))


func _reload_steps() -> void:
	var t := _near_hold.time / _near_hold.length()
	if t >= 0.45 and not _did.has("swap"):
		_did["swap"] = true
		_swap()
	if t >= RELOAD_IN and not _did.has("in"):
		_did["in"] = true
		_say("mag_in")
	elif t >= 0.86 and not chamber and rounds > 0:
		Guns.feed(item)
		_say("slide")
	if t >= 0.999:
		_end_reload()


func _spring(delta: float) -> void:
	const STIFF := 23.0
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 0.004)
		_kick_speed += (-_kick * STIFF * STIFF - _kick_speed * 2.0 * STIFF * 0.85) * dt
		_kick += _kick_speed * dt
		left -= dt
	_view_kick = lerpf(_view_kick, 0.0, 1.0 - exp(-delta * 14.0))
	if out:
		player.view_kick = _view_kick * 0.012 * (1.0 if zoom <= 1.0 or aim < 0.9 else 1.0 / sqrt(zoom))


# ------------------------------------------------------------------ light and laser

## The part with a light on the gun in the hands, or {}.
func light() -> Dictionary:
	if not out or item.is_empty():
		return {}
	for id: String in (item.get("parts", {}) as Dictionary).values():
		if Guns.PARTS[id].has("light"):
			return Guns.PARTS[id]
	return {}


func _has_laser() -> bool:
	return Guns.has_part(item, "laser")


## The laser's dot on whatever the barrel points at.
func _point(can: bool) -> void:
	var on := can and out and _has_laser() and not reloading and _raise > 0.9 and not scoped()
	_laser.visible = on
	_beam.visible = on
	if not on:
		return
	var m := far if player.third_person else near
	var g := (far.global_transform if player.third_person else player.camera.global_transform * _on_screen())
	var from := g * m.lamp_at
	var to := aim_point() if aim < 0.95 or player.third_person else from - g.basis.z.normalized() * 100.0
	var way := (to - from).normalized()
	var hit := bullets.ray(from, from + way * 120.0, [player.get_rid()])
	var end: Vector3 = hit.position if not hit.is_empty() else from + way * 120.0
	for z: Node in get_tree().get_nodes_in_group("zombies"):
		for part in z.passes(from, end):
			if from.distance_to(part.enter) < from.distance_to(end):
				end = part.enter
	var d := player.camera.global_position.distance_to(end)
	_laser.global_position = end - way * 0.02
	_laser.scale = Vector3.ONE * clampf(d * 0.22, 0.6, 9.0)
	_beam.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT), from).scaled_local(Vector3(1, 1, minf(from.distance_to(end), 14.0)))


static func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _dot_of_light(r: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[r, Color(0.3, 1.0, 0.4, 1.0), Color(0.3, 1.0, 0.4, 0.8)], [r * 3.0, Color(0.1, 1.0, 0.2, 0.35), Color(0.1, 1.0, 0.2, 0.0)]]:
		for i in 12:
			st.set_color(ring[1])
			st.add_vertex(Vector3.ZERO)
			for a: float in [i * TAU / 12.0, (i + 1) * TAU / 12.0]:
				st.set_color(ring[2])
				st.add_vertex(Vector3(cos(a), sin(a), 0) * ring[0])
	return _light_mesh(st, true)


func _line_of_light() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3(0.0012, 0, 0), Vector3(0, 0.0012, 0)]:
		for v: Array in [[-side, 0.0], [side, 0.0], [side, 1.0], [-side, 0.0], [side, 1.0], [-side, 1.0]]:
			st.set_color(Color(0.2, 1.0, 0.3, 0.16 * (1.0 - float(v[1]))))
			st.add_vertex((v[0] as Vector3) + Vector3(0, 0, -float(v[1])))
	return _light_mesh(st, false)


func _light_mesh(st: SurfaceTool, faces_eye: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := _glow()
	if faces_eye:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	n.visible = false
	add_child(n)
	return n
