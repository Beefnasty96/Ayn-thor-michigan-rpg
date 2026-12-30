#include "paths.h"

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/object.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <cmath>

using namespace godot;

namespace michigan {

// The numbers of zombie_paths.gd. Script numbers are doubles, the parts of vectors floats: kept that way here, so that both
// come to the same cells.
static const double CELL = 0.4;
static const double ROOM = 0.27;
static const double ASIDE = 0.13;
static const double FAR = 70.0;
static const int TIRES = 7000;
static const int AHEAD[] = { 28, 20, 14, 10, 7, 5, 3, 2, 1, 0 };
static const double UP = 0.5;
static const double FALL = 1.3;
static const double HIGHEST = 1.3;
static const double OLD = 20.0;
static const size_t MOST = 7;
static const double BAND = 0.7;
static const int SHUT_DOOR = 90;
static const int SHUT_WINDOW = 110;
static const int OPEN_WINDOW = 45;
static const int OVER = 35;
static const int WINDOW_SHUT = 0;            // Openings.SHUT
static const int DIRS[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
static const int DIAGONALS[4][2] = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } };
static const int AROUND[13][2] = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 } };
static const double ASIDES[9][2] = { { 0, 0 }, { ASIDE, 0 }, { -ASIDE, 0 }, { 0, ASIDE }, { 0, -ASIDE }, { ASIDE, ASIDE }, { -ASIDE, ASIDE }, { ASIDE, -ASIDE }, { -ASIDE, -ASIDE } };

static inline Vector3 up(double by) {
	return Vector3(0, 1, 0) * real_t(by);
}

static inline int band_of(double y) {
	return int(std::round(y / BAND));
}

static inline Vector3i cell_of(const Vector3 &p) {
	return Vector3i(int(std::floor(double(p.x) / CELL)), band_of(p.y), int(std::floor(double(p.z) / CELL)));
}

static inline Vector3 middle(const Vector3i &n) {
	return Vector3(real_t((n.x + 0.5) * CELL), 0.0f, real_t((n.z + 0.5) * CELL));
}

static inline bool steps(double from, double to) {
	return to - from < UP && from - to < FALL;
}

static inline double flat(double x, double z) {
	return Vector2(real_t(x), real_t(z)).length();
}

struct Keys {
	Variant position = String("position");
	Variant normal = String("normal");
	Variant collider = String("collider");
	Variant shape = String("shape");
	StringName doors = "doors";
	StringName fences = "fences";
	StringName key = "key";
	StringName is_sealed = "is_sealed";
	StringName window_near = "window_near";
	StringName state = "state";
};

static const Keys &keys() {
	static Keys *k = new Keys();             // (never freed: the engine's strings are gone before static destructors run)
	return *k;
}


// ------------------------------------------------------------------ one flood

void NativePaths::Flood::ask(const Vector3i &c) {
	if (hopeless.count(c) || queue.is_empty()) {
		return;
	}
	for (const Vector3i &a : asks) {
		if (std::abs(a.x - c.x) <= 2 && std::abs(a.z - c.z) <= 2) {
			return;
		}
	}
	if (asks.size() >= 24) {
		return;
	}
	asks.push_back(c);
	done = false;
	if (asks.size() == 1) {
		aim();
	}
}

void NativePaths::Flood::aim() {
	spent = 0;
	std::vector<Vector3i> all;
	for (const KeyValue<int, std::vector<Vector3i>> &kv : queue) {
		all.insert(all.end(), kv.value.begin(), kv.value.end());
	}
	queue.clear();
	at = 1 << 30;
	for (const Vector3i &n : all) {
		put(n);
	}
}

void NativePaths::Flood::put(const Vector3i &n) {
	const Reached &r = cells[n];
	if (r.shut) {
		return;
	}
	int c = r.cost;
	if (!asks.empty()) {
		int x = std::abs(n.x - asks[0].x);
		int z = std::abs(n.z - asks[0].z);
		c += 5 * MAX(x, z) + 2 * MIN(x, z);
	}
	std::vector<Vector3i> *list = queue.getptr(c);
	if (list) {
		list->push_back(n);
	} else {
		queue.insert(c, std::vector<Vector3i>{ n });
	}
	at = MIN(at, c);
}

