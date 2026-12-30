class_name ZombieBodies
extends Node
## Moves the bodies of all zombies to whom nothing special happens, in C++ (native/src/bodies.cpp), once a frame. Each of the
## others does that itself in ZombieShow._process, and so do all of them where the library is missing.


func _process(delta: float) -> void:
	var b := ZombieShow.bodies
	if b == null:
		return
	ZombieShow.sight(self)
	b.tick(delta, ZombieShow._camera != null, FramePace.strain, ZombieShow._eye, ZombieShow._ahead, ZombieShow._wide)
