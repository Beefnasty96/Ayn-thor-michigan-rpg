class_name Placer
extends CanvasLayer
## Putting down something one carries, as in Project Zomboid: it shows where one looks, on the floor, a table, a shelf, another box
## or, if it can hang, on a wall. It stays there, nothing falls.
##   A, RT or left click   put it down     L1 and R1, or Q and Tab   turn it     B, X or Esc   keep it
## Whole pieces of furniture go the same way, as in the Sims: one carries the piece in both arms (lift()), with everything in it. It
## stands with its back to the wall one looks at, flush with what is beside it (Y turns that off), and must have room. B puts it back
## where it stood, or down right here if that is far away. LT takes only the mattress off a bed.
## A tent, a cot or a sleeping bag one carries is set up the same way (unpack()), and packed up again (pack_up()): see Gear.

const REACH := 2.3                   ## from the eyes, meters
const TURN := 2.4                    ## radians a second while a button is held
const STEP := PI / 12.0              ## ... and for a tap

const SNAP := 0.55                   ## furniture turns its back to a wall this close, meters, ...
const FLUSH := 0.16                  ## ... and moves up to whatever is this close to its sides
const LIFTS := 5.0                   ## how many times what they can carry for long somebody lifts for a while
const HEAVY := 0.35                  ## a piece in the arms weighs so much of its weight on their stamina: they set it down now and then

signal placed(it: Dictionary)

var player: Player
var world: WorldStreamer
var stash: Stash
var item := {}                       ## what is being put down, or {}
var turn := 0.0                      ## against the way the player looks
var where := {}                      ## {"at": Transform3D in the scene, "light"} or {} if it can't go there
var why := ""                        ## why not
var snap := true                     ## furniture keeps to walls and right angles
var _fire := false                   ## what is put down is firewood, to become a campfire
var _whole := false                  ## what is put down is a piece of furniture, in the arms
var _from := {}                      ## where it stood: {"w": in the world, "y", "basis"} or {"car", "at"}
var _squeezed := true
var _ghost: MeshInstance3D
var _look := {}
var _good: StandardMaterial3D
var _bad: StandardMaterial3D
var _asleep := 0.0                   ## the button that chose the thing is still down
var _pulled := true
var _held := 0
var _hold := 0.0
var _hint: Label
var _tick := 0


func setup(player_: Player, world_: WorldStreamer, stash_: Stash) -> void:
	player = player_
	world = world_
	stash = stash_
	layer = 4
	_ghost = MeshInstance3D.new()
	_ghost.name = "Ghost"
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)
	_good = _tint(Color(0.45, 1.0, 0.50, 0.22))
	_bad = _tint(Color(1.0, 0.25, 0.18, 0.55))
	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -150
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 28)
	_hint.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.visible = false
	add_child(_hint)


static func _tint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.grow = true                        # (just over what it colors, or the two flicker through each other)
	m.grow_amount = 0.004
	return m


func is_open() -> bool:
	return not item.is_empty()


## The piece of furniture in the arms, or {}.
func held() -> Dictionary:
	return item if _whole else {}


## Pounds somebody can lift.
func most() -> float:
	return player.stamina.carry_limit() * LIFTS


## Why this piece of furniture can't be moved, or "". hit: from WorldStreamer.furniture_at().
func why_not(hit: Dictionary) -> String:
	var m: Dictionary = hit.laid.it.made if hit.has("laid") else (hit.props as Props).made[hit.piece]
	var d := FurnitureCatalog.design(m.d)
	var no := FurnitureCatalog.fixed(d, m.s)
	if no != "":
		return no
	var lb: float = Items.weight(hit.laid.it) if hit.has("laid") else stash.weight_of_piece(hit)
	if lb > most():
		var bare := FurnitureCatalog.heft(d, m.s)
		return "Too heavy: %d lb, and you can lift %d.%s" % [roundi(lb), int(most()), " Take things out of it first." if bare <= most() else ""]
	if player.health.arm("l") < 0.35 or player.health.arm("r") < 0.35:
		return "Not with that arm."
	return ""


## Takes a piece of furniture into the arms. Returns whether they have it.
func lift(hit: Dictionary) -> bool:
	if player.vehicle != null or player.flying or player.climbing() or player.swimming() or player.hauling != null:
		return false
	var no := why_not(hit)
	if no != "":
		player.said.emit(no)
		return false
	stop()
	var it: Dictionary
	var here: Transform3D
	if hit.has("laid"):
		here = stash.laid.place_of(hit.laid)
		_from = {"car": hit.laid.car, "at": hit.laid.at} if hit.laid.has("car") else {}
		it = stash.take_moved(hit.laid)
	else:
		var m: Dictionary = (hit.props as Props).made[hit.piece]
		here = (hit.home.node as Node3D).global_transform * (m.at as Transform3D) * ItemLooks.foot_of(m).affine_inverse()
		_from = {}
		it = stash.take_piece(hit)
	if _from.is_empty():
		_from = {"w": world.to_world(here.origin), "y": here.origin.y, "basis": here.basis.orthonormalized()}
	_hold_up(it)
	return true


