// What every zombie's body does in every frame while nothing special happens to it: the twin of ZombieShow._process,
// _pace_itself and ZombieMind.show in game/scripts, which explain it and stay for everything else (falling, lying, grabbing,
// dead) and where this library is missing. Whoever changes one changes the other; `--zombies=bodies` checks that both move alike.
#pragma once

#include <godot_cpp/classes/animation_player.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/physics_ray_query_parameters3d.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>

#include <unordered_map>
#include <vector>

namespace michigan {

class NativeBodies : public godot::RefCounted {
	GDCLASS(NativeBodies, godot::RefCounted)

	struct Body {
		uint64_t id = 0;
		godot::Node3D *z = nullptr;
		godot::Node3D *actor = nullptr;
		godot::AnimationPlayer *moves = nullptr;
		double behind = 0.0, every = 0.0, moves_behind = 0.0, bones_every = 0.0, paced = 0.0;
		bool shaded = true, roofed = false;
		int64_t look_up = 0;
		// the mind's part (ZombieMind.tell)
		godot::Vector3 from, at, lean;
		double t = 1.0, over = 0.1, yaw = 0.0, turns = 1.7;
		bool told = false;                   // the mind stepped: its moves may be others now (ZombieMind._move_body)
	};

	std::vector<Body> bodies;
	std::unordered_map<uint64_t, size_t> where;
	godot::Ref<godot::PhysicsRayQueryParameters3D> up;

	void pace(Body &b, double strain, const godot::Vector3 &eye, const godot::Vector3 &ahead, double wide);

protected:
	static void _bind_methods();

public:
	void add(godot::Node3D *z, godot::Node3D *actor, godot::AnimationPlayer *moves, const godot::Array &state);
	godot::Array take(godot::Node3D *z);
	void aim(godot::Node3D *z, const godot::Vector3 &from, const godot::Vector3 &at, double t, double over, double yaw, double turns, const godot::Vector3 &lean);
	void tick(double delta, bool seeing, double strain, const godot::Vector3 &eye, const godot::Vector3 &ahead, double wide);
	int count() const { return int(bodies.size()); }
};

}
