class_name CastTest
extends Node
## Automated check of the people and zombies.
##   godot --headless -- --cast=1                 prints AUTOTEST cast lines
##   godot -- --cast=views --shot=out.png         saves pictures of them in the world

const MOVES := {
	"person": ["idle", "walk", "run", "fall", "punch", "shove", "stomp", "struck", "winded", "limp_l", "limp_r", "vault", "swim", "tread", "die", "sneak", "creep"],
	"zombie": ["idle", "walk", "run", "attack", "hit", "die", "stare", "plod", "hunt", "lurch", "thump", "bite", "stagger", "stumble", "knock_back", "fall_down", "tumble",
		"lie", "lie_back", "get_up_back", "get_up_front", "die_back", "die_down"]}
## Moves that aren't made on the ground: joint heights that are right for them.
const ELSEWHERE := {"vault": [-0.10, 0.60], "swim": [0.5, 1.2], "tread": [-0.10, 0.60], "tumble": [-0.10, 0.9]}

var main: Node3D
var player: Player
var _failed := false


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	player.set_flying(false)
	await _wait(2.0)
	if args.has("path"):
		await _views(args.path)
	else:
		await _check()
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST cast %s: %s" % ["ok" if ok else "FAILED", what])


func _check() -> void:
	var bones := []
	for kind: String in Character.PEOPLE + Character.ZOMBIES:
		var c := Character.create(kind)
		main.add_child(c)
		var names := []
		for b in c.skeleton.get_bone_count():
			names.append(c.skeleton.get_bone_name(b))
		names.sort()
		if bones.is_empty():
			bones = names
		var want: Array = MOVES.zombie if c.is_zombie() else MOVES.person
		var tris := []
		for g: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			for s in g.mesh.get_surface_count():
				tris.append(g.mesh.surface_get_array_index_len(s) / 3)
		_say("%s: %d bones, triangles %s, moves %s" % [kind, names.size(), tris, ", ".join(c.moves.get_animation_list())],
			names == bones and want.all(func(m): return c.moves.has_animation(m)))
		# Every move really moves the hands, and keeps the feet or the body near the ground.
		for m: String in want:
			c.moves.play(m)
			c.moves.seek(0.0, true)
			var low := INF
			var travel := 0.0
			var floats := -INF               # the joint nearest to the ground, when it is farthest from it
			var hand := c.skeleton.find_bone("hand_r")
			var was := c.skeleton.get_bone_global_pose(hand).origin
			var length := c.moves.get_animation(m).length
			for i in 13:
				c.moves.seek(length * i / 12.0, true)
				var now := c.skeleton.get_bone_global_pose(hand).origin
				travel += now.distance_to(was)
				was = now
				var here := INF
				for b: String in ["ball_l", "ball_r", "pelvis", "head", "spine_03", "hand_l", "hand_r"]:
					here = minf(here, c.skeleton.get_bone_global_pose(c.skeleton.find_bone(b)).origin.y)
				low = minf(low, here)
				floats = maxf(floats, here)
			var between: Array = ELSEWHERE.get(m, [-0.05, 0.25])
			if travel < 0.005 or low < between[0] or low > between[1] or (floats > 0.22 and not m in ELSEWHERE and m != "run"):
				_say("%s %s: hand moved %.2f m, lowest joint %.2f to %.2f m" % [kind, m, travel, low, floats], false)
		c.free()

	player.rotation.y += PI              # the ATV is parked in front of us
	player.set_third_person(true)
	await _wait(0.5)
	var back := player.camera.global_position.distance_to(player.eyes())
	_say("third person on foot: body shown, camera %.1f m behind, playing %s" % [back, player.body.moves.current_animation],
		player.body.visible and back > 0.3 and player.body.moves.current_animation == "idle")
	player.auto_move = Vector2(0, -1)
	await _wait(1.0)
	_say("moving %.1f m/s plays %s at %.2fx" % [Vector2(player.velocity.x, player.velocity.z).length(), player.body.moves.current_animation, player.body.moves.speed_scale],
		player.body.moves.current_animation == "run")
	player.auto_move = Vector2(0, 1)
	await _wait(0.5)
	_say("backward runs in reverse", player.body.moves.speed_scale < 0.0)
	player.auto_move = Vector2.ZERO
	player.set_body("woman")
	await _wait(0.3)
	_say("switched to %s" % player.body.kind, player.body.kind == "woman" and player.body.visible)
	player.velocity.y = 6.0
	await _wait(0.25)
	_say("in the air plays %s" % player.body.moves.current_animation, player.body.moves.current_animation == "fall")
	player.set_third_person(false)
	await _wait(0.8)
	_say("first person again", not player.body.visible and player.camera.position.distance_to(Player.EYE) < 0.2)
	for kind: String in Character.ZOMBIES:
		main.show_zombie()
		await _wait(0.2)
		var z: ZombieShow = main.zombie
		_say("%s put %.1f m away, %.2f m above our feet" % [z.actor.kind, z.global_position.distance_to(player.global_position), z.global_position.y - player.global_position.y],
			z.actor.kind == kind and absf(z.global_position.y - player.global_position.y) < 0.6)


## Pictures: the cast in a row, then the player in third person.
func _views(path: String) -> void:
	main.hud.visible = false
	main.gun.out = false
	player.set_look(deg_to_rad(-35.0 + 12.0), -0.06)   # with the sun behind us
	if main.atv != null:
		main.atv.visible = false
	var yaw := player.rotation.y
	var cast := []
	var side := Basis(Vector3.UP, yaw)
	var row: Array = Character.PEOPLE + Character.ZOMBIES
	for i in row.size():
		var c := ZombieShow.new()
		main.add_child(c)
		c.set_process(false)
		c.setup(main.streamer, row[i])
		c.stand(player.global_position + side * Vector3((i - 2) * 0.95, 0, -3.7), yaw + PI)
		cast.append(c)
	await _shoot(path.replace(".png", "_row.png"), 0.4)
	cast[0].actor.play("walk")
	cast[1].actor.play("run")
	cast[2].actor.play("walk")
	cast[3].actor.act("attack")
	cast[4].actor.play("run")
	await _shoot(path.replace(".png", "_moves.png"), 0.45)
	for i in cast.size():
		cast[i].visible = i in [2, 3]
	for i in [2, 3]:
		cast[i].actor.play("idle", 0.0)
		cast[i].stand(player.global_position + side * Vector3((i - 2.5) * 0.6, 0, -1.25), yaw + PI)
	await _shoot(path.replace(".png", "_close.png"), 0.3)
	for c in cast:
		c.queue_free()
	player.set_third_person(true)
	player.auto_move = Vector2(0, -1)
	await _shoot(path.replace(".png", "_third.png"), 0.6)


func _shoot(path: String, after: float) -> void:
	await _wait(after)
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)