func _hold_up(it: Dictionary) -> void:
	item = it
	_whole = true
	turn = 0.0
	_look = ItemLooks.of(it)
	_ghost.mesh = _look.mesh
	_asleep = 0.25
	_pulled = true
	_squeezed = false
	player.placing = true
	player.stamina.loads["furniture"] = Items.weight(it) * HEAVY
	_hint.visible = true
	_aim()


## Sets up something from the player's list: a tent, a cot, a sleeping bag, a fire. Until it stands, B packs it up again.
func unpack(it: Dictionary) -> void:
	if _whole:
		player.said.emit("Your arms are full.")
		return
	stop()
	if it.id == Gear.FIRE:
		begin(it)
		if is_same(item, it):
			_fire = true
			_look = ItemLooks.of(Items.make("campfire"))
			_ghost.mesh = _look.mesh
		return
	if player.vehicle != null or player.flying or player.climbing() or player.swimming() or player.health.dead:
		player.said.emit("Not from here.")
		return
	var one := it
	if int(it.get("n", 1)) > 1:
		one = it.duplicate()
		one["n"] = 1
		it.n = int(it.n) - 1
		stash.carry.tell()
	else:
		stash.carry.take_out(it)
	_from = {"packed": one}
	var piece := Gear.set_up(one, stash._name())
	# (Nothing in it: Stash would look for what others left.)
	for n in 2:
		stash.contents["%s/%d" % [piece.f, n]] = []
		stash.touched["%s/%d" % [piece.f, n]] = true
	_hold_up(piece)


## Folds up a tent, a bag or a cot that stands there. hit: see lift(). Returns whether they have it now.
func pack_up(hit: Dictionary) -> bool:
	var no := why_not_pack(hit)
	if no != "":
		player.said.emit(no)
		return false
	var there := stash.laid.place_of(hit.laid).origin if hit.has("laid") else player.global_position
	var it := stash.take_moved(hit.laid) if hit.has("laid") else stash.take_piece(hit)
	stash.contents.erase("%s/0" % it.f)
	stash.touched.erase("%s/0" % it.f)
	_slides_off(it)
	var small := Gear.packed(it)
	if stash.carry.take(small):
		player.said.emit("You have the %s." % Items.title(small).to_lower())
	else:
		stash.laid.drop(small, there, player.rotation.y)
		player.said.emit("The %s is packed. It is too heavy to carry with all the rest." % String(Items.info(small.id).n).to_lower())
	return true


## What lay on it from the beginning, a blanket on a cot, stays there on the floor.
func _slides_off(it: Dictionary) -> void:
	var maker := StorageMaker.new()
	maker.sack = Ransack.again(it.made)
	maker.make(FurnitureCatalog.design(it.made.d), it.made.s, it.made.l, Transform3D.IDENTITY, it.made.r)
	for t in maker.things:
		if not (stash.gone.get(it.f, {}) as Dictionary).has(Props.key_of(t)):
			stash.laid.drop(Items.make(t.id), player.global_position, player.rotation.y)


func why_not_pack(hit: Dictionary) -> String:
	var m: Dictionary = hit.laid.it.made if hit.has("laid") else (hit.props as Props).made[hit.piece]
	var inside: float = (Items.weight(hit.laid.it) if hit.has("laid") else stash.weight_of_piece(hit)) - FurnitureCatalog.heft(FurnitureCatalog.design(m.d), m.s)
	if inside > 0.05:
		return "Take the things out of it first."
	return ""


## Where it stood, in the scene.
func _back_there() -> Transform3D:
	if _from.has("packed"):
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	if _from.has("car"):
		var frame: Variant = stash.laid.frame_of(_from.car)
		return Transform3D(Basis.IDENTITY, Vector3.INF) if frame == null else (frame as Transform3D) * (_from.at as Transform3D)
	return Transform3D(_from.basis, world.to_scene(_from.w, _from.y))


