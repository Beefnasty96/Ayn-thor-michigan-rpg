class_name Vehicle
extends RigidBody3D
## Four-wheeled vehicle physics shared by everything drivable. A subclass (see atv.gd)
## fills in the numbers, collision and looks.
##
## Each wheel is a spring and damper reaching down from the body to the surface under it,
## plus a tyre that can only push so hard before it slides. Forward is -Z and the origin
## sits on the ground between the wheels when parked.

class Wheel:
	var mount := Vector3.ZERO     ## wheel centre with the suspension fully compressed
	var radius := 0.27
	var steers := false
	var driven := false
	var drop := 0.0               ## how far the wheel hangs below the mount right now
	var grounded := false
	var spin := 0.0               ## radians rolled, for the model
	var slip := 0.0               ## 0 gripping .. 1 sliding
	var steer := 0.0
	var center := Vector3.ZERO    ## wheel centre in body space
	var spring := 0.0             ## its own numbers, 0 for those of the vehicle
	var damping := 0.0
	var grip := 1.0               ## how much of the vehicle's grip and brakes it has
	var brake := 1.0

# --- what a subclass sets
var tow: Vehicle                 ## the trailer it pulls, or null
var load_bodies: Array[RID] = []          ## bodies of what rides in the back: the wheels don't stand on it
var title := "Vehicle"
var wheels: Array[Wheel] = []
var travel := 0.26               ## suspension travel, m
var spring := 8200.0             ## N/m per wheel
var damping := 900.0             ## N s/m per wheel
var grip_road := 1.0
var grip_dirt := 0.8
var drive_force := 1650.0        ## N at low speed
var power := 30000.0             ## W, limits force at speed
var top_speed := 28.0            ## m/s
var reverse_speed := 5.0
var brake_force := 2400.0
var max_steer := deg_to_rad(34)
var corner_g := 9.0              ## steering is limited so cornering stays under this, m/s^2
var wheelbase := 1.28
var seat := Vector3(0, 0.0, 0.25)       ## where the rider's feet-origin is
var eye := Vector3(0, 1.42, 0.30)
var chase := Vector3(0, 1.0, 4.0)       ## chase camera: height above and distance behind
var step_off := 1.15             ## how far to the side the rider gets off
var reach := 2.6                 ## how close to stand to get on, see gap()
var shows_player := false        ## the player's own body sits on it, see pose_player()
var look_back := 1.2             ## seconds until the view goes back to straight ahead
var hold_view := 1.0             ## and how firmly
var rear_handbrake := false      ## it holds the wheels that don't steer, not the driven ones
var belted := false              ## whoever rides wears a seat belt: a crash hurts them half as much
var shelters := false            ## closed all around: zombies outside can't reach whoever sits in it

# --- controls, -1..1 or 0..1
var gas := 0.0
var brake := 0.0                 ## slows down, then reverses
var steer_input := 0.0           ## +1 = left
var lean := 0.0                  ## +1 = nose down (rider forward)
var handbrake := false

var streamer: WorldStreamer
var rider: Node3D                ## who is riding, or null
var speed := 0.0                 ## signed forward speed, m/s
var on_ground := 0               ## wheels touching
var on_road := false
var air_time := 0.0
var water_depth := 0.0

static var sun_way := Vector3(0.43, 0.67, 0.61)      ## to the sun
var painted: Array[GeometryInstance3D] = []          ## what vehicle.gdshader draws of it
var sunlit := 1.0                ## 0: all of it is in the shade
var _sun := 1.0
var _sun_timer := 0.0

var _steer := 0.0
var _water_timer := 0.0
var _water_level := -INF
var _current := Vector3.ZERO
var _still := 0.0
var _stuck := 0.0
var _waiting := false            ## frozen because the ground here isn't loaded
var _held_velocity := Vector3.ZERO


const CRASH := 7.0               ## m/s of speed lost or gained at once that hurts
const MOMENT := 3                ## physics steps that count as at once

