class_name Ladders
extends Node
## Using the ladders to the roofs (RoofAccess plans them, RoofKit draws them). Look at one from close by and
## X (E on a keyboard) or A (Space) takes hold of it, at the bottom, on the way up or from the roof.
## On it: left stick or W S up and down, faster with L3 / Shift, A / Space lets go. At the ends one steps off.

const REACH := 1.9               ## from the feet to where somebody hangs, level
const SPEED := 1.9
const FAST := 3.4
const NEAR := 5.0
const COVER := 1.60               ## the feet get no closer than this to the top of a ladder with a cover on it

var player: Player
var world: WorldStreamer
var searcher: Searcher
var entry: EntryMenu
var target := {}                 ## the one looked at (WorldStreamer.ladders_near()), with "from_top" and "aimed", or {}
var on := false                  ## the player is on one
var _it := {}                    ## that one
var _y := 0.0                    ## height of the feet on it
var _path := []                  ## getting on or off: places of the feet, in the tile
var _at := 0.0                   ## seconds on this path
var _long := 1.0                 ## ... of so many
var _off := false                ## it leads off the ladder
var _yaw := 0.0                  ## to turn from
var _rung := 0
var _timer := 0.0
var _limbs: LadderPose
var _lids := {}                  ## hinges of hatches -> how far open


func setup(player_: Player, world_: WorldStreamer, searcher_: Searcher, entry_: EntryMenu) -> void:
	player = player_
	world = world_
	searcher = searcher_
	entry = entry_
	player.ladder = self


## What to write at the bottom of the screen, "" for nothing.
func prompt(pad: bool) -> String:
	if on:
		if not _path.is_empty():
			return ""
		if _under_cover():
			if world.under.cover(_it.cover).is_empty():
				return "The cover won't move"          # (the stairs of that basement stand on it)
			return "%s   Push the cover aside" % ("X" if pad else "E")
		return ("Left stick   Climb" if pad else "W S   Climb") + ("" if _in_shaft() else "      A   Let go" if pad else "      Space   Let go")
	if not wins():
		return ""
	return "%s   Climb %s the ladder" % ["X" if pad else "E", "down" if target.from_top else "up"]


## Is the ladder what the player means, rather than a door, a window or furniture?
func wins() -> bool:
	if target.is_empty() or entry.is_open() or searcher.is_open() or not entry.busy.is_empty():
		return false
	return target.aimed or (searcher.target.is_empty() and entry.target.is_empty())


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	for hinge: Variant in _lids.keys():
		if not is_instance_valid(hinge):
			_lids.erase(hinge)
			continue
		var open: bool = on and is_same(_it.get("lid"), hinge)
		_lids[hinge] = move_toward(_lids[hinge], 1.0 if open else 0.0, delta * 2.0)
		(hinge as Node3D).rotation.z = float(hinge.get_meta("way")) * -1.85 * smoothstep(0.0, 1.0, _lids[hinge])
		if _lids[hinge] == 0.0 and not open:
			_noise("hatch", (hinge as Node3D).global_position, -8.0)
			_lids.erase(hinge)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.08
	target = {} if on or player.vehicle != null or player.flying or player.climbing() else look(player.eyes(), -player.camera.global_basis.z)