void NativePaths::Flood::answered() {
	asks.erase(asks.begin());
	while (!asks.empty() && near(asks[0])) {
		asks.erase(asks.begin());
	}
	if (asks.empty()) {
		done = true;
	} else {
		aim();
	}
}

bool NativePaths::Flood::near(const Vector3i &c) const {
	for (int x = -1; x < 2; x++) {
		for (int z = -1; z < 2; z++) {
			for (int b = -1; b < 2; b++) {
				auto it = cells.find(Vector3i(c.x + x, c.y + b, c.z + z));
				if (it != cells.end() && it->second.shut) {
					return true;
				}
			}
		}
	}
	return false;
}


// ------------------------------------------------------------------ what the script calls

NativePaths::NativePaths() {
	body.instantiate();
	body->set_radius(ROOM);
	body->set_height(1.15);
	arms.instantiate();
	arms->set_radius(1.0);
	arms->set_height(0.6);
	shape.instantiate();
	shape->set_shape(body);
	both_sides.instantiate();
	both_sides->set_hit_back_faces(true);
	one_side.instantiate();
}

void NativePaths::setup(Object *openings, const Callable &deep, int open_layer) {
	openings_id = openings ? openings->get_instance_id() : 0;
	deep_cb = deep;
	open_mask = 1 | open_layer;
	shape->set_collision_mask(open_mask);
}

void NativePaths::set_space(PhysicsDirectSpaceState3D *to) {
	space_id = to ? to->get_instance_id() : 0;
}

void NativePaths::set_skip(const TypedArray<RID> &to) {
	skip = to.duplicate();
	shape->set_exclude(skip);
	both_sides->set_exclude(skip);
	one_side->set_exclude(skip);
}

PhysicsDirectSpaceState3D *NativePaths::space() const {
	return Object::cast_to<PhysicsDirectSpaceState3D>(ObjectDB::get_instance(space_id));
}

void NativePaths::forget() {
	spots.clear();
	gates.clear();
	floods.clear();
	age = 0.0;
}

// Works on the floods for so many microseconds. (A negative `spend`: for so many cells, for tests that want the same every time.)
void NativePaths::work(double delta, int spend) {
	time += delta;
	age += delta;
	if (age > OLD) {
		age = 0.0;
		spots.clear();
		gates.clear();
	}
	if (!space()) {
		return;
	}
	Time *clock = Time::get_singleton();
	uint64_t until = clock->get_ticks_usec() + MAX(spend, 0);
	int left = -spend;
	std::vector<std::shared_ptr<Flood>> all = floods;
	for (const std::shared_ptr<Flood> &f : all) {
		if (time - f->used > 4.0) {
			for (size_t i = 0; i < floods.size(); i++) {
				if (floods[i] == f) {
					floods.erase(floods.begin() + i);
					break;
				}
			}
		}
		while (!f->done && (spend < 0 ? left-- > 0 : clock->get_ticks_usec() < until)) {
			spread(*f);
		}
	}
}

void NativePaths::ban(const Variant &id, double seconds) {
	banned[id] = time + seconds;
	gates.clear();
	floods.clear();
}

std::shared_ptr<NativePaths::Flood> NativePaths::flood_to(const Vector3 &goal, double near) {
	std::shared_ptr<Flood> best;
	for (const std::shared_ptr<Flood> &f : floods) {
		double d = f->goal.distance_to(goal);
		if (d < near && (!best || d < double(best->goal.distance_to(goal)))) {
			best = f;
		}
	}
	if (!best) {
		// While they follow somebody who walks, the last one serves until the new one has got as far.
		if (floods.size() >= MOST) {
			size_t oldest = 0;
			for (size_t i = 0; i < floods.size(); i++) {
				if (floods[i]->used < floods[oldest]->used) {
					oldest = i;
				}
			}
			if (time - floods[oldest]->used < 0.6) {
				return nullptr;
			}
			floods.erase(floods.begin() + oldest);
		}
		best = std::make_shared<Flood>();
		best->goal = goal;
		Vector3i c = cell_of(goal);
		for (const int *off : AROUND) {
			Vector4 s = spot_of(c.x + off[0], c.z + off[1], goal.y);
			if (s.y > 0.0f) {
				Vector3i n(c.x + off[0], band_of(s.x), c.z + off[1]);
				Reached &r = best->cells[n];
				r.cost = 0;
				r.spot = Vector3(s.z, s.x, s.w);
				best->queue.insert(0, std::vector<Vector3i>{ n });
				break;
			}
		}
		best->done = true;
		floods.push_back(best);
	}
	best->used = time;
	return best;
}