## Hit something: the speed changed by so many m/s in a moment. Only while somebody rides.
signal crashed(change: float)
var _speeds: Array[Vector3] = [] ## of the last few steps


func _init() -> void:
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM


func setup(world: WorldStreamer) -> void:
	streamer = world
	streamer.origin_shifted.connect(_recenter)
	streamer.digs.changed.connect(func(at: Vector3, _volume: float, _added: bool):
		if freeze and not _waiting and at.distance_to(global_position) < 4.0:
			_still = 0.0             # somebody dug under the parked wheels
			freeze = false)


## The scene has a new middle.
func _recenter(by: Vector3) -> void:
	global_position -= by


func _ready() -> void:
	gravity_scale = 1.2
	continuous_cd = true
	can_sleep = false
	collision_mask = 1 | FenceKit.OPEN_LAYER
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.6


## Put the vehicle down at a world point, standing still.
func place(world_xy: Vector2, yaw: float) -> void:
	var s := streamer.surface_at(world_xy, INF)
	var y: float = s[0] if not s.is_empty() else streamer.height_at(world_xy)
	var n: Vector3 = s[1] if not s.is_empty() else Vector3.UP
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	fwd = (fwd - n * fwd.dot(n)).normalized()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false
	_still = 0.0
	_stuck = 0.0
	_speeds.clear()
	global_transform = Transform3D(Basis(fwd.cross(n), n, -fwd), streamer.to_scene(world_xy, y + 0.12))


func heading() -> float:
	var f := -global_transform.basis.z
	if Vector2(f.x, f.z).length_squared() < 0.01:
		f = global_transform.basis.y * (-1.0 if f.y > 0.0 else 1.0)
	return atan2(-f.x, -f.z)


## How far it is from somebody who stands at p.
func gap(p: Vector3) -> float:
	return global_position.distance_to(p)


## What X does here, for the line at the bottom of the screen.
func offer() -> String:
	return "Ride %s" % title


func approach(who: Player) -> void:
	who.get_on(self)


## Where the rider can step off, best first, seen from the vehicle.
func step_offs() -> Array:
	return [Vector3(-step_off, 0, 0.1), Vector3(step_off, 0, 0.1), Vector3(0, 0, 1.5), Vector3(0, 0, -1.6)]


## Where a trailer is hitched to it, INF if none can be.
func ball() -> Vector3:
	return Vector3.INF


## A place (of the world) to get up to, if there is a better one than beside it: INF if not.
func way_out() -> Vector3:
	return Vector3.INF


## Moves the player's body along, if it shows_player.
func pose_player(_who: Player) -> void:
	pass


func mount_rider(who: Node3D) -> void:
	rider = who
	freeze = false
	_still = 0.0


func release_rider() -> void:
	rider = null
	gas = 0.0
	brake = 0.0
	steer_input = 0.0
	lean = 0.0
	handbrake = false


## The shader of vehicles knows no shadows: is this one in the shade of a building, a hill or a tree?
func _find_sun(delta: float) -> void:
	if painted.is_empty():
		return
	_sun_timer -= delta
	if _sun_timer <= 0.0:
		_sun_timer = 0.6 if freeze else 0.08
		var space := get_world_3d().direct_space_state
		var seen := 0.0
		var who: Array[RID] = [get_rid()]
		if rider is CollisionObject3D:
			who.append((rider as CollisionObject3D).get_rid())
		for z: float in [-0.7, 0.0, 0.7]:
			var from := global_transform * Vector3(0, 0.8, z)
			var q := PhysicsRayQueryParameters3D.create(from, from + sun_way * 150.0, 1, who)
			q.hit_back_faces = true
			if space.intersect_ray(q).is_empty():
				seen += 1.0 / 3.0
		_sun = seen * _through_trees(global_position + Vector3.UP * 0.8) if seen > 0.0 else 0.0
	if absf(_sun - sunlit) > 0.001:
		sunlit = move_toward(sunlit, _sun, delta * 6.0)
		for g in painted:
			g.set_instance_shader_parameter("sunlit", sunlit)


