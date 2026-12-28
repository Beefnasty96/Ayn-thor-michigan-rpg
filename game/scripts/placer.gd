class_name Placer
extends CanvasLayer
## Putting down something one carries, as in Project Zomboid: it shows where one looks, on the floor, a table, a shelf, another box
## or, if it can hang, on a wall. It stays there, nothing falls.
##   A, RT or left click   put it down     L1 and R1, or Q and Tab   turn it     B, X or Esc   keep it

const REACH := 2.3                   ## from the eyes, meters
const TURN := 2.4                    ## radians a second while a button is held
const STEP := PI / 12.0              ## ... and for a tap

signal placed(it: Dictionary)

var player: Player
var world: WorldStreamer
var stash: Stash
var item := {}                       ## what is being put down, or {}
var turn := 0.0                      ## against the way the player looks
var where := {}                      ## {"at": Transform3D in the scene, "light"} or {} if it can't go there
var why := ""                        ## why not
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
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func is_open() -> bool:
	return not item.is_empty()


## Starts with something out of the player's list.
func begin(it: Dictionary) -> void:
	stop()
	if player.vehicle != null or player.flying or player.climbing() or player.health.dead:
		player.said.emit("Not from here.")
		return
	item = it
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
	item = {}
	where = {}
	_ghost.visible = false
	_hint.visible = false
	player.placing = false


func _process(delta: float) -> void:
	if item.is_empty():
		return
	_asleep -= delta
	if _asleep < 0.0 and player.process_mode == Node.PROCESS_MODE_DISABLED:
		stop()                               # some menu
		return
	if player.vehicle != null or player.flying or player.climbing() or player.health.dead or not stash.carry.list.any(func(o): return is_same(o, item)):
		stop()
		return
	if _held != 0:
		_hold += delta
		if _hold > 0.25:
			turn += _held * TURN * delta
	_tick += 1
	if _tick % 2 == 0:
		_aim()
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "%s\n%s" % [Items.title(item) if why == "" else why, "A   Put it here      L1  R1   Turn      B   Keep it" if pad else "Click   Put it here      Q  Tab   Turn      Esc   Keep it"]


func _input(event: InputEvent) -> void:
	if item.is_empty() or player.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	var took := true
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
		var pulled: bool = event.axis_value > 0.5
		if pulled and not _pulled and _asleep < 0.0:
			put()
		_pulled = pulled
	elif event.is_action_pressed("menu_no") or event.is_action_pressed("interact"):
		if _asleep < 0.0:
			stop()
	elif event.is_action_pressed("jump") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if _asleep < 0.0:
			put()
	elif event.is_action("page_before") or event.is_action("page_after"):
		var by := 1 if event.is_action("page_before") else -1
		if event.is_pressed() and not event.is_echo():
			turn += STEP * by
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
	var it := item
	if int(item.get("n", 1)) > 1:
		it = item.duplicate()
		it["n"] = 1
	stash.carry.sync()
	if stash.laid.put(it, where.at).is_empty():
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
	if hit.get("moves", false):
		why = "Not on a vehicle"
		return {}
	var p := _off_walls(hit.position, Basis(Vector3.UP, yaw), box)
	if p != hit.position:
		var again := meet(p + Vector3.UP * 0.1, p + Vector3.DOWN * 0.3)
		if again.is_empty() or (again.normal as Vector3).y < 0.64:
			why = "There is no room for it there"
			return {}
		p = again.position
	return _there(Transform3D(Laid.tilt(n if hit.get("ground", false) else Vector3.UP, yaw), p), hit)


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
	for _k in 12:
		var r := player.get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			break
		var c: Object = r.collider
		if (c as Node).has_meta("props"):
			q.exclude = q.exclude + [r.rid]          # looked at below, better
			continue
		best = {"position": r.position, "normal": r.normal, "moves": c is Vehicle or c is CharacterBody3D or c is RigidBody3D, "ground": true}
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
			best = {"position": p, "normal": (e[1] as Transform3D).basis * n}
	return best
