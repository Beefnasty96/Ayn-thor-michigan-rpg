// Driveways, sidewalks and what else is paved in front of houses, laid by FrontYards and StreetEdges.
//   COLOR.rgb = surface, UV = meters from the middle, meters along
//   UV2.y = 100 * surface + half width. Surfaces:
//     1 sidewalk; COLOR.a > 0.01: pavement downtown, square slabs
//     4 poured driveway, COLOR.a: how old (0 to 0.45), + 0.5: only two strips for the wheels, grass between them
//     5 bricks or paving stones, COLOR.a: how long one is
//     6 flower bed, COLOR.a: 0 bark, 0.25 earth, 0.5 pebbles, 0.75 gravel
//     7 blacktop driveway, COLOR.a: how old
//     8 gravel or dirt driveway, COLOR.a: how old
//   UV2.x = drawing order; its fraction * 256 is the number of the driveway (surfaces 4, 7, 8). The two lowest bits are its
//     style, see FrontYards.STYLES, the next two what the gravel is, the others only make each one different.
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://shaders/laid.gdshaderinc"
#include "res://shaders/sunlight.gdshaderinc"

const vec3 WEED = vec3(0.37, 0.47, 0.20);
const vec3 TAR = vec3(0.12, 0.12, 0.13);

// Whole numbers, so that FrontYards._roll() gets the very same: real weeds stand in the painted cracks.
uint mixed(uint h) {
	h ^= h >> 15u;
	h *= 0x2c1b3c6du;
	h ^= h >> 12u;
	h *= 0x297a2d39u;
	return h ^ (h >> 15u);
}

float roll(int a, int b) {
	return float(mixed(uint(a) * 0x9e3779b1u + uint(b) * 0x85ebca77u) & 0xffffu) / 65536.0;
}

// A line of straight pieces, `piece` meters long, -0.5 to 0.5; .y: how steep it is there.
vec2 wander(float along, float piece, int id) {
	float q = along / piece;
	int k = int(floor(q));
	float a = roll(k, id);
	float b = roll(k + 1, id);
	return vec2(mix(a, b, q - float(k)) - 0.5, (b - a) / piece);
}

// The cracks of a driveway (the same as FrontYards._cracks()): meters to the nearest one, meters along it, which one.
vec3 cracks(vec2 uv, float half_w, int id, float many) {
	vec3 best = vec3(9.0, 0.0, 0.0);
	int k = int(floor(uv.y / 2.4));
	if (roll(k, id) < many) {
		int one = id + 16 + 8 * k;
		vec2 w = wander(uv.x, 0.45, one) * 0.38;
		float slant = (roll(k, id + 1) - 0.5) * 0.45;
		float y = (float(k) + 0.35 + 0.3 * roll(k, id + 2)) * 2.4 + slant * uv.x + w.x;
		best = vec3(abs(uv.y - y) / length(vec2(1.0, slant + w.y)), uv.x + 20.0, float(k & 63));
	}
	int part = int(floor(uv.y / 4.2));
	for (int side = 0; side < 2; side++) {
		if (roll(part, id + 3 + side) < many * 0.75) {
			vec2 w = wander(uv.y, 0.55, id + 5 + side) * 0.5;
			float x = (float(side) * 2.0 - 1.0) * half_w * (0.12 + 0.55 * roll(side, id + 7)) + w.x;
			float d = abs(uv.x - x) / length(vec2(1.0, w.y));
			if (d < best.x) best = vec3(d, uv.y, float(80 + side));
		}
	}
	return best;
}

// How much of a pixel a line covers that is `wide` meters wide and d meters away.
float line(float d, float wide, float px) {
	return clamp((wide * 0.5 + px * 0.5 - d) / px, 0.0, 1.0) * min(1.0, wide / px);
}

