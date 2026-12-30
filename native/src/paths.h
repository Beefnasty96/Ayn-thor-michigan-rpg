// The zombies' way finding: the twin of game/scripts/zombie_paths.gd, which explains what it does and stays as the fallback
// where this library is missing. Whoever changes one changes the other; `--zombies=twin` checks that both find the same ways.
#pragma once

#include <godot_cpp/classes/cylinder_shape3d.hpp>
#include <godot_cpp/classes/physics_direct_space_state3d.hpp>
#include <godot_cpp/classes/physics_ray_query_parameters3d.hpp>
#include <godot_cpp/classes/physics_shape_query_parameters3d.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/templates/hash_map.hpp>
#include <godot_cpp/variant/callable.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include <memory>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace michigan {

struct CellHash {
	size_t operator()(const godot::Vector3i &c) const {
		uint64_t h = uint32_t(c.x) * 0x9E3779B185EBCA87ULL;
		h ^= (uint32_t(c.y) + 0x7F4A7C15ULL) * 0xC2B2AE3D27D4EB4FULL;
		h ^= (uint64_t(uint32_t(c.z)) << 21) * 0x165667B19E3779F9ULL;
		return size_t(h ^ (h >> 29));
	}
};

struct GateKey {
	godot::Vector3i n;
	int8_t dx, dy;
	bool operator==(const GateKey &o) const { return n == o.n && dx == o.dx && dy == o.dy; }
};

struct GateKeyHash {
	size_t operator()(const GateKey &k) const { return CellHash()(k.n) * 31 + size_t(uint8_t(k.dx) * 5 + uint8_t(k.dy)); }
};

class NativePaths : public godot::RefCounted {
	GDCLASS(NativePaths, godot::RefCounted)

	struct Reached {
		int cost = 0;
		bool has_next = false;
		bool has_gate = false;
		bool shut = false;                   // finished
		godot::Vector3i next;                // the cell one goes to from here
		godot::Vector3 spot;                 // where in it one stands: (aside, height, aside)
		godot::Dictionary gate;              // what is in between
	};

	struct Flood {
		godot::Vector3 goal;
		std::unordered_map<godot::Vector3i, Reached, CellHash> cells;
		godot::HashMap<int, std::vector<godot::Vector3i>> queue;     // in the order the costs came up, as a Dictionary keeps them
		int at = 0;
		bool done = false;
		double used = 0.0;
		std::vector<godot::Vector3i> asks;
		int spent = 0;
		std::unordered_set<godot::Vector3i, CellHash> hopeless;

		void ask(const godot::Vector3i &c);
		void aim();
		void put(const godot::Vector3i &n);
		void answered();
		bool near(const godot::Vector3i &c) const;
	};

	std::vector<std::shared_ptr<Flood>> floods;
	std::unordered_map<godot::Vector3i, godot::Vector4, CellHash> spots;
	std::unordered_map<GateKey, godot::Dictionary, GateKeyHash> gates;
	godot::Dictionary banned;
	double age = 0.0;
	double time = 0.0;
	uint64_t space_id = 0;
	uint64_t openings_id = 0;
	godot::Callable deep_cb;
	int open_mask = 1;
	godot::TypedArray<godot::RID> skip;
	godot::Ref<godot::CylinderShape3D> body;
	godot::Ref<godot::CylinderShape3D> arms;
	godot::Ref<godot::PhysicsShapeQueryParameters3D> shape;
	godot::Ref<godot::PhysicsRayQueryParameters3D> both_sides;     // rays that also hit faces from behind
	godot::Ref<godot::PhysicsRayQueryParameters3D> one_side;

	godot::PhysicsDirectSpaceState3D *space() const;
	godot::Dictionary cast(const godot::Vector3 &a, const godot::Vector3 &b, int mask, bool back_faces);
	bool deep(const godot::Vector3 &p);
	bool climbs(const godot::Vector3 &a, const godot::Vector3 &b);
	godot::Vector4 spot_of(int x, int z, double y);
	std::shared_ptr<Flood> flood_to(const godot::Vector3 &goal, double near = 1.2);
	bool nearest(Flood &f, const godot::Vector3 &p, godot::Vector3i &out);
	void spread(Flood &f);
	bool joined(const godot::Vector3 &here, int x, int z, const godot::Vector4 &s);
	void reach(Flood &f, const godot::Vector3i &n, const godot::Vector3i &m, const godot::Vector3 &spot, int more, const godot::Dictionary *g);
	godot::Dictionary gate_at(const godot::Vector3i &n, int dx, int dy, const godot::Vector3 &here);

protected:
	static void _bind_methods();

public:
	NativePaths();

	void setup(godot::Object *openings, const godot::Callable &deep, int open_layer);
	void set_space(godot::PhysicsDirectSpaceState3D *to);
	void set_skip(const godot::TypedArray<godot::RID> &to);
	void forget();
	void work(double delta, int spend);
	void ban(const godot::Variant &id, double seconds);
	godot::Dictionary way(const godot::Vector3 &from, const godot::Vector3 &goal);
	bool is_clear(const godot::Vector3 &a, const godot::Vector3 &b);
	godot::Dictionary ray(const godot::Vector3 &a, const godot::Vector3 &b, int mask);
	bool is_free(const godot::Vector3 &at, bool wide);
	godot::Vector4 spot(int x, int z, double y);
	godot::String report(const godot::Vector3 &goal);
	godot::Dictionary counts() const;
};

}