## How much sun the trees let through to p.
func _through_trees(p: Vector3) -> float:
	const FAR := 45.0
	var k := streamer.tile_of(streamer.to_world(p))
	if not streamer._loaded.has(k) or streamer._loaded[k].get("woods", {}).is_empty():
		return 1.0
	var w: Dictionary = streamer._loaded[k].woods
	var at := streamer.to_tile(k, p)
	var to := at + sun_way * FAR
	var out := 1.0
	for y in range(floori((minf(at.z, to.z) - 6.0) / Woods.CELL), floori((maxf(at.z, to.z) + 6.0) / Woods.CELL) + 1):
		for x in range(floori((minf(at.x, to.x) - 6.0) / Woods.CELL), floori((maxf(at.x, to.x) + 6.0) / Woods.CELL) + 1):
			for n: int in w.cells.get(Vector2i(x, y), PackedInt32Array()):
				# Its crown as a ball.
				var m: int = w.model[n]
				var size: float = w.size[n]
				var wide := TreeModels.half[m] * size * 0.75
				var mid := (w.at[n] as Vector3) + Vector3.UP * maxf(TreeModels.top[m] * size - wide, TreeModels.top[m] * size * 0.55)
				var way := (mid - at).dot(sun_way)
				if way > 0.0 and mid.distance_to(at + sun_way * way) < wide:
					out = minf(out, 0.3)
	return out


func _physics_process(delta: float) -> void:
	if streamer == null:
		return
	_find_sun(delta)
	if freeze and rider == null and not _waiting:
		_animate(delta)
		return
	if not _there():
		_speeds.clear()
		return
	_feel()
	var w := streamer.to_world(global_position)
	var ground: Array = streamer.surface_at(w, global_position.y + 0.5)
	_update_water(w, ground[0], delta)
	_drive(delta)
	_assist(delta)
	_park(delta)
	_animate(delta)


## A sudden stop is felt by whoever rides. Springs take longer than that, also after a jump.
func _feel() -> void:
	if rider == null:
		_speeds.clear()
		return
	_speeds.append(linear_velocity)
	if _speeds.size() <= MOMENT:
		return
	var was: Vector3 = _speeds.pop_front()
	# Bouncing back doesn't make it worse than stopping dead.
	var change := minf((linear_velocity - was).length(), maxf(was.length(), linear_velocity.length()))
	if change > CRASH:
		_speeds.clear()
		crashed.emit(change)


## Is the ground here loaded? If not, hang on until it is. And never end up under the world.
func _there() -> bool:
	var w := streamer.to_world(global_position)
	if not streamer.has_surface(w):
		if not _waiting:
			_waiting = true
			_held_velocity = linear_velocity
			freeze = true
		return false
	if _waiting:
		_waiting = false
		freeze = false
		linear_velocity = _held_velocity
	var ground: Array = streamer.surface_at(w, global_position.y + 0.5)
	if global_position.y < float(ground[0]) - 1.5:
		place(w, heading())
		return false
	return true


func _update_water(w: Vector2, ground: float, delta: float) -> void:
	_water_timer -= delta
	if _water_timer <= 0.0:
		_water_timer = 0.2
		var wt := streamer.water_at(w)
		_water_level = -INF if wt.is_empty() else wt[0]
		_current = Vector3.ZERO if wt.is_empty() else Vector3(wt[1], 0.0, wt[2])
	water_depth = maxf(_water_level - maxf(global_position.y, ground), 0.0)
	if water_depth <= 0.15:
		return
	var wet := minf(water_depth, 1.0)
	apply_central_force((_current - linear_velocity) * mass * wet * 1.8)      # carried by the current
	apply_torque(-angular_velocity * mass * wet * 0.8)
	# Fat tyres float: deep water carries the machine, low and slow, back to shore.
	var up := global_transform.basis.y
	apply_torque(up.cross(Vector3.UP) * mass * wet * 3.0)      # the floating tyres hold it level
	for wh in wheels:
		var c := global_transform * wh.center
		var under := clampf((_water_level - c.y) / 0.7, 0.0, 1.0)
		apply_force(Vector3.UP * under * 1.6 * mass * 9.8 * gravity_scale / wheels.size(), c - global_position)
	if on_ground == 0 and rider != null:
		var paddle := gas - brake * 0.7
		apply_central_force(-global_transform.basis.z * paddle * mass * 4.5)
		apply_torque(up * steer_input * (0.4 + absf(paddle)) * 110.0)