Dictionary NativePaths::way(const Vector3 &from, const Vector3 &goal) {
	Dictionary out;
	if (!space()) {
		return out;
	}
	std::shared_ptr<Flood> held = flood_to(goal);
	if (!held) {
		out["wait"] = true;
		return out;
	}
	Flood &f = *held;
	Vector3i n;
	if (!nearest(f, from, n)) {
		Vector3i c = cell_of(from);
		if (f.hopeless.count(c) || f.queue.is_empty()) {
			return out;
		}
		f.ask(c);
		out["wait"] = true;
		return out;
	}
	std::vector<Vector3i> chain{ n };
	std::vector<const Reached *> on{ &f.cells[n] };
	for (int i = 0; i < 40; i++) {
		const Reached *r = on.back();
		if (r->has_gate || !r->has_next) {
			break;
		}
		chain.push_back(r->next);
		on.push_back(&f.cells[r->next]);
	}
	const int last = int(chain.size()) - 1;
	for (int t = -1; t < 10; t++) {
		int i = t < 0 ? last : AHEAD[t];
		if (i >= int(chain.size()) || (i == last && i > AHEAD[0])) {
			continue;
		}
		Vector3 p = middle(chain[i]) + on[i]->spot;
		if (i > 0) {
			// (Where the way takes a detour around something that doesn't show, water or a hole, not straight across.)
			if ((on[0]->cost - on[i]->cost) * CELL / 5.0 > double(from.distance_to(p)) * 1.4 + 1.2 || !is_clear(from, p)) {
				continue;
			}
		}
		PackedVector3Array trail;
		for (int k = i; k < int(chain.size()); k += 2) {
			trail.push_back(middle(chain[k]) + on[k]->spot);
		}
		out["to"] = p;
		out["trail"] = trail;
		if (on[i]->has_gate) {
			out["gate"] = on[i]->gate;
		} else if (i == 0 && on[0]->has_next) {
			out["to"] = middle(on[0]->next) + f.cells[on[0]->next].spot;
		}
		return out;
	}
	return out;
}

// Can one walk straight from here to there?
bool NativePaths::is_clear(const Vector3 &a, const Vector3 &b) {
	if (std::abs(double(a.y) - double(b.y)) > 0.9 + 0.5 * flat(double(a.x) - double(b.x), double(a.z) - double(b.z))) {
		return false;
	}
	Vector3 way(real_t(double(b.x) - double(a.x)), 0, real_t(double(b.z) - double(a.z)));
	if (double(way.length_squared()) < 0.01) {
		return true;
	}
	Vector3 side = way.normalized().cross(Vector3(0, 1, 0)) * real_t(ROOM);
	const Vector3 offs[3] = { up(0.5) + side, up(0.5) - side, up(1.3) };
	for (const Vector3 &off : offs) {
		if (!cast(a + off, b + off, open_mask, true).is_empty()) {
			return false;
		}
	}
	return std::abs(double(a.y) - double(b.y)) < UP || double(way.length()) > 8.0 || climbs(a, b);
}

// Does the ground between two places near each other rise and fall gently enough to walk? (Not up onto a ramp from its side.)
bool NativePaths::climbs(const Vector3 &a, const Vector3 &b) {
	int parts = int(std::ceil(flat(double(b.x) - double(a.x), double(b.z) - double(a.z)) / 0.3));
	double y = a.y;
	for (int k = 1; k <= parts; k++) {
		Vector3 p = a.lerp(b, real_t(double(k) / parts));
		Dictionary hit = cast(Vector3(p.x, real_t(MAX(y, double(p.y)) + 1.0), p.z), Vector3(p.x, real_t(y - FALL), p.z), 1, false);
		if (hit.is_empty()) {
			return false;
		}
		double to = Vector3(hit[keys().position]).y;
		if (!steps(y, to)) {
			return false;
		}
		y = to;
	}
	return true;
}

Dictionary NativePaths::cast(const Vector3 &a, const Vector3 &b, int mask, bool back_faces) {
	PhysicsDirectSpaceState3D *s = space();
	if (!s) {
		return Dictionary();
	}
	Ref<PhysicsRayQueryParameters3D> &q = back_faces ? both_sides : one_side;
	q->set_from(a);
	q->set_to(b);
	q->set_collision_mask(mask);
	return s->intersect_ray(q);
}

