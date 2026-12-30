#include "surface.h"

#include <godot_cpp/classes/geometry2d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <cmath>
#include <limits>

using namespace godot;

namespace michigan {

// (In the script a number is a double and a part of a vector a float: the same here, or the two would not agree to the last bit.)
static const double CELL = 16.0;             // RideSurface
static const double MARGIN = 1.4;
static const double RAMP = 0.45;
static const int STRIDE = 11;
static const double EDGE_SHOULDER = 2.0;
static const double EDGE_BRIDGE = 3.0;
static const double CURB_H = 0.13;           // MapTileBuilder
static const double SHOULDER_W = 1.2;
static const double E_CELL = 8.0;            // StreetEdges
static const int E_STRIDE = 14;
static const double HIGH = 0.13;
static const double BACK = 1.3;
static const double RISE = 1.5;

static inline double lerpd(double a, double b, double t) {
	return a + (b - a) * t;
}

static inline double clampd(double v, double lo, double hi) {
	return v < lo ? lo : v > hi ? hi : v;
}

struct Names {
	StringName n = "n", s = "s", h = "h", seg = "seg", grid = "grid", edges = "edges", bays = "bays", box = "box", ring = "ring", lift = "lift", on = "on", squares = "squares";
};

static const Names &names() {
	static const Names *all = new Names();
	return *all;
}

// MapTileBuilder.raw_height_at
static double height_at(const float *h, int n, double s, double u, double v) {
	double c = clampd(u / s, 0.0, n - 0.0001);
	double r = clampd(v / s, 0.0, n - 0.0001);
	int c0 = int(c);
	int r0 = int(r);
	double fc = c - c0;
	double fr = r - r0;
	int w = n + 1;
	double ha = h[r0 * w + c0];
	double hb = h[r0 * w + c0 + 1];
	double hd = h[(r0 + 1) * w + c0];
	if (fc + fr <= 1.0) {
		return ha + (hb - ha) * fc + (hd - ha) * fr;
	}
	double he = h[(r0 + 1) * w + c0 + 1];
	return he + (hd - he) * (1.0 - fc) + (hb - he) * (1.0 - fr);
}

// StreetParking.lift_at
static double bay_lift(const Dictionary &edges, const Vector2 &p) {
	const Names &k = names();
	Variant found = edges.get(k.bays, Variant());
	if (found.get_type() == Variant::NIL) {
		return -1.0;
	}
	Array bays = found;
	for (int i = 0; i < bays.size(); i++) {
		Dictionary b = bays[i];
		if (Rect2(b[k.box]).has_point(p) && Geometry2D::get_singleton()->is_point_in_polygon(p, b[k.ring])) {
			return b[k.lift];
		}
	}
	return -1.0;
}

// StreetEdges._look(edges, p, ease).x
static double edge_lift(const Dictionary &edges, const Vector2 &p, double ease) {
	const Names &k = names();
	Dictionary on = edges[k.on];
	if (!on.is_empty()) {
		Variant ids = on.get(Vector2i((p / real_t(E_CELL)).floor()), Variant());
		if (ids.get_type() != Variant::NIL) {
			PackedInt32Array list = ids;
			Array squares = edges[k.squares];
			for (int i = 0; i < list.size(); i++) {
				Dictionary square = squares[list[i]];
				if (Geometry2D::get_singleton()->is_point_in_polygon(p, square[k.ring])) {
					return double(real_t(double(square[k.lift]) + HIGH));
				}
			}
		}
	}
	Dictionary grid = edges[k.grid];
	Variant ids = grid.get(Vector2i(int(Math::floor(double(p.x) / E_CELL)), int(Math::floor(double(p.y) / E_CELL))), Variant());
	if (ids.get_type() == Variant::NIL) {
		return -1.0;
	}
	PackedInt32Array list = ids;
	if (list.is_empty()) {
		return -1.0;
	}
	PackedFloat32Array held = edges[k.seg];
	const float *seg = held.ptr();
	double best = std::numeric_limits<double>::infinity();
	double aside = 0.0;
	double out = -1.0;
	for (int i = 0; i < list.size(); i++) {
		int o = list[i] * E_STRIDE;
		Vector2 a(seg[o], seg[o + 1]);
		Vector2 ab = Vector2(seg[o + 2], seg[o + 3]) - a;
		double length = ab.length();
		Vector2 way = ab / real_t(length);
		Vector2 rel = p - a;
		double f = double(rel.dot(way)) / length;
		if (MAX(-f, f - 1.0) * length > 3.0) {
			continue;
		}
		double g = clampd(f, 0.0, 1.0);
		double d = p.distance_squared_to(a + ab * real_t(g));
		double x = way.cross(rel);
		if (d > best + 0.0002 || (d > best - 0.0002 && Math::abs(x) <= aside)) {
			continue;
		}
		best = MIN(d, best);
		aside = Math::abs(x);
		if (x < 0.0) {
			out = -1.0;
			continue;
		}
		x = Math::sqrt(d);
		double deep = lerpd(seg[o + 4], seg[o + 5], g);
		double back = lerpd(seg[o + 8], seg[o + 9], g);
		double up = double(seg[o + 10]) + HIGH * lerpd(lerpd(seg[o + 6], seg[o + 7], g), back, MIN(x / RISE, 1.0));
		if (x > deep) {
			if (seg[o + 11] == 0.0f || x > deep + BACK) {
				out = -1.0;
				continue;
			}
			up *= 1.0 - (x - deep) / BACK;
		} else if (x < ease) {
			up = lerpd(seg[o + 10], up, x / ease);
		}
		out = up;
	}
	return double(real_t(out));          // (it comes out of a Vector2 there)
}

void NativeSurface::_bind_methods() {
	ClassDB::bind_method(D_METHOD("sample", "t", "ride", "u", "v", "from_z"), &NativeSurface::sample);
}

// RideSurface.sample, for a tile without a stadium's bowl in its ground (t.holes): the script keeps those.
Array NativeSurface::sample(const Dictionary &t, const Dictionary &ride, double u, double v, double from_z) {
	const Names &k = names();
	int n = t[k.n];
	double s = t[k.s];
	PackedFloat32Array heights = t[k.h];
	const float *h = heights.ptr();
	double ground = height_at(h, n, s, u, v);
	double e = 0.4;
	double gx = height_at(h, n, s, u + e, v) - height_at(h, n, s, u - e, v);
	double gz = height_at(h, n, s, u, v + e) - height_at(h, n, s, u, v - e);
	Vector3 normal = Vector3(real_t(-gx), real_t(2.0 * e), real_t(-gz)).normalized();
	double lift = 0.0;
	double deck = -std::numeric_limits<double>::infinity();
	bool on_road = false;
	Vector2 here = Vector2(real_t(u), real_t(v));
	Dictionary grid = ride[k.grid];
	Variant ids = grid.get(Vector2i(int(Math::floor(u / CELL)), int(Math::floor(v / CELL))), Variant());
	if (ids.get_type() != Variant::NIL) {
		PackedInt32Array list = ids;
		PackedFloat32Array held = ride[k.seg];
		const float *seg = held.ptr();
		for (int i = 0; i < list.size(); i++) {
			int o = list[i] * STRIDE;
			Vector2 a(seg[o], seg[o + 1]);
			Vector2 ab = Vector2(seg[o + 2], seg[o + 3]) - a;
			double f = clampd(double((here - a).dot(ab)) / double(ab.length_squared()), 0.0, 1.0);
			double d = here.distance_to(a + ab * real_t(f));
			double half = seg[o + 6];
			double up = seg[o + 7];
			double edge = seg[o + 8];
			if (edge == EDGE_BRIDGE) {
				double wide = ab.cross(here - a) > 0.0f ? seg[o + 10] : seg[o + 9];
				double aside = Math::abs(double(ab.cross(here - a))) / double(ab.length());
				if (aside <= MAX(half + 0.2, wide)) {
					double on = double((here - a).dot(ab)) / double(ab.length_squared());
					if (MAX(-on, on - 1.0) * double(ab.length()) > 0.8) {
						continue;
					}
					double z = lerpd(seg[o + 4], seg[o + 5], on) + up;
					if (aside > half && wide > half + 1.0) {
						z += CURB_H * MIN((aside - half) / RAMP, 1.0);
					}
					if (from_z > z - 0.9 && z > deck) {
						deck = z;
						on_road = on_road || aside <= half + 0.2;
					}
				}
				continue;
			}
			if (d > half + MARGIN) {
				continue;
			}
			double over = d - half;
			if (over <= 0.0) {
				lift = MAX(lift, up);
				on_road = true;
				continue;
			}
			double reach = edge == EDGE_SHOULDER ? SHOULDER_W : RAMP;
			lift = MAX(lift, up * (1.0 - MIN(over / reach, 1.0)));
		}
	}
	Dictionary edges = ride[k.edges];
	double bay = bay_lift(edges, here);
	if (bay >= 0.0) {
		lift = bay;
		on_road = true;
	}
	lift = MAX(lift, edge_lift(edges, here, 0.15));
	Array out;
	if (deck > ground + lift) {
		out.push_back(deck);
		out.push_back(Vector3(0, 1, 0));
	} else {
		out.push_back(ground + lift);
		out.push_back(normal);
	}
	out.push_back(on_road);
	return out;
}

}