func _drive(delta: float) -> void:
	var xf := global_transform
	var up := xf.basis.y
	speed = linear_velocity.dot(-xf.basis.z)
	var g := 9.8 * gravity_scale
	# Steering eases in, and at speed only turns as far as the tyres can hold.
	var limit := minf(max_steer, atan(wheelbase * corner_g / maxf(speed * speed, 0.1)))
	_steer = move_toward(_steer, clampf(steer_input, -1.0, 1.0) * limit, delta * 2.6)

	var want := 0.0       # drive force along the vehicle, N
	var stop := 0.0       # braking force, N
	var wet := clampf(1.0 - water_depth * 0.9, 0.25, 1.0)
	if gas > 0.02:
		if speed < -0.5:
			stop = brake_force * gas
		else:
			var fade := clampf((top_speed - speed) / 3.0, 0.0, 1.0)
			want = gas * minf(drive_force, power / maxf(speed, 1.0)) * fade * wet
	if brake > 0.02:
		if speed > 0.8:
			stop = brake_force * brake
		elif gas < 0.02:
			want = -brake * drive_force * 0.6 * clampf((reverse_speed + speed) / 1.5, 0.0, 1.0) * wet
	if rider == null:
		stop = brake_force
	elif gas < 0.02 and brake < 0.02:
		# Engine braking, enough to hold still on a gentle slope.
		stop = maxf(stop, mass * (3.0 if absf(speed) < 1.0 else 0.9))

	var touching := 0
	var road := 0
	var driven := 0
	for wh in wheels:
		if wh.driven:
			driven += 1
	var share := mass / wheels.size()
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	skip.append_array(load_bodies)
	if rider is CollisionObject3D:
		skip.append(rider.get_rid())
	for wh in wheels:
		wh.steer = _steer if wh.steers else 0.0
		var top := xf * wh.mount
		var reach := travel + wh.radius
		# The surface under the wheel: terrain and roads, or a floor or ramp the ray finds.
		var gp := Vector3.ZERO
		var gn := Vector3.UP
		var found := false
		var s := streamer.surface_at(streamer.to_world(top), top.y)
		if not s.is_empty():
			gp = Vector3(top.x, s[0], top.z)
			gn = s[1]
			s[2] = _is_firm(s, top)
			found = true
		var q := PhysicsRayQueryParameters3D.create(top + up * 0.25, top - up * reach, 1, skip)
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and hit.normal.y > 0.5 and (not found or hit.position.y > gp.y + 0.03):
			gp = hit.position
			gn = hit.normal
			found = true
		var facing := up.dot(gn)
		var dist := INF
		if found and facing > 0.3:
			dist = (top - gp).dot(gn) / facing
		wh.grounded = dist < reach
		if not wh.grounded:
			wh.drop = move_toward(wh.drop, travel, delta * 2.0)
			wh.slip = 0.0
			var target := speed + (6.0 * gas if wh.driven else 0.0)
			wh.spin -= target / wh.radius * delta
			continue
		touching += 1
		if not s.is_empty() and s[2]:
			road += 1
		var contact := top - up * dist
		var vel := linear_velocity + angular_velocity.cross(contact - (xf * center_of_mass))
		var squeeze := reach - dist
		var k := wh.spring if wh.spring > 0.0 else spring
		var load_n := k * minf(squeeze, travel) - (wh.damping if wh.damping > 0.0 else damping) * vel.dot(gn)
		if squeeze > travel:
			load_n += (squeeze - travel) * maxf(60000.0, k * 3.0)     # bump stop
		load_n = clampf(load_n, 0.0, mass * g * 2.5)
		wh.drop = clampf(dist - wh.radius, 0.0, travel)
		apply_force(gn * load_n, contact - xf.origin)

		# Tyre: cancel sideways slip and pass on engine and brakes, up to the grip limit.
		var dir := (-xf.basis.z).rotated(up, wh.steer)
		dir = (dir - gn * dir.dot(gn)).normalized()
		var side := gn.cross(dir)
		var v_long := vel.dot(dir)
		var v_side := vel.dot(side)
		var grip: float = (grip_road if s.size() > 0 and s[2] else grip_dirt) * load_n * wh.grip
		var held := handbrake and (not wh.steers if rear_handbrake else wh.driven)
		if held:
			grip *= 0.6
		var f_long := 0.0
		if wh.driven:
			f_long += want / driven
		var hold := stop / wheels.size() * wh.brake
		if held:
			hold = maxf(hold, brake_force * 0.5)
		hold += share * 0.12 * minf(absf(v_long), 1.0)     # rolling resistance
		f_long -= clampf(v_long * share / delta * 0.5, -hold, hold)
		var f_side := -v_side * share / delta * 0.35
		var total := sqrt(f_long * f_long + f_side * f_side)
		wh.slip = clampf(total / maxf(grip, 1.0) - 1.0, 0.0, 1.0)
		if total > grip:
			f_long *= grip / total
			f_side *= grip / total
		# Acting partway up to the centre of mass keeps a top-heavy machine off its side.
		var arm := contact.lerp(xf * center_of_mass, 0.55) - xf.origin
		apply_force(dir * f_long + side * f_side, arm)
		wh.spin -= (v_long + (3.0 * wh.slip * gas if wh.driven else 0.0)) / wh.radius * delta
	on_ground = touching
	on_road = road * 2 > wheels.size()
	air_time = 0.0 if touching > 0 or water_depth > 0.15 else air_time + delta
	# Air drag.
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.55)


