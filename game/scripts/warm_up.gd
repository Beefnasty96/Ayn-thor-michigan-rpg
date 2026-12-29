class_name WarmUp
extends Node3D
## The graphics chip gets a program of its own for every kind of thing: a zombie, a shirt with a hole in it, a bullet hole, a puff of
## dust, an empty case. Building one takes it up to a tenth of a second and more, and it builds it the first time such a thing is in
## the picture, which stands still for that long: in the middle of a fight. So one of each is drawn right at the start, in front of
## the eyes and smaller than a pixel, while the world is still coming in and a frame more or less is all the same. After that Godot
## and the driver keep the programs, also for the next time the game is started.

const FRAMES := 24                   ## so many pictures with them in it
const SMALL := 0.0002                ## a zombie is a third of a millimeter tall, ...
const AHEAD := 0.3                   ## ... this far in front of the eyes, in meters

var _left := FRAMES
var _made := false


static func begin(main: Node3D, bullets: Bullets) -> WarmUp:
	var w := WarmUp.new()
	w.name = "WarmUp"
	w.scale = Vector3.ONE * SMALL
	main.add_child(w)
	w._make.call_deferred(bullets)
	return w


func _make(bullets: Bullets) -> void:
	var t := Time.get_ticks_msec()
	var outfit: Dictionary = Wardrobe.START.man
	var zombie := Character.create("zombie_man", outfit)     # (its own clothes would take a look away from the next real one)
	add_child(zombie)
	zombie.position = Vector3(-1.0, -0.9, 0)
	# Somebody whose clothes have a hole: that is another program than whole clothes.
	var torn := Character.create("man", outfit)
	add_child(torn)
	torn.position = Vector3(1.0, -0.9, 0)
	var whole := PackedVector4Array()
	whole.resize(Wardrobe.SLOTS.size())
	torn.show_care([whole, PackedVector4Array([Vector4(0, 1.2, 0.1, 0.02)]), PackedVector4Array([Vector4.ZERO])])
	# A bullet hole, dust and blood, window glass, empty cases.
	for which: String in ["hole", "puff"]:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.07, 0.07) * (SMALL if which == "puff" else 1.0)     # (what turns to the eyes keeps the size of its mesh)
		quad.material = Bullets._dot(which)
		if which == "hole":
			_show(quad, null)
		else:
			_puff(quad)
	_puff(Bullets._make_shard())
	_show(bullets._case_mesh, PistolModel.material(false))
	_show(bullets._case_mesh, GunModel.material(false))
	_made = true
	print("WarmUp: one of each made in %d ms" % (Time.get_ticks_msec() - t))


func _show(mesh: Mesh, material: Material) -> void:
	var g := MeshInstance3D.new()
	g.mesh = mesh
	g.material_override = material
	add_child(g)


func _puff(mesh: Mesh) -> void:
	var p := CPUParticles3D.new()
	p.amount = 2
	p.lifetime = 2.0
	p.explosiveness = 1.0
	p.gravity = Vector3.ZERO
	p.local_coords = true                # (or they have their real size, right in front of the eyes, ...
	p.scale_amount_min = SMALL           # ... and those that turn to the eyes have it anyway)
	p.scale_amount_max = SMALL
	p.mesh = mesh
	add_child(p)
	p.emitting = true


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _made:
		return
	global_transform = camera.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), Vector3(0, 0, -AHEAD))
	_left -= 1
	if _left <= 0:
		queue_free()