Dictionary NativePaths::ray(const Vector3 &a, const Vector3 &b, int mask) {
	return cast(a, b, mask, true);
}

// Room for somebody standing here? `wide`: with the arms stretched out.
bool NativePaths::is_free(const Vector3 &at, bool wide) {
	PhysicsDirectSpaceState3D *s = space();
	if (!s) {
		return false;
	}
	shape->set_shape(wide ? arms : body);
	shape->set_transform(Transform3D(Basis(), at + up(wide ? 1.2 : 1.0)));
	return s->intersect_shape(shape, 1).is_empty();
}

bool NativePaths::deep(const Vector3 &p) {
	return deep_cb.is_valid() && bool(deep_cb.call(p));
}

bool NativePaths::nearest(Flood &f, const Vector3 &p, Vector3i &out) {
	Vector3i c = cell_of(p);
	bool found = false;
	double best_d = INFINITY;
	static const int BANDS[3] = { 0, -1, 1 };
	for (int r = 1; r <= 2; r++) {
		for (int x = -r; x <= r; x++) {
			for (int z = -r; z <= r; z++) {
				for (int b : BANDS) {
					Vector3i n(c.x + x, c.y + b, c.z + z);
					auto it = f.cells.find(n);
					if (it == f.cells.end() || std::abs(double(it->second.spot.y) - double(p.y)) > UP + 0.05) {
						continue;
					}
					Vector3 at = middle(n) + it->second.spot;
					double d = double(at.distance_to(p)) + 0.02 * double(it->second.cost);
					if (d < best_d && ((r == 1 && std::abs(x) + std::abs(z) == 0) || cast(p + up(0.7), at + up(0.7), open_mask, true).is_empty())) {
						best_d = d;
						out = n;
						found = true;
					}
				}
			}
		}
		if (found) {
			return true;
		}
	}
	return false;
}

// The ground in a column, looked for from about the height y, and whether one can stand there.
Vector4 NativePaths::spot_of(int x, int z, double y) {
	Vector3i key(x, band_of(y), z);
	auto it = spots.find(key);
	if (it != spots.end()) {
		return it->second;
	}
	Vector3 p(real_t((x + 0.5) * CELL), real_t(y), real_t((z + 0.5) * CELL));
	Vector4 out(real_t(y), 0, 0, 0);
	Dictionary hit = cast(p + up(1.0), p + Vector3(0, -1, 0) * real_t(FALL + 0.2), 1, false);
	if (!hit.is_empty() && double(Vector3(hit[keys().normal]).y) > 0.55) {
		p.y = Vector3(hit[keys().position]).y;
		out.x = p.y;
		for (const double *aside : ASIDES) {
			Vector3 at = p + Vector3(real_t(aside[0]), 0, real_t(aside[1]));
			if (is_free(at, false)) {
				if (!deep(at)) {
					out = Vector4(p.y, 1.0f, real_t(aside[0]), real_t(aside[1]));
				}
				break;
			}
		}
	}
	spots[key] = out;
	return out;
}

Vector4 NativePaths::spot(int x, int z, double y) {
	return space() ? spot_of(x, z, y) : Vector4(real_t(y), 0, 0, 0);
}