## Back to where it stood if that is near, or else down right here.
func set_down() -> void:
	if not _whole:
		return
	var it := item
	if _from.has("packed"):
		var small: Dictionary = _from.packed
		_from = {}
		stash.contents.erase("%s/0" % it.f)
		stash.contents.erase("%s/1" % it.f)
		_empty_arms()
		if not stash.carry.take(small):
			stash.laid.drop(small, player.global_position, player.rotation.y)
		return
	var there := _back_there()
	var down := {}
	if there.origin.distance_to(player.global_position) < 4.5:
		down = stash.laid.put(it, there, _from.get("car", ""))
	if down.is_empty() and not where.is_empty():
		down = stash.laid.put(it, where.at, where.get("car", ""))
	if down.is_empty() and not stash.laid.drop(it, player.global_position, player.rotation.y):
		return                               # (no ground there yet)
	_empty_arms()


## Only the mattress of a bed: the bed stays where it stood.
func _strip() -> void:
	if not can_strip():
		return
	var it := item
	var there := _back_there()
	if there.origin.distance_to(player.global_position) > 4.5:
		player.said.emit("Put the bed down first.")
		return
	var bed: Dictionary = it.made
	var soft := {"id": "mattress", "f": stash._name(), "inside": 0.0, "made": {"d": "mattress", "s": Vector3(bed.s.x - 0.06, 0.22, minf(bed.s.z - 0.10, 2.0)),
		"l": (bed.l as Dictionary).duplicate(), "r": bed.r}}
	bed.l = (bed.l as Dictionary).duplicate()
	bed.l["bare"] = true
	if stash.laid.put(it, there, _from.get("car", "")).is_empty():
		bed.l.erase("bare")
		return
	_hold_up(soft)


func can_strip() -> bool:
	return _whole and FurnitureCatalog.design(item.id).k == "bed" and not item.made.l.has("bare")


## Starts with something out of the player's list.
func begin(it: Dictionary) -> void:
	if _whole:
		player.said.emit("Your arms are full.")
		return
	stop()
	if player.vehicle != null or player.flying or player.climbing() or player.health.dead:
		player.said.emit("Not from here.")
		return
	item = it
	_fire = false
	turn = 0.0
	_look = ItemLooks.of(it)
	_ghost.mesh = _look.mesh
	_asleep = 0.25
	_pulled = true
	player.placing = true
	_hint.visible = true
	_aim()


func stop() -> void:
	if item.is_empty():
		return
	if _whole:
		set_down()
		return
	item = {}
	where = {}
	_ghost.visible = false
	_hint.visible = false
	player.placing = false


func _process(delta: float) -> void:
	if item.is_empty():
		return
	_asleep -= delta
	if _whole and (player.process_mode == Node.PROCESS_MODE_DISABLED or player.flying or player.vehicle != null or player.climbing()):
		_ghost.visible = false               # some menu: they still have it after that
		_hint.visible = false
		return
	_hint.visible = true
	if _asleep < 0.0 and player.process_mode == Node.PROCESS_MODE_DISABLED:
		stop()                               # some menu
		return
	if player.vehicle != null or player.flying or player.climbing() or player.health.dead or (not _whole and not stash.carry.list.any(func(o): return is_same(o, item))):
		stop()
		return
	if _held != 0:
		_hold += delta
		if _hold > 0.25 and not (_whole and snap):
			turn += _held * TURN * delta
	_tick += 1
	if _tick % 2 == 0:
		_aim()
	var pad := not Input.get_connected_joypads().is_empty()
	if _whole:
		_hint.text = "%s  %s   %d lb%s\n%s" % [Stars.sign(item), Items.title(item), roundi(Items.weight(item)), "" if why == "" else "      " + why,
			("A   Put it here      L1  R1   Turn      Y   %s      %sB   %s" if pad else "Click   Put it here      Q  Tab   Turn      P   %s      %sEsc   %s")
			% ["Place freely" if snap else "Line it up", ("LT   Only the mattress      " if pad else "C   Only the mattress      ") if can_strip() else "", "Pack it up again" if _from.has("packed") else "Put it back"]]
		return
	_hint.text = "%s\n%s" % ["%s  %s" % [Stars.sign(item), Items.title(item)] if why == "" else why, "A   Put it here      L1  R1   Turn      B   Keep it" if pad else "Click   Put it here      Q  Tab   Turn      Esc   Keep it"]


