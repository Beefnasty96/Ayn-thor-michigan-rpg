#include "bodies.h"

#include <godot_cpp/classes/physics_direct_space_state3d.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/world3d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

using namespace godot;

namespace michigan {

static const double SHADOW = 30.0;       // ZombieShow.SHADOW

void NativeBodies::_bind_methods() {
	ClassDB::bind_method(D_METHOD("add", "z", "actor", "moves", "state"), &NativeBodies::add);
	ClassDB::bind_method(D_METHOD("take", "z"), &NativeBodies::take);
	ClassDB::bind_method(D_METHOD("aim", "z", "from", "at", "t", "over", "yaw", "turns", "lean"), &NativeBodies::aim);
	ClassDB::bind_method(D_METHOD("tick", "delta", "seeing", "strain", "eye", "ahead", "wide"), &NativeBodies::tick);
	ClassDB::bind_method(D_METHOD("count"), &NativeBodies::count);
}

// `state`: [_behind, _every, _moves_behind, _bones_every, _paced, _shaded, _roofed, _look_up], as take() gives it back.
void NativeBodies::add(Node3D *z, Node3D *actor, AnimationPlayer *moves, const Array &state) {
	if (z == nullptr || actor == nullptr || moves == nullptr || state.size() < 8 || where.count(z->get_instance_id())) {
		return;
	}
	Body b;
	b.id = z->get_instance_id();
	b.z = z;
	b.actor = actor;
	b.moves = moves;
	b.behind = state[0];
	b.every = state[1];
	b.moves_behind = state[2];
	b.bones_every = state[3];
	b.paced = state[4];
	b.shaded = state[5];
	b.roofed = state[6];
	b.look_up = state[7];
	where[b.id] = bodies.size();
	bodies.push_back(b);
}

// Back to the script: what add() got as it is now, and after that how far it is between the mind's two steps (_t).
Array NativeBodies::take(Node3D *z) {
	Array state;
	if (z == nullptr) {
		return state;
	}
	auto it = where.find(z->get_instance_id());
	if (it == where.end()) {
		return state;
	}
	size_t i = it->second;
	const Body &b = bodies[i];
	state.push_back(b.behind);
	state.push_back(b.every);
	state.push_back(b.moves_behind);
	state.push_back(b.bones_every);
	state.push_back(b.paced);
	state.push_back(b.shaded);
	state.push_back(b.roofed);
	state.push_back(b.look_up);
	state.push_back(b.t);
	where.erase(it);
	if (i + 1 != bodies.size()) {
		bodies[i] = bodies.back();
		where[bodies[i].id] = i;
	}
	bodies.pop_back();
	return state;
}

void NativeBodies::aim(Node3D *z, const Vector3 &from, const Vector3 &at, double t, double over, double yaw, double turns, const Vector3 &lean) {
	if (z == nullptr) {
		return;
	}
	auto it = where.find(z->get_instance_id());
	if (it == where.end()) {
		return;
	}
	Body &b = bodies[it->second];
	b.from = from;
	b.at = at;
	b.t = t;
	b.over = over;
	b.yaw = yaw;
	b.turns = turns;
	b.lean = lean;
	b.told = true;
}

// ZombieShow._pace_itself
void NativeBodies::pace(Body &b, double strain, const Vector3 &eye, const Vector3 &ahead, double wide) {
	Vector3 here = b.z->get_global_position();
	Vector3 to = here + Vector3(0, 1, 0) - eye;
	double d = to.length();
	bool in_view = double(to.dot(ahead)) > d * wide;
	b.paced = (in_view ? 0.2 : 0.12) + UtilityFunctions::randf() * 0.04;
	if (d < 8.0) {
		b.every = 0.0;
		b.bones_every = 0.0;
	} else if (!in_view) {
		b.every = d < 14.0 ? 0.0 : d < 40.0 ? 0.10 : 0.2;
		b.bones_every = d < 40.0 ? 0.25 : 0.5;
	} else {
		b.every = d < 25.0 ? 0.0 : d < 50.0 ? 0.03 : 0.06;
		b.bones_every = d < 14.0 ? 0.0 : d < 25.0 ? 0.04 : d < 50.0 ? 0.07 : d < 90.0 ? 0.12 : 0.2;
	}
	if (d >= 14.0 && strain > 0.0) {
		b.every = MAX(b.every, 0.03) * (1.0 + strain);
		b.bones_every = MAX(b.bones_every, 0.04) * (1.0 + 1.5 * strain);
	}
	if (d < SHADOW) {
		int64_t now = Time::get_singleton()->get_ticks_msec();
		if (now > b.look_up) {
			b.look_up = now + 700 + UtilityFunctions::randi() % 600;
			Ref<World3D> world = b.z->get_world_3d();
			PhysicsDirectSpaceState3D *space = world.is_valid() ? world->get_direct_space_state() : nullptr;
			if (space != nullptr) {
				if (up.is_null()) {
					up.instantiate();
					up->set_collision_mask(1);
					up->set_hit_back_faces(true);
				}
				up->set_from(here + Vector3(0, 1, 0) * 1.9);
				up->set_to(here + Vector3(0, 1, 0) * 30.0);
				b.roofed = !space->intersect_ray(up).is_empty();
			}
		}
	}
	bool shaded = !b.roofed && d < (b.shaded ? SHADOW : SHADOW - 3.0);
	if (shaded != b.shaded) {
		b.shaded = shaded;
		b.actor->call("cast_shadows", shaded);
	}
}

// ZombieShow._process for all of them at once. `seeing`: there is a camera, at `eye`, looking along `ahead`; `wide` as ZombieShow._wide.
void NativeBodies::tick(double delta, bool seeing, double strain, const Vector3 &eye, const Vector3 &ahead, double wide) {
	static const StringName body_moves("_body_moves");
	for (size_t i = 0; i < bodies.size(); i++) {
		Body &b = bodies[i];
		b.behind += delta;
		if (b.behind < b.every) {
			continue;
		}
		double by = b.behind;
		b.behind = 0.0;
		b.paced -= by;
		if (b.paced <= 0.0 && seeing) {
			pace(b, strain, eye, ahead, wide);
		}
		// ZombieMind.show
		if (b.t < 1.0) {
			b.t = MIN(b.t + by / b.over, 1.0);
			if (b.from != b.at) {
				b.z->set_global_position(b.from.lerp(b.at, real_t(b.t)));
			}
		}
		Vector3 turned = b.z->get_rotation();
		double yaw = turned.y;
		if (Math::abs(Math::angle_difference(yaw, b.yaw)) > 0.0005) {
			turned.y = real_t(Math::rotate_toward(yaw, b.yaw, by * b.turns));
			b.z->set_rotation(turned);
		}
		Vector3 leans = b.actor->get_position();
		if (leans != b.lean) {
			b.actor->set_position(leans.move_toward(b.lean, real_t(by * 3.0)));
		}
		if (b.told) {
			b.told = false;
			b.z->call(body_moves);
		}
		b.moves_behind += by;
		if (b.moves_behind >= b.bones_every) {
			b.moves->advance(b.moves_behind);
			b.moves_behind = 0.0;
		}
	}
}

}