## Does a wheel at p stand on a road? s: from streamer.surface_at().
func _is_firm(s: Array, _p: Vector3) -> bool:
	return s[2]


## What a rider does with their weight: keeps it from rolling over, and tips it in the air.
func _assist(delta: float) -> void:
	var b := global_transform.basis
	if rider != null:
		var roll := atan2(b.x.y, b.y.y)
		var roll_rate := angular_velocity.dot(b.z)
		if absf(roll) < 1.3:
			apply_torque(b.z * (-roll * (90.0 if on_ground > 0 else 220.0) - roll_rate * 45.0))
		var pitch_rate := angular_velocity.dot(b.x)
		if on_ground == 0:
			apply_torque(b.x * (-lean * 420.0 - pitch_rate * 90.0))
			apply_torque(b.y * (steer_input * 60.0 - angular_velocity.dot(b.y) * 40.0))
		else:
			apply_torque(b.x * -lean * 160.0)
	_get_up(delta)


## On its side or roof and going nowhere: get it back on its wheels.
func _get_up(delta: float) -> void:
	var tilt := acos(clampf(global_transform.basis.y.y, -1.0, 1.0))
	var drift := _current if water_depth > 0.15 else Vector3.ZERO
	if tilt > deg_to_rad(60) and (linear_velocity - drift).length() < 1.5:
		_stuck += delta
		if _stuck > 1.2:
			righten()
	else:
		_stuck = 0.0


func righten() -> void:
	var yaw := heading()
	_stuck = 0.0
	_speeds.clear()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 0.5)


## An empty vehicle that has come to rest stops simulating altogether.
func _park(delta: float) -> void:
	if rider == null and on_ground >= 3 and linear_velocity.length() < 0.3 and angular_velocity.length() < 0.2:
		_still += delta
		if _still > 0.6:
			freeze = true
	else:
		_still = 0.0


## Update wheel positions, then let the subclass move its model.
func _animate(delta: float) -> void:
	for wh in wheels:
		wh.center = wh.mount - Vector3(0, wh.drop, 0)
	_pose(delta)


func _pose(_delta: float) -> void:
	pass