func _input(event: InputEvent) -> void:
	if item.is_empty() or player.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	var took := true
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
		var pulled: bool = event.axis_value > 0.5
		if pulled and not _pulled and _asleep < 0.0:
			put()
		_pulled = pulled
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_LEFT:
		var squeezed: bool = event.axis_value > 0.5
		if squeezed and not _squeezed and _asleep < 0.0:
			_strip()
		_squeezed = squeezed
	elif _whole and event is InputEventKey and event.is_action_pressed("item_next"):
		_strip()
	elif _whole and event.is_action_pressed("interact"):
		pass                                 # (the button that took it up)
	elif event.is_action_pressed("menu_no") or event.is_action_pressed("interact"):
		if _asleep < 0.0:
			stop()
	elif _whole and event.is_action_pressed("item_place"):
		snap = not snap
		turn = 0.0
	elif event.is_action_pressed("jump") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if _asleep < 0.0:
			put()
	elif event.is_action("page_before") or event.is_action("page_after"):
		var by := 1 if event.is_action("page_before") else -1
		if event.is_pressed() and not event.is_echo():
			turn += (PI * 0.5 if _whole and snap else STEP) * by
			_held = by
			_hold = 0.0
		elif not event.is_pressed() and _held == by:
			_held = 0
	elif event.is_action("reload") or event.is_action("next_weapon") or event.is_action("toggle_fly") or event.is_action("item_place"):
		pass                                 # these would do something else now
	else:
		took = false
	if took:
		get_viewport().set_input_as_handled()


## Puts it down where it shows. Of several that lie as one it is one.
func put() -> bool:
	_aim()
	if item.is_empty() or where.is_empty():
		return false
	if _whole:
		var piece := item
		if stash.laid.put(piece, where.at, where.get("car", "")).is_empty():
			return false
		_empty_arms()
		placed.emit(piece)
		return true
	if _fire:
		return _light_up()
	var it := item
	if int(item.get("n", 1)) > 1:
		it = item.duplicate()
		it["n"] = 1
	stash.carry.sync()
	Lighters.let_go(it)
	var burner: Array = stash.hearths.burner_at((where.at as Transform3D).origin, it) if stash.hearths != null else []
	if not burner.is_empty():
		stash.hearths.put_pot(burner[0], burner[1], it)
	elif stash.laid.put(it, where.at, where.get("car", "")).is_empty():
		return false
	if is_same(it, item):
		var id: String = it.id
		var title := Items.title(it)
		stop()
		stash.carry.drop(it)
		# Another one like it is next, so that one can put down a whole stack of plates.
		for other: Dictionary in stash.carry.list:
			if other.id == id and Items.title(other) == title and not id in Carry.TOOLS:
				var keep := turn
				begin(other)
				turn = keep
				break
	else:
		item.n = int(item.n) - 1
		stash.carry.tell()
	placed.emit(it)
	return true


## The wood they put down becomes a campfire, which burns at once if they have something to light it with.
func _light_up() -> bool:
	if where.light != "out" or where.has("car"):
		player.said.emit("A fire needs the open air.")
		return false
	var wood := item
	var r := stash.laid.put(Items.make(Gear.FIRE, {"q": Stars.of(item)}), where.at)
	if r.is_empty():
		return false
	stop()
	if int(wood.get("n", 1)) > 1:
		wood.n = int(wood.n) - 1
		stash.carry.tell()
	else:
		stash.carry.drop(wood)
	var fire := stash.hearths.build(r)
	var no := "" if fire.is_empty() else stash.hearths.light(fire)
	if no != "":
		player.said.emit(no)
	placed.emit(wood)
	return true


## It stands: nothing to put back any more.
func _empty_arms() -> void:
	_whole = false
	player.stamina.loads.erase("furniture")
	stop()


# ------------------------------------------------------------------ where it goes

func _aim() -> void:
	var eye := player.eyes()
	where = _spot(eye, eye - player.camera.global_transform.basis.z * REACH)
	# Something big that can't go anywhere would only be in the way of the eyes.
	_ghost.visible = not where.is_empty() or (_look.box as AABB).get_longest_axis_size() < 0.6
	if where.is_empty():
		_ghost.global_transform = Transform3D(Basis(Vector3.UP, player.rotation.y + PI + turn), eye - player.camera.global_transform.basis.z * 1.1 - Vector3.UP * (_look.box as AABB).size.y * 0.5) * (_look.turn as Transform3D)
	else:
		_ghost.global_transform = (where.at as Transform3D) * (_look.turn as Transform3D)
	_ghost.transparency = 0.0
	_ghost.material_override = Laid.material(_look, "room" if where.is_empty() or where.light in ["room", "dark"] else "out")
	_ghost.material_overlay = _good if not where.is_empty() else _bad