void NativePaths::spread(Flood &f) {
	if (f.queue.is_empty() || f.spent > TIRES) {
		if (!f.asks.empty()) {
			f.hopeless.insert(f.asks[0]);
		}
		if (f.queue.is_empty() || f.asks.empty()) {
			for (const Vector3i &c : f.asks) {
				f.hopeless.insert(c);
			}
			f.asks.clear();
			f.done = true;
		} else {
			f.answered();
		}
		return;
	}
	while (!f.queue.has(f.at)) {
		f.at += 1;
	}
	std::vector<Vector3i> &list = f.queue[f.at];
	if (list.empty()) {
		f.queue.erase(f.at);
		return;
	}
	Vector3i n = list.back();
	list.pop_back();
	Reached &r = f.cells[n];
	if (r.shut) {
		return;                              // reached another way meanwhile
	}
	r.shut = true;
	f.spent += 1;
	double y = r.spot.y;
	int cost = r.cost;
	Vector3 here = middle(n) + r.spot;       // (`r` may move when cells are added below)
	if (flat(double(here.x) - double(f.goal.x), double(here.z) - double(f.goal.z)) > FAR) {
		return;
	}
	(void)cost;
	bool open[4] = { false, false, false, false };
	for (int k = 0; k < 4; k++) {
		const int dx = DIRS[k][0], dy = DIRS[k][1];
		Vector4 s = spot_of(n.x + dx, n.z + dy, y);
		if (s.y > 0.0f && steps(s.x, y) && joined(here, n.x + dx, n.z + dy, s)) {
			open[k] = true;
			reach(f, n, Vector3i(n.x + dx, band_of(s.x), n.z + dy), Vector3(s.z, s.x, s.w), 5, nullptr);
			continue;
		}
		Dictionary g = gate_at(n, dx, dy, here);
		if (!g.is_empty()) {
			reach(f, n, Vector3i(g["cell"]), Vector3(g["spot"]), int(g["cost"]), &g);
		}
	}
	for (const int *d : DIAGONALS) {
		// DIRS: 0 = (1, 0), 1 = (-1, 0), 2 = (0, 1), 3 = (0, -1)
		if (open[d[0] > 0 ? 0 : 1] && open[d[1] > 0 ? 2 : 3]) {
			Vector4 s = spot_of(n.x + d[0], n.z + d[1], y);
			if (s.y > 0.0f && steps(s.x, y) && joined(here, n.x + d[0], n.z + d[1], s)) {
				reach(f, n, Vector3i(n.x + d[0], band_of(s.x), n.z + d[1]), Vector3(s.z, s.x, s.w), 7, nullptr);
			}
		}
	}
	if (!f.asks.empty() && std::abs(n.x - f.asks[0].x) <= 1 && std::abs(n.z - f.asks[0].z) <= 1 && std::abs(n.y - f.asks[0].y) <= 1) {
		f.answered();
	}
}

// Two that stand aside may have a thin wall between them.
bool NativePaths::joined(const Vector3 &here, int x, int z, const Vector4 &s) {
	Vector3 there(real_t((x + 0.5) * CELL + double(s.z)), s.x, real_t((z + 0.5) * CELL + double(s.w)));
	if (flat(double(there.x) - double(here.x), double(there.z) - double(here.z)) < CELL * 1.05) {
		return true;
	}
	return cast(here + up(0.9), there + up(0.9), open_mask, true).is_empty();
}

void NativePaths::reach(Flood &f, const Vector3i &n, const Vector3i &m, const Vector3 &spot, int more, const Dictionary *g) {
	int c = f.cells[n].cost + more;
	auto it = f.cells.find(m);
	if (it != f.cells.end() && (it->second.shut || it->second.cost <= c)) {
		return;
	}
	Reached &r = it != f.cells.end() ? it->second : f.cells[m];
	r.cost = c;
	r.next = n;
	r.has_next = true;
	r.spot = spot;
	r.has_gate = g != nullptr;
	r.gate = g ? *g : Dictionary();
	f.put(m);
}