// Broken into small pieces, like the skin of an alligator: .x meters to the next crack, .y a number of the piece.
vec2 shards(vec2 p, float size) {
	vec2 q = p / size;
	ivec2 i = ivec2(floor(q));
	vec2 near = vec2(9.0);
	float own_ = 0.0;
	for (int y = -1; y < 2; y++) {
		for (int x = -1; x < 2; x++) {
			ivec2 c = i + ivec2(x, y);
			uint h = mixed(uint(c.x) * 0x9e3779b1u + uint(c.y) * 0x85ebca77u);
			vec2 at = vec2(c) + vec2(float(h & 0xffu), float((h >> 8u) & 0xffu)) / 255.0;
			float d = length(q - at);
			if (d < near.x) {
				near = vec2(d, near.x);
				own_ = float((h >> 16u) & 0xffu) / 255.0;
			} else if (d < near.y) {
				near.y = d;
			}
		}
	}
	return vec2((near.y - near.x) * 0.5 * size, own_);
}

// How far an edge that nobody mended has come in at `along` meters: bays, and small bites out of them.
float frayed(float along, int id) {
	return 0.60 * (wander(along, 1.3, id).x + 0.5) + 0.28 * (wander(along, 0.31, id + 1).x + 0.5) + 0.12 * facet(ground, 0.12).z;
}

// Patches of angular shape, one in every `apart` meters at most, `big` meters: 1 inside, above 0 in the rim around it.
float patches(vec2 uv, float half_w, int id, float apart, float big, float many) {
	int k = int(floor(uv.y / apart));
	vec2 m = vec2((roll(k, id) - 0.5) * 2.0 * half_w, (float(k) + 0.3 + 0.4 * roll(k, id + 1)) * apart);
	float r = big * (0.45 + 0.55 * roll(k, id + 2)) - length((uv - m) * vec2(1.0, 0.7)) - 0.35 * big * facet(ground, 0.24).z;
	return step(roll(k, id + 3), many) * (0.5 * step(0.0, r) + 0.5 * step(0.10, r));
}

// Dark spots where cars have stood: angular, about one per car.
float oil(vec2 uv, int id) {
	int k = int(floor(uv.y / 5.2));
	float r = roll(k, id + 9);
	vec2 m = vec2((r - 0.5) * 0.7, (float(k) + 0.35 + 0.3 * roll(k, id + 10)) * 5.2);
	return step(0.45, r) * step(length((uv - m) * vec2(1.0, 0.7)) + 0.35 * facet(ground, 0.22).z, 0.26 + 0.28 * roll(k, id + 11));
}

// Where the wheels roll.
float wheels(float x) {
	return 1.0 - smoothstep(0.16, 0.46, abs(abs(x) - 0.76));
}