func _spot(eye: Vector3, to: Vector3) -> Dictionary:
	why = ""
	var hit := meet(eye, to)
	if hit.is_empty():
		# Nothing in reach: what is under the end of the look.
		hit = meet(to, to + Vector3.DOWN * 2.2)
		if hit.is_empty() or not Searcher.clear(player, to, eye):
			why = "Too far away"
			return {}
	var box: AABB = _look.box
	var n: Vector3 = hit.normal
	var yaw := player.rotation.y + PI + turn
	if absf(n.y) < 0.35:
		var out := Vector3(n.x, 0, n.z).normalized()
		if Items.info(item.id).get("wall", false):
			if _car_of(hit) != "":
				why = "It needs a real wall"
				return {}
			var b := Basis(Vector3.UP, atan2(out.x, out.z))
			return _there(Transform3D(b, (hit.position as Vector3) - b * Vector3(0, box.get_center().y, box.position.z - 0.004)), hit)
		# Before the wall, and down from there.
		var b := Basis(Vector3.UP, yaw)
		var thick := absf((b * Vector3.RIGHT).dot(out)) * box.size.x * 0.5 + absf((b * Vector3.BACK).dot(out)) * box.size.z * 0.5
		var from: Vector3 = hit.position + out * (thick + 0.012)
		hit = meet(from, from + Vector3.DOWN * 2.6)
	elif n.y < 0.0:
		var from: Vector3 = hit.position + Vector3.DOWN * 0.05
		hit = meet(from, from + Vector3.DOWN * 3.2)
	if hit.is_empty():
		why = "There is nothing to put it on"
		return {}
	n = hit.normal
	if n.y < 0.64:
		why = "Too steep"
		return {}
	var car := _car_of(hit)
	var ship := stash.laid.boat(car) if BoatLoad.is_boat(car) else null
	if hit.get("moves", false) and car == "":
		why = "Not on a vehicle"
		return {}
	if car != "":
		why = _no_ride(car, hit.position)
		if why != "":
			return {}
	if _whole:
		return _stand(hit, yaw, car)
	var p := _off_walls(hit.position, Basis(Vector3.UP, yaw), box)
	if p != hit.position:
		var again := meet(p + Vector3.UP * 0.1, p + Vector3.DOWN * 0.3)
		if again.is_empty() or (again.normal as Vector3).y < 0.64:
			why = "There is no room for it there"
			return {}
		p = again.position
	if car != "":
		var up: Vector3 = (stash.laid.frame_of(car) as Transform3D).basis.y
		if ship != null:
			var from := p
			p = _into_the_back(from, Laid.tilt(up, yaw), box, stash.laid.frame_of(car), car)
			if why == "It doesn't fit in there":
				# Perhaps the other way round.
				yaw += PI * 0.5
				p = _into_the_back(from, Laid.tilt(up, yaw), box, stash.laid.frame_of(car), car)
			if why != "":
				return {}
		return {"at": Transform3D(Laid.tilt(up, yaw), p), "light": "out", "car": car}
	return _there(Transform3D(Laid.tilt(n if hit.get("ground", false) else Vector3.UP, yaw), p), hit)


## The car whose bed or back this is, or the boat, or "".
func _car_of(hit: Dictionary) -> String:
	return hit.get("car", "")


## Why something can't go into the back of a car at this place, or "".
func _no_ride(car: String, p: Vector3) -> String:
	var ship := stash.laid.boat(car) if BoatLoad.is_boat(car) else null
	var r: Dictionary = stash.cars.records.get(car, {})
	var frame: Variant = stash.laid.frame_of(car)
	if r.is_empty() and ship == null or frame == null:
		return "Not on a vehicle"
	if ship != null and BoatLoad.why_not(ship) != "":
		return BoatLoad.why_not(ship)
	var rooms := _rooms_in(car)
	var q: Vector3 = (frame as Transform3D).affine_inverse() * p
	if not rooms.any(func(b): return (b as AABB).grow(0.04).has_point(q)):
		return "Not on this part of it"
	if (frame as Transform3D).basis.y.y < 0.8:
		return "Too steep"
	var lb := BoatLoad.room_in(ship) if ship != null else Laid.room_in(stash.cars.state_of(r))
	if lb[0] + Items.weight(item) > lb[1]:
		if ship != null:
			return "Too much weight for it: %d of %d lb are on it" % [roundi(lb[0]), int(lb[1])]
		return "Too much weight for it: %d of %d lb are in there" % [roundi(lb[0]), int(lb[1])]
	return ""


## The places in a kind of car where things can stand.
static func _rooms(kind: String) -> Array:
	return [CarCatalog.hold(kind), CarCatalog.loft(kind)].filter(func(b): return (b as AABB).has_volume())


## The same for one car or boat.
func _rooms_in(car: String) -> Array:
	if BoatLoad.is_boat(car):
		var ship := stash.laid.boat(car)
		return [] if ship == null else BoatLoad.rooms(ship.id)
	return _rooms(stash.cars.records[car].kind)