## The ladder somebody means who stands where the player does, with eyes at `eye`, looking along `dir`; or {}.
func look(eye: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var best_at := INF
	var level := Vector2(dir.x, dir.z).normalized()
	for it: Dictionary in world.ladders_near(player.global_position, NEAR):
		var l: Dictionary = it.l
		var node: Node3D = it.node
		var feet := node.to_local(player.global_position)
		var e := node.to_local(eye)
		var here := Vector2(feet.x, feet.z)
		var to: Vector2 = l.p - Vector2(e.x, e.z)
		var from_top := false
		var far := here.distance_to(l.body)
		if l.get("shut", false) and feet.y > float(l.top) - 1.0:
			continue                         # a cover is on it
		if absf(feet.y - l.land.y) < 0.7 and minf(here.distance_to(Vector2(l.land.x, l.land.z)), far - 0.4) < 1.5:
			from_top = true
		elif feet.y < float(l.low) - 1.3 or feet.y > float(l.top) - 0.9 or far > REACH:
			continue
		var straight := level.dot(to.normalized())
		if straight < (0.3 if from_top else 0.6) and to.length() > 0.35:
			continue
		# In sight?
		var y := clampf(e.y, float(l.low) + 0.4, float(l.rail) + (0.35 if l.hatch else 0.9))
		if from_top:
			y = float(l.rail) + (0.5 if l.hatch else 0.9)
		var spot := node.to_global(Vector3(l.p.x, y, l.p.y))
		var short := (spot - eye) * (1.0 - minf(0.10 / maxf(eye.distance_to(spot), 0.1), 0.5))
		var q := PhysicsRayQueryParameters3D.create(eye, eye + short, 1, [player.get_rid()])
		q.hit_back_faces = true
		if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		if far - straight < best_at:
			best_at = far - straight
			best = it
			best["from_top"] = from_top
			best["aimed"] = absf(level.cross(to)) < 0.40 and straight > 0.0
	return best


func _unhandled_input(event: InputEvent) -> void:
	if on and event.is_action_pressed("interact") and _under_cover():
		var cover := world.under.cover(_it.cover)
		if not cover.is_empty():
			world.under.turn(cover, true)
		_noise("scrape", player.eyes() + Vector3.UP * 0.4, -6.0)
		get_viewport().set_input_as_handled()
		return
	if on or not (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		return
	if player == null or player.process_mode == Node.PROCESS_MODE_DISABLED or player.vehicle != null or player.flying or player.climbing() or not wins():
		return
	if event.is_action_pressed("jump") and not target.aimed:
		return
	if grab(target):
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ on it

func grab(it: Dictionary) -> bool:
	if on or not is_instance_valid(it.get("node")):
		return false
	var l: Dictionary = it.l
	if it.from_top and l.hatch and world.openings.is_store_sealed(it.id) and world.openings.is_sealed(it.id, 0):
		_noise("rattle", player.global_position, -4.0)
		player.said.emit("The hatch is bolted from the inside.")
		return true
	_it = it
	on = true
	target = {}
	_yaw = player.rotation.y
	_off = false
	_at = 0.0
	var feet: Vector3 = it.node.to_local(player.global_position)
	if it.from_top:
		_y = maxf(float(l.top) - 0.75, float(l.low))
		var over := maxf(float(l.top), l.land.y) + 0.12
		_path = [feet, Vector3(lerpf(feet.x, l.body.x, 0.45), over, lerpf(feet.z, l.body.y, 0.45)), Vector3(l.body.x, over, l.body.y), _hang(_y)]
		_long = 1.35
	else:
		_y = clampf(feet.y + 0.25, float(l.low), float(l.top) - 0.05)
		_path = [feet, _hang(_y)]
		_long = 0.35
	_rung = _rung_at(_y)
	if it.get("lid") != null and is_instance_valid(it.lid) and not _lids.has(it.lid):
		_lids[it.lid] = 0.001
		_noise("hatch", (it.lid as Node3D).global_position, -8.0)
	player.velocity = Vector3.ZERO
	player._shape.disabled = true
	return true


func _hang(y: float) -> Vector3:
	return Vector3(_it.l.body.x, y, _it.l.body.y)


func _rung_at(y: float) -> int:
	return floori((y - float(_it.l.first)) / float(_it.l.rung))


## Let go of it, wherever that is.
func leave() -> void:
	if not on:
		return
	on = false
	_path = []
	player._shape.disabled = player.vehicle != null
	player.velocity = Vector3.ZERO
	if player.body != null:
		player.body.rotation.y = 0.0
	if is_instance_valid(_limbs):
		_limbs.on = false
	_timer = 0.3


## A step of the physics.
func move(delta: float) -> void:
	if not is_instance_valid(_it.node) or not (_it.node as Node).is_inside_tree():
		leave()
		return
	var l: Dictionary = _it.l
	player.velocity = Vector3.ZERO
	if not _path.is_empty():
		_at += delta
		var f := clampf(_at / _long, 0.0, 1.0)
		player.global_position = _it.node.to_global(_along(smoothstep(0.0, 1.0, f)))
		if not _off:
			player.rotation.y = lerp_angle(_yaw, atan2(-l["in"].x, -l["in"].y), smoothstep(0.0, 1.0, f))
		if f >= 1.0:
			_path = []
			if _off:
				leave()
				player.climbed.emit()
		return
	var stick := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	if player.auto_move != Vector2.ZERO:
		stick = -player.auto_move.y
	if Input.is_action_just_pressed("jump") and _may_let_go():
		leave()
		return
	var high := float(l.top) - float(l.low)
	var hurry := Input.is_action_pressed("sprint") and not player.stamina.winded
	var speed := (FAST if hurry else SPEED) * clampf(high / 14.0, 1.0, 1.8) * player.able.climb()
	_y += stick * speed * delta
	if stick > 0.0:
		var rise := stick * speed * delta
		player.exert(rise * (1.1 if hurry else 0.7), rise * 5.0, rise * 4.0)
	player.velocity.y = stick * speed
	if _shut() and _y > float(l.rail) - COVER:
		_y = float(l.rail) - COVER
		player.velocity.y = minf(player.velocity.y, 0.0)
	if _y >= float(l.top) and stick > 0.0:
		_y = l.top
		_off = true
		_at = 0.0
		_long = 0.8
		var over := maxf(float(l.top), l.land.y) + 0.05
		_path = [_hang(_y), Vector3(lerpf(l.body.x, l.land.x, 0.7), over, lerpf(l.body.y, l.land.z, 0.7)), l.land + Vector3.UP * 0.03]
	elif _y <= float(l.low) and stick < 0.0:
		_y = l.low
		player.global_position = _it.node.to_global(_hang(_y + 0.03))
		leave()
		return
	player.global_position = _it.node.to_global(_hang(_y))
	var r := _rung_at(_y)
	if r != _rung:
		_rung = r
		_noise("rung", player.global_position + Vector3.UP * 0.8, -16.0)


## Is there a cover on the shaft they hang in?
func _shut() -> bool:
	return _it.has("cover") and world.under.is_shut(_it.cover)


## ... and right over their head?
func _under_cover() -> bool:
	return on and _path.is_empty() and _shut() and not world.under.is_moving(_it.cover) and _y > float(_it.l.rail) - COVER - 0.25


## Not in the shaft of a hatch, nor inside of anything.
func _may_let_go() -> bool:
	return not _in_shaft() and player.fits(player.global_position + Vector3.UP * 0.02)


func _in_shaft() -> bool:
	return _it.l.hatch and _y + Player.TALL > float(_it.l.ceiling)


func _along(f: float) -> Vector3:
	var whole := 0.0
	for k in _path.size() - 1:
		whole += (_path[k] as Vector3).distance_to(_path[k + 1])
	var left := f * whole
	for k in _path.size() - 1:
		var leg := (_path[k] as Vector3).distance_to(_path[k + 1])
		if left <= leg and leg > 0.0:
			return (_path[k] as Vector3).lerp(_path[k + 1], left / leg)
		left -= leg
	return _path[-1]


func _noise(which: String, at: Vector3, db: float) -> void:
	if player.gun != null:
		player.gun.bullets.noise(which, at, db)


## What others see: facing the wall, hands and feet on the rungs.
func pose(body: Character) -> void:
	var l: Dictionary = _it.l
	body.rotation.y = wrapf(atan2(-l["in"].x, -l["in"].y) - player.rotation.y, -PI, PI)
	body.position.y = lerpf(body.position.y, 0.0, 0.4)
	body.play("idle", 0.2)
	if not is_instance_valid(_limbs) or _limbs.get_skeleton() != body.skeleton:
		_limbs = LadderPose.new()
		body.skeleton.add_child(_limbs)
	_limbs.on = _path.is_empty() or not _off
	_limbs.l = l
	_limbs.node = _it.node
	_limbs.y = _y