// A door, a window or a low fence between this cell and one a little farther in that direction, or {}.
Dictionary NativePaths::gate_at(const Vector3i &n, int dx, int dy, const Vector3 &here) {
	GateKey id{ n, int8_t(dx), int8_t(dy) };
	auto known = gates.find(id);
	if (known != gates.end()) {
		return known->second;
	}
	const Keys &k = keys();
	Object *openings = ObjectDB::get_instance(openings_id);
	Dictionary out;
	for (int far = 2; far <= 3; far++) {
		int x = n.x + dx * far;
		int z = n.z + dy * far;
		Vector3 there(real_t((x + 0.5) * CELL), here.y, real_t((z + 0.5) * CELL));
		Dictionary hit = cast(here + up(0.9), there + up(0.9), open_mask, true);
		Dictionary low = hit.is_empty() ? cast(here + up(0.5), there + up(0.5), open_mask, true) : hit;
		if (low.is_empty()) {
			break;                           // furniture or the like: around it
		}
		Vector4 s = spot_of(x, z, here.y);
		if (s.y == 0.0f) {
			continue;
		}
		there += Vector3(s.z, real_t(double(s.x) - double(there.y)), s.w);
		Node *what = Object::cast_to<Node>(low[k.collider]);
		if (!what || !openings) {
			break;
		}
		if (what->is_in_group(k.doors) && what->has_meta(k.key)) {
			Variant key = what->get_meta(k.key);
			int door = int(low[k.shape]);
			if (bool(openings->call(k.is_sealed, key, door))) {
				break;                       // steel: they don't get through that
			}
			out["type"] = "door";
			out["key"] = key;
			out["n"] = door;
			out["cost"] = SHUT_DOOR;
			out["id"] = String(key) + ":" + String::num_int64(door);
		} else if (what->is_in_group(k.fences)) {
			double top = 0.6;
			while (top < HIGHEST + 0.1 && !cast(here + up(top), there + up(top), open_mask, true).is_empty()) {
				top += 0.15;
			}
			if (top > HIGHEST || !cast(there + up(1.5), here + up(1.5), open_mask, true).is_empty()) {
				break;
			}
			out["type"] = "fence";
			out["top"] = double(here.y) + top;
			out["cost"] = OVER;
			out["id"] = Vector3i(Vector3(low[k.position]) * 1.5f);
		} else {
			static const double UPS[3] = { 1.35, 1.75, 1.0 };
			for (double high : UPS) {
				Dictionary glass = cast(here + up(high), there + up(high), 1, true);
				if (glass.is_empty()) {
					continue;
				}
				Dictionary w = openings->call(k.window_near, glass[k.position]);
				if (w.is_empty()) {
					continue;
				}
				int now = int(openings->call(k.state, w));
				out["type"] = "window";
				out["window"] = w;
				out["cost"] = now == WINDOW_SHUT ? SHUT_WINDOW : OPEN_WINDOW;
				out["id"] = String(w["key"]) + "_" + String::num_int64(int64_t(w["id"]));
				break;
			}
			if (out.is_empty()) {
				break;
			}
		}
		if (double(banned.get(out["id"], 0.0)) > time) {
			out = Dictionary();
			break;
		}
		out["from"] = there;
		out["spot"] = Vector3(s.z, s.x, s.w);
		out["to"] = here;
		out["cell"] = Vector3i(x, band_of(there.y), z);
		out["cost"] = int(out["cost"]) + 5 * far;
		break;
	}
	gates[id] = out;
	return out;
}

// For tests that fail: how far the flood to a place has got.
String NativePaths::report(const Vector3 &goal) {
	std::shared_ptr<Flood> f = flood_to(goal);
	if (!f) {
		return "no flood";
	}
	Array ids;
	for (const auto &c : f->cells) {
		if (c.second.has_gate) {
			ids.push_back(c.second.gate.get("id", Variant()));
		}
	}
	return vformat("flood %d cells, done %s, gates %s", int64_t(f->cells.size()), f->done, ids);
}

Dictionary NativePaths::counts() const {
	Dictionary out;
	int cells = 0;
	int waiting = 0;
	for (const std::shared_ptr<Flood> &f : floods) {
		cells += int(f->cells.size());
		waiting += int(f->asks.size());
	}
	out["floods"] = int(floods.size());
	out["cells"] = cells;
	out["asks"] = waiting;
	out["spots"] = int(spots.size());
	return out;
}

void NativePaths::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "openings", "deep", "open_layer"), &NativePaths::setup);
	ClassDB::bind_method(D_METHOD("set_space", "to"), &NativePaths::set_space);
	ClassDB::bind_method(D_METHOD("set_skip", "to"), &NativePaths::set_skip);
	ClassDB::bind_method(D_METHOD("forget"), &NativePaths::forget);
	ClassDB::bind_method(D_METHOD("work", "delta", "spend"), &NativePaths::work);
	ClassDB::bind_method(D_METHOD("ban", "id", "seconds"), &NativePaths::ban);
	ClassDB::bind_method(D_METHOD("way", "from", "goal"), &NativePaths::way);
	ClassDB::bind_method(D_METHOD("is_clear", "a", "b"), &NativePaths::is_clear);
	ClassDB::bind_method(D_METHOD("ray", "a", "b", "mask"), &NativePaths::ray);
	ClassDB::bind_method(D_METHOD("is_free", "at", "wide"), &NativePaths::is_free);
	ClassDB::bind_method(D_METHOD("spot", "x", "z", "y"), &NativePaths::spot);
	ClassDB::bind_method(D_METHOD("report", "goal"), &NativePaths::report);
	ClassDB::bind_method(D_METHOD("counts"), &NativePaths::counts);
}

}