## A piece of furniture on the floor at `hit`: against the wall, up to its neighbors, and with room for it. yaw: as the player looks.
func _stand(hit: Dictionary, yaw: float, car: String) -> Dictionary:
	var box: AABB = _look.box
	var p: Vector3 = hit.position
	var up := Vector3.UP
	var frame := Transform3D.IDENTITY
	if car == "":
		# A tent begins where one looks: its middle is further away than arms reach.
		var ahead := -player.global_basis.z
		var side := turn if snap else yaw - player.rotation.y
		var short := absf(cos(side)) * box.size.z * 0.5 + absf(sin(side)) * box.size.x * 0.5 + 0.45 - Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if maxf(box.size.x, box.size.z) > 1.6 and short > 0.0:
			var there := p + ahead * short
			var ground := meet(there + Vector3.UP * 0.9, there - Vector3.UP * 1.2)
			if not ground.is_empty() and (ground.normal as Vector3).y > 0.64 and Searcher.clear(player, ground.position + Vector3.UP * 0.2, player.eyes()):
				hit = ground
				p = ground.position
	if car != "":
		frame = stash.laid.frame_of(car)
		up = frame.basis.y
	elif hit.get("ground", false) and not world.under.holds(p) and stash.laid.light_at(p).light == "out":
		up = hit.normal
	if snap:
		# Its back to the nearest wall, or in line with the truck.
		var wall := _wall_near(p, box)
		if wall != Vector3.ZERO:
			yaw = atan2(wall.x, wall.z) + turn
		elif car != "":
			var way := atan2(frame.basis.z.x, frame.basis.z.z)
			yaw = way + roundf(wrapf(yaw - way, -PI, PI) / (PI * 0.5)) * PI * 0.5
		else:
			yaw = player.rotation.y + PI + turn
		# What is too long to lie across a van lies along it.
		if car != "" and not _fits(yaw, box, frame, p, car) and _fits(yaw + PI * 0.5, box, frame, p, car):
			yaw += PI * 0.5
	var b := Laid.tilt(up, yaw)
	for _round in (2 if snap else 1):
		p = _flush(p, b, box, FLUSH if snap else 0.0)
	if car != "":
		p = _into_the_back(p, b, box, frame, car)
		if why != "":
			return {}
	else:
		var again := meet(p + up * 0.25, p - up * 0.6)
		if again.is_empty() or (again.normal as Vector3).y < 0.64:
			why = "There is no floor there"
			return {}
		p = again.position
	# Over the boxes of the wheels, in a truck.
	var ship := stash.laid.boat(car) if BoatLoad.is_boat(car) else null
	for k in (9 if car != "" and ship == null else 1):
		var at := Transform3D(b, p + up * 0.05 * k)
		why = _in_the_way(at, box, 0.14 if up != Vector3.UP and car == "" or hit.get("ground", false) and car == "" else 0.03, ship)
		if why == "":
			if car != "":
				return {"at": at, "light": "out", "car": car}
			return _there(at, hit)
	return {}


## Is the back of a car, at this place, wide and long enough for a piece turned like this?
func _fits(yaw: float, box: AABB, frame: Transform3D, p: Vector3, car: String) -> bool:
	var way := wrapf(yaw - atan2(frame.basis.z.x, frame.basis.z.z), -PI, PI)
	var wide := absf(cos(way)) * box.size.x + absf(sin(way)) * box.size.z
	var deep := absf(sin(way)) * box.size.x + absf(cos(way)) * box.size.z
	var q := frame.affine_inverse() * p
	return _rooms_in(car).any(func(r): return (r as AABB).grow(0.05).has_point(q) and wide <= r.size.x + 0.01 and deep <= r.size.z + 0.01)


## The way out of the nearest wall (or side of a truck) around a place, or zero.
func _wall_near(p: Vector3, box: AABB) -> Vector3:
	var far := maxf(box.size.x, box.size.z) * 0.5 + SNAP
	var best := Vector3.ZERO
	var from := p + Vector3.UP * 0.35
	for k in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0 + player.rotation.y)
		var q := PhysicsRayQueryParameters3D.create(from, from + way * far, 1, [player.get_rid()])
		q.hit_back_faces = true
		var r := player.get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty() or absf((r.normal as Vector3).y) > 0.3 or (r.collider as Node).is_in_group("furniture") or r.collider is CharacterBody3D:
			continue
		var n := Vector3(r.normal.x, 0, r.normal.z).normalized()
		if n.dot(way) > 0.0:
			n = -n
		# How far the wall is, not how far along this line.
		var d := absf((r.position - from).dot(n))
		if d < far:
			far = d
			best = n
	return best


