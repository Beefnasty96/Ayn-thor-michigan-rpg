class_name Player
extends CharacterBody3D
## First-person player. Works with the AYN Thor's built-in gamepad, any controller,
## or keyboard + mouse.
##   Left stick / WASD  move           Right stick / mouse  look
##   A / Space          jump           L3 / Shift           sprint
##   Y / F              toggle fly     RT / E, LT / Q       fly up / down
##   R1 (in fly mode)   fly faster
##   Select / T         fast travel to the next town (handled in main.gd)

const WALK_SPEED := 4.5
const SPRINT_SPEED := 8.0
const FLY_SPEED := 40.0
const FLY_FAST := 400.0
const JUMP := 5.0
const GRAVITY := 18.0
const STICK_LOOK := 2.6        # radians per second at full deflection
const MOUSE_LOOK := 0.0025

var flying := false
## Scripted movement for automated tests (stick-style vector, zero = use input).
var auto_move := Vector2.ZERO
var camera: Camera3D
var _pitch := 0.0


func _ready() -> void:
	_setup_input()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	camera = Camera3D.new()
	camera.position.y = 1.65
	camera.fov = 75.0
	camera.near = 0.1
	camera.far = 6000.0
	add_child(camera)
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)


static func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for e in events:
		InputMap.action_add_event(action, e)


static func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


static func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


static func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func _setup_input() -> void:
	if InputMap.has_action("move_forward"):
		return
	_bind("move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1)])
	_bind("move_back", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1)])
	_bind("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1)])
	_bind("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1)])
	_bind("look_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_bind("look_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_bind("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_bind("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_bind("jump", [_key(KEY_SPACE), _btn(JOY_BUTTON_A)])
	_bind("sprint", [_key(KEY_SHIFT), _btn(JOY_BUTTON_LEFT_STICK)])
	_bind("toggle_fly", [_key(KEY_F), _btn(JOY_BUTTON_Y)])
	_bind("fly_up", [_key(KEY_E), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	_bind("fly_down", [_key(KEY_Q), _axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	_bind("fly_fast", [_key(KEY_CTRL), _btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_bind("toggle_mouse", [_key(KEY_ESCAPE)])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(Vector2(event.relative.x, event.relative.y) * MOUSE_LOOK)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("toggle_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("toggle_fly"):
		set_flying(not flying)


func set_flying(on: bool) -> void:
	flying = on
	velocity = Vector3.ZERO
	# No collision while flying so you can cross the map freely.
	collision_mask = 0 if on else 1


func set_look(yaw: float, pitch: float) -> void:
	rotation.y = yaw
	_pitch = clampf(pitch, -1.5, 1.5)
	camera.rotation.x = _pitch


func _look(d: Vector2) -> void:
	rotation.y -= d.x
	_pitch = clampf(_pitch - d.y, -1.5, 1.5)
	camera.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		_look(stick * STICK_LOOK * delta)
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if auto_move != Vector2.ZERO:
		move = auto_move
	if flying:
		var speed := FLY_FAST if Input.is_action_pressed("fly_fast") else FLY_SPEED
		var dir := camera.global_transform.basis * Vector3(move.x, 0, move.y)
		dir.y += Input.get_action_strength("fly_up") - Input.get_action_strength("fly_down")
		velocity = dir.limit_length(1.0) * speed
		global_position += velocity * delta
		return
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	var wish := (transform.basis * Vector3(move.x, 0, move.y)) * speed
	velocity.x = wish.x
	velocity.z = wish.z
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