void fragment() {
	vec3 c = COLOR.rgb;
	float surface = floor(UV2.y / 100.0 + 0.0001);
	float half_w = UV2.y - surface * 100.0;
	float edge = half_w - abs(UV.x);                          // meters to the edge
	int number = int(floor(fract(UV2.x) * 256.0));
	int style = number & 3;
	int id = number * 1024;
	vec2 gx = dFdx(ground);
	vec2 gy = dFdy(ground);
	float px = max(fwidth(UV.x) + fwidth(UV.y), 0.0005);
	float detail = 1.0 - smoothstep(0.03, 0.10, px);
	if (surface > 7.5) {
		// Gravel or dirt. Styles: 0 fresh, 1 driven in, 2 grass between the tracks, 3 holes and weeds.
		float old = COLOR.a;
		vec3 f = facet(ground, 0.30);
		int side = UV.x < 0.0 ? 40 : 42;
		if (edge < frayed(UV.y, id + side) * (style == 0 ? 0.12 : style == 1 ? 0.30 : 0.55) - 0.02) discard;
		if (style == 2 && abs(UV.x) < 0.06 + 0.42 * frayed(UV.y, id + side + 4)) discard;
		int what = (number >> 2) & 3;
		vec3 grit = what == 1 ? ground_at(G_SHINGLE, ground * 2.2, gx * 2.2, gy * 2.2) / L_SHINGLE
			: what == 2 ? ground_at(G_DIRT, ground, gx, gy) / L_DIRT
			: what == 3 ? ground_at(G_GRAVEL, ground * 1.9, gx * 1.9, gy * 1.9) / L_GRAVEL
			: ground_at(G_GRAVEL, ground, gx, gy) / L_GRAVEL;
		grit = mix(vec3(dot(grit, vec3(0.30, 0.59, 0.11))), grit, 0.3);
		float roll_ = style == 0 ? 0.0 : step(0.5, wheels(UV.x + 0.24 * wander(UV.y, 1.7, id + 48).x) + 0.30 * (facet(ground, 0.13).z - 0.5));
		// Pressed in by the wheels: finer and darker. What they threw aside lies in ridges.
		c *= mix(grit, vec3(0.60) + 0.40 * grit, roll_ * 0.55) * mix(1.03, 0.87, roll_);
		if (what != 2) {
			// Worn through to the earth here and there.
			vec3 earth = ground_at(G_DIRT, ground, gx, gy) / L_DIRT;
			earth = mix(vec3(dot(earth, vec3(0.30, 0.59, 0.11))), earth, 0.4) * vec3(0.48, 0.43, 0.36);
			c = mix(c, earth, 0.75 * patches(UV, half_w, id + 50, 2.6, 0.75, style == 0 ? 0.0 : style == 1 ? 0.30 : 0.60));
		}
		if (style == 3) {
			// Holes where the rain stands.
			int k = int(floor(UV.y / 3.1));
			vec2 m = vec2((roll(k, id + 12) < 0.5 ? -0.76 : 0.76) + 0.3 * (roll(k, id + 13) - 0.5), (float(k) + 0.3 + 0.4 * roll(k, id + 14)) * 3.1);
			float hole = length((UV - m) * vec2(1.0, 0.62)) + 0.16 * facet(ground, 0.3).z - 0.14 - 0.22 * roll(k, id + 15);
			c *= 1.0 - (0.12 * step(hole, 0.10) + 0.22 * step(hole, 0.0)) * step(0.35, roll(k, id + 16));
		}
		// Single bigger stones, and green between them.
		vec3 s = facet(ground, 0.10);
		c *= 1.0 + detail * (what == 2 ? 0.5 : 1.0) * (0.22 * step(0.965, s.z) - 0.20 * step(s.z, 0.035));
		float green = (style == 0 ? 0.03 : style == 1 ? 0.10 : 0.26) * (0.5 + old) * (1.0 - roll_) * step(0.55, facet(ground + 9.0, 0.7).z);
		c = mix(c, WEED * (0.8 + 0.4 * f.z), step(1.0 - green, facet(ground, 0.085).z) * detail);
	} else if (surface > 6.5) {
		// Blacktop. Styles: 0 fresh sealcoat, 1 sealcoat worn off, 2 gray, its cracks filled with tar, 3 gray and falling apart.
		float old = COLOR.a;
		vec3 f = facet(ground, 0.40);
		vec3 g = facet(ground + 40.0, 1.6);
		if (style > 1 && edge < frayed(UV.y, id + (UV.x < 0.0 ? 40 : 42)) * (style == 3 ? 0.40 : 0.14) - 0.02) discard;
		vec3 grit = px < 0.5 ? ground_at(G_ASPHALT, ground, gx, gy) / L_ASPHALT : vec3(1.0);
		float rut = wheels(UV.x);
		c *= mix(vec3(1.0), grit, 1.25) * (0.93 + 0.12 * g.z + 0.05 * rut);
		vec3 k = cracks(UV, half_w, id, style == 0 ? 0.22 : style == 1 ? 0.55 : 0.92);
		if (style < 2) {
			// The sealer goes on in broad strokes, and wears off in flakes, first under the wheels.
			float stroke = step(0.5, fract(UV.y / 1.7 + 0.30 * wander(UV.x, 0.5, id + 12).x));
			vec3 seal = vec3(0.192, 0.190, 0.190) * (0.96 + 0.09 * stroke) * mix(vec3(1.0), grit, 0.45);
			float worn = style == 0 ? 0.0 : (0.22 + 0.34 * old) * (0.45 + rut) + 0.30 * wander(UV.y, 1.1, id + 13 + (UV.x < 0.0 ? 1 : 0)).x;
			float flake = 0.34 * f.z + 0.40 * facet(ground, 0.17).z + 0.26 * facet(ground, 0.075).z;
			float bare = 0.42 * step(flake, worn + 0.10) + 0.46 * step(flake, worn - 0.04);
			c = mix(seal, c, mix(style == 0 ? 0.0 : clamp(1.7 * worn - 0.42, 0.0, 0.88), bare, 1.0 - smoothstep(0.02, 0.07, px)));       // (from afar the average)
			c *= 1.0 - (style == 0 ? 0.30 : 0.52) * line(k.x, style == 0 ? 0.008 : 0.014, px);
		} else {
			// Mended with a square of new blacktop, tar around it.
			int part = int(floor(UV.y / 7.5));
			if (roll(part, id + 13) < 0.45) {
				vec2 size = vec2(0.45 + 0.6 * roll(part, id + 14), 0.5 + 1.1 * roll(part, id + 15));
				vec2 m = vec2((roll(part, id + 16) - 0.5) * 2.0 * max(half_w - size.x, 0.0), (float(part) + 0.5) * 7.5 + (roll(part, id + 17) - 0.5) * 3.0);
				vec2 d = abs(UV - m) - size;
				float out_ = max(d.x, d.y);
				if (out_ < 0.0) {
					c = vec3(0.265, 0.265, 0.27) * grit * (0.96 + 0.08 * f.z);
					k.x = 9.0;
				}
				c = mix(c, TAR, line(abs(out_), 0.05, px));
			}
			if (style == 2) {
				float band = 0.055 + 0.04 * wander(k.y, 0.23, id + 18).x;
				c = mix(c, TAR * (0.9 + 0.3 * f.z), line(k.x, band, px));
			} else {
				// Where the ground gave way it is broken into small pieces; in the worst places they are gone.
				int spot = int(floor(UV.y / 3.4));
				float r = roll(spot, id + 19);
				vec2 m = vec2((roll(spot, id + 20) < 0.5 ? -1.0 : 1.0) * (0.35 + 0.6 * roll(spot, id + 21)) * half_w * 0.8, (float(spot) + 0.35 + 0.3 * roll(spot, id + 22)) * 3.4);
				float in_ = 0.30 + 0.75 * r - length((UV - m) * vec2(1.0, 0.72)) - 0.30 * facet(ground, 0.3).z;
				if (r > 0.25 && in_ > 0.0) {
					vec2 s = shards(UV, 0.15);
					float gap = line(s.x, 0.015, px);
					c *= 0.86 + 0.24 * s.y;
					if (in_ > 0.42 && s.y > 0.35) {
						vec3 bed = ground_at(G_GRAVEL, ground * 1.6, gx * 1.6, gy * 1.6) / L_GRAVEL;
						c = vec3(0.43, 0.415, 0.385) * mix(vec3(dot(bed, vec3(0.30, 0.59, 0.11))), bed, 0.3);
					}
					c *= 1.0 - 0.55 * gap;
					c = mix(c, WEED * (0.7 + 0.5 * f.z), detail * step(s.x, 0.014) * step(0.80, facet(ground, 0.13).z));
					k.x = 9.0;
				}
				c *= 1.0 - 0.10 * line(k.x, 0.10, px);              // crumbled along the crack
				c *= 1.0 - 0.68 * line(k.x, 0.028, px);
			}
		}
		// Green comes up wherever it is open.
		float open = style == 3 ? 0.40 : style == 1 ? 0.13 : style == 2 ? 0.05 : 0.0;
		c = mix(c, WEED * (0.75 + 0.5 * own(floor(UV * 9.0))), detail * weeds(k.y, k.x, k.z, open));
		c = mix(c, WEED * (0.75 + 0.5 * f.z), detail * step(1.0 - 1.2 * open, facet(ground, 0.085).z) * step(edge, 0.28));
		c *= 1.0 - 0.20 * oil(UV, id);
	} else if (surface > 5.5) {
		// A bed: what the ground around it can't be.
		int what = COLOR.a < 0.12 ? G_CHIPS : COLOR.a < 0.37 ? G_DIRT : COLOR.a < 0.62 ? G_SHINGLE : G_GRAVEL;
		float light = COLOR.a < 0.12 ? L_CHIPS : COLOR.a < 0.37 ? L_DIRT : COLOR.a < 0.62 ? L_SHINGLE : L_GRAVEL;
		vec3 grit = ground_at(what, ground * 1.6, gx * 1.6, gy * 1.6) / light;
		c *= mix(vec3(dot(grit, vec3(0.30, 0.59, 0.11))), grit, 0.35);
	} else if (surface > 4.5) {
		// Bricks in rows across the way, each second row moved by half of one.
		vec2 size = vec2(COLOR.a, COLOR.a * 0.5);
		vec2 q = UV / size;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 row = floor(q);
		vec2 far = (0.5 - abs(q - row - 0.5)) * size;
		float r = own(row);
		float near = 1.0 - smoothstep(0.02, 0.08, px);
		float sides = step(edge, 0.14) * step(-0.01, edge);       // a row along both edges
		r = mix(r, own(vec2(floor(UV.y / COLOR.a), 3.0 * sign(UV.x))), sides);
		c *= mix(0.97, 0.80 + 0.36 * r, near) * (0.93 + 0.10 * facet(ground, 0.45).z + 0.05 * step(0.5, fract(UV.y / 1.15)));       // laid from several pallets
		c *= 1.0 - 0.10 * sides;
		float gap = mix(min(far.x, far.y), min(abs(edge - 0.14), (0.5 - abs(fract(UV.y / COLOR.a) - 0.5)) * COLOR.a), sides);
		c *= 1.0 - 0.38 * near * step(gap, 0.006);
		c = mix(c, WEED, near * step(0.95, own(floor(UV * 5.0) + 7.0)) * step(gap, 0.016));
	} else if (surface > 3.5) {
		// Poured concrete. Styles: 0 plain, 1 pebbles showing between smooth borders, 2 cracks filled with tar, 3 broken up.
		float two = step(0.5, COLOR.a);
		float old = (COLOR.a - 0.5 * two) * 2.2;
		vec3 f = facet(ground, 0.4);
		if (two > 0.5 && abs(UV.x) < 0.40 + 0.10 * f.z) discard;
		vec2 size = vec2(two > 0.5 ? 100.0 : max(half_w, 1.2), 1.8 + 0.6 * float((number >> 4) & 3));
		vec2 at = vec2(UV.x + 50.0 * two, UV.y);
		vec3 tone = slabs(at, size, style == 3 ? max(old, 0.85) : style == 1 ? 0.0 : old, detail);
		vec2 q = at / size;
		vec2 far = (0.5 - abs(fract(q) - 0.5)) * size;
		if (style == 1) {
			vec3 grit = ground_at(G_SHINGLE, ground * 2.6, gx * 2.6, gy * 2.6) / L_SHINGLE;
			float rim = step(min(min(far.x, far.y), edge), 0.085);
			c *= mix(mix(vec3(dot(grit, vec3(0.30, 0.59, 0.11))), grit, 0.5) * vec3(0.93, 0.89, 0.82), vec3(1.02), rim);
		} else if (style > 1) {
			vec3 k = cracks(UV, half_w, id, style == 2 ? 0.80 : 0.75);
			if (style == 2) {
				c = mix(c, TAR * 1.3, line(k.x, 0.045 + 0.03 * wander(k.y, 0.23, id + 18).x, px));
			} else {
				// One slab was mended with blacktop, others have sunk in.
				float r = roll(int(floor(q.x)) + 8, id + 24 + int(floor(q.y)));
				c *= r > 0.75 ? 0.88 : 1.0;
				if (r < 0.09 && two < 0.5) c = vec3(0.33, 0.325, 0.32) * ground_at(G_ASPHALT, ground, gx, gy) / L_ASPHALT;
				c *= 1.0 - 0.62 * line(k.x, 0.022, px);
				c = mix(c, WEED * (0.75 + 0.5 * f.z), detail * weeds(k.y, k.x, k.z, 0.34));
			}
		}
		c *= tone;
		// Rust, moss and dirt.
		c *= mix(vec3(1.0), vec3(0.90, 0.91, 0.82), patches(UV, half_w, id + 50, 3.1, 0.7, 0.9 * old));
		c *= 1.0 - 0.14 * oil(UV, id) * (1.0 - two);
		c *= 1.0 - 0.05 * old * wheels(UV.x);
	} else {
		bool square = COLOR.a > 0.01;
		c *= (square ? 0.96 : 0.90) * slabs(vec2(square ? UV.x : UV.x + 40.0, UV.y), vec2(square ? 1.5 : 100.0, 1.5), square ? 0.12 : 0.40, detail);
	}
	NORMAL = facet_normal(VERTEX);
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.9;
}