## Moves a piece out of what its sides stick in, and up to what they nearly touch.
func _flush(p: Vector3, b: Basis, box: AABB, reach: float) -> Vector3:
	for a in 2:
		var axis: Vector3 = b.x if a == 0 else b.z
		var across: Vector3 = b.z if a == 0 else b.x
		var half: float = (box.size.x if a == 0 else box.size.z) * 0.5
		var wide: float = (box.size.z if a == 0 else box.size.x) * 0.5
		var gaps := [INF, INF]
		for s in 2:
			var way := axis * (1.0 if s == 0 else -1.0)
			for o: float in [-0.8, 0.0, 0.8]:
				for high: float in [0.12, minf(box.size.y * 0.8, 1.2)]:
					var from := p + b.y * high + across * wide * o
					var q := PhysicsRayQueryParameters3D.create(from, from + way * (half + reach + 0.01), 1, [player.get_rid()])
					q.hit_back_faces = true
					var r := player.get_world_3d().direct_space_state.intersect_ray(q)
					if not r.is_empty() and absf((r.normal as Vector3).y) < 0.4:
						gaps[s] = minf(gaps[s], from.distance_to(r.position) - half)
		if gaps[0] == INF and gaps[1] == INF:
			continue
		var s := 0 if gaps[0] < gaps[1] else 1
		p += axis * (1.0 if s == 0 else -1.0) * (gaps[s] - 0.008)
	return p


## All of it between the sides of the bed.
func _into_the_back(p: Vector3, b: Basis, box: AABB, frame: Transform3D, car: String) -> Vector3:
	var back := frame.affine_inverse()
	var q := back * p
	var foot := Transform3D((back.basis * b).orthonormalized(), Vector3.ZERO) * AABB(Vector3(box.position.x, 0, box.position.z), Vector3(box.size.x, 0.05, box.size.z))
	why = "It doesn't fit in there"
	for room: AABB in _rooms_in(car):
		if not room.grow(0.05).has_point(q) or foot.size.x > room.size.x + 0.01 or foot.size.z > room.size.z + 0.01:
			continue
		why = ""
		q.x = clampf(q.x, room.position.x - foot.position.x, maxf(room.end.x - foot.end.x, room.position.x - foot.position.x))
		q.z = clampf(q.z, room.position.z - foot.position.z, maxf(room.end.z - foot.end.z, room.position.z - foot.position.z))
		return _on_deck(q, foot, box.size.y, frame, car) if BoatLoad.is_boat(car) else frame * q
	return p


## The same on a boat: not over its side, and down on whatever is there. All of a piece of furniture has to stand on it, a small thing only
## its middle. q, foot: in the boat's space.
func _on_deck(q: Vector3, foot: AABB, tall: float, frame: Transform3D, car: String) -> Vector3:
	var ship := stash.laid.boat(car)
	var wide := minf(BoatLoad.wide_at(ship, q.z + foot.position.z), BoatLoad.wide_at(ship, q.z + foot.end.z))
	if foot.size.x > wide * 2.0:
		why = "It doesn't fit in there"
		return frame * q
	q.x = clampf(q.x, -wide - foot.position.x, wide - foot.end.x)
	var there := _deck_at(q, frame, car)
	if there.is_empty():
		why = "There is no floor there"
		return frame * q
	q = there[0]
	if _whole:
		for x: float in [foot.position.x + 0.04, foot.end.x - 0.04]:
			for z: float in [foot.position.z + 0.04, foot.end.z - 0.04]:
				var corner := _deck_at(q + Vector3(x, 0, z), frame, car)
				if corner.is_empty() or absf((corner[0] as Vector3).y - q.y) > 0.07:
					why = "There is no room for it there"
					return frame * q
	why = BoatLoad.in_the_way(ship, AABB(q + Vector3(foot.position.x, 0.01, foot.position.z), Vector3(foot.size.x, maxf(tall - 0.02, 0.01), foot.size.z)))
	return frame * q


## [what one could stand something on over or under this place on a boat, in its space], or [].
func _deck_at(q: Vector3, frame: Transform3D, car: String) -> Array:
	var hit := meet(frame * (q + Vector3.UP * 0.12), frame * (q - Vector3.UP * 0.9))
	return [] if hit.is_empty() or _car_of(hit) != car or (hit.normal as Vector3).y < 0.64 else [frame.affine_inverse() * (hit.position as Vector3)]


## What is where it would stand, or "". low: this much at the bottom doesn't count. ship: the boat it stands on.
func _in_the_way(at: Transform3D, box: AABB, low: float, ship: Boat = null) -> String:
	var shape := BoxShape3D.new()
	low = minf(low, box.size.y * 0.5)
	shape.size = Vector3(maxf(box.size.x - 0.03, 0.02), maxf(box.size.y - low - 0.01, 0.02), maxf(box.size.z - 0.03, 0.02))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, low + shape.size.y * 0.5, 0))
	q.collision_mask = 1 | FenceKit.OPEN_LAYER | player.collision_layer
	if ship != null and not BoatCatalog.has_motor(ship.id):
		q.exclude = [ship.get_rid()]         # solid all through, see BoatLoad
	var hits := player.get_world_3d().direct_space_state.intersect_shape(q, 8)
	if hits.is_empty():
		# Furniture is hollow: something as big as this could stand right inside. (A chair under a table is much smaller.)
		var mid := at * Vector3(0, box.size.y * 0.5, 0)
		for e: Array in world.pieces_at(mid) if _whole else []:
			var other: Vector3 = e[1]
			var q2 := at.affine_inverse() * ((e[0] as Transform3D) * (other * 0.5))
			var share := (box.size.x * box.size.y * box.size.z) / maxf(other.x * other.y * other.z, 0.001)
			if box.grow(0.02).has_point(q2) and share > 0.4 and share < 2.5:
				return "There is no room for it there"
		return ""
	return "You are in the way yourself" if hits.all(func(h): return h.collider == player) else "There is no room for it there"


func _there(at: Transform3D, _hit: Dictionary) -> Dictionary:
	var light: String = stash.laid.light_at(at.origin).light
	if light == "out" and _hit.get("ground", false):
		at.origin = stash.laid.on_ground(at.origin)
	return {"at": at, "light": light}


## Moves it so far that it doesn't stick in what is beside it.
func _off_walls(p: Vector3, b: Basis, box: AABB) -> Vector3:
	var mid := p + Vector3.UP * minf(maxf(box.size.y * 0.5, 0.03), 0.6)
	for axis: Vector3 in [b * Vector3.RIGHT, b * Vector3.BACK]:
		var half: float = box.size.x * 0.5 if axis == b * Vector3.RIGHT else box.size.z * 0.5
		for s: float in [1.0, -1.0]:
			var hit := meet(mid, mid + axis * s * (half + 0.005))
			if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.5:
				var into := half + 0.005 - mid.distance_to(hit.position)
				mid -= axis * s * into
				p -= axis * s * into
	return p


## What a line in the scene meets first: walls, floors and the ground, furniture as it is drawn (with its boards and openings), and
## what was put down before. {"position", "normal", "ground": it may slope} or {}.
func meet(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [player.get_rid()])
	q.hit_back_faces = true              # (the floors of basements are seen from behind)
	for b: Boat in stash.boats.live.values():
		if b.global_position.distance_squared_to(from) > 64.0:
			continue
		var on := BoatLoad.meets(b, from, to)
		if not on.is_empty():
			q.exclude = q.exclude + [b.get_rid()]
			if best.is_empty() or from.distance_squared_to(on.position) < from.distance_squared_to(best.position):
				best = on.merged({"moves": true, "car": BoatLoad.sign_of(b)})
	for _k in 12:
		var r := player.get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			break
		var c: Object = r.collider
		if (c as Node).has_meta("props"):
			q.exclude = q.exclude + [r.rid]          # looked at below, better
			continue
		if best.is_empty() or from.distance_squared_to(r.position) < from.distance_squared_to(best.position):
			best = {"position": r.position, "normal": r.normal, "moves": c is Vehicle or c is CharacterBody3D or c is RigidBody3D, "ground": true, "car": Laid.ride_of(c)}
		break
	var f := world.furniture_at(from, to)
	if not f.is_empty() and (best.is_empty() or from.distance_squared_to(f.position) < from.distance_squared_to(best.position)):
		best = f
	for e: Array in stash.laid.near(from, from.distance_to(to)):
		var back := (e[1] as Transform3D).affine_inverse()
		var box: AABB = ItemLooks.of(e[0].it).box
		var a := back * from
		var hit: Variant = null if box.has_point(a) else box.intersects_segment(a, back * to)
		if hit == null:
			continue
		var p: Vector3 = e[1] * (hit as Vector3)
		if best.is_empty() or from.distance_squared_to(p) < from.distance_squared_to(best.position):
			var o: Vector3 = ((hit as Vector3) - box.get_center()) / (box.size * 0.5).max(Vector3.ONE * 0.001)
			var side := o.abs().max_axis_index()
			var n := Vector3.ZERO
			n[side] = signf(o[side])
			best = {"position": p, "normal": (e[1] as Transform3D).basis * n, "car": e[0].get("car", "")}
	return best
