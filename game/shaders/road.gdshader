// Roads, sidewalks, paths and railways. COLOR.rgb = surface, COLOR.a = 0.5 centre line, 1.0 railway,
//   one way: 0.3 lane lines, 0.1 / 0.2 highway along / against the line: lane and edge lines
//   UV  = meters from the centre line, meters along the road
//   UV2 = drawing order where roads cross, 100 * surface + half width
//         (surface 0 asphalt, 1 concrete slabs, 2 dirt or gravel with uneven edges,
//         COLOR.a > 0.01 on concrete: slabs are square,
//         3 crosswalk paint: bars where COLOR.a < 0.5, else two lines,
//         4 poured driveway, see drive() for COLOR.a, 5 bricks or paving stones, COLOR.a: how long one is,
//         6 flower bed, COLOR.a: 0 bark, 0.25 earth, 0.5 pebbles, 0.75 gravel; 7 old asphalt driveway, COLOR.a: how old)
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://shaders/ground_tex.gdshaderinc"
#include "res://shaders/facets.gdshaderinc"

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
	// Roads lie only centimeters above the ground. Far away the depth buffer can't tell them
	// apart, so give them the depth of a point slightly nearer (same place on the screen).
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = length(view.xyz);
	float pull = min(UV2.x * (2e-4 * d + 1e-6 * d * d), 6.0);
	vec4 at = PROJECTION_MATRIX * view;
	// (Not nearer to the sun: bridges would throw a shadow on themselves.)
	if (at.w > 0.5 && !IN_SHADOW_PASS) {
		vec4 near = PROJECTION_MATRIX * vec4(view.xyz * (1.0 - pull / d), 1.0);
		at.z = near.z / near.w * at.w;
	}
	POSITION = at;
}

#include "res://shaders/sunlight.gdshaderinc"

float own(vec2 p) {
	return fract(sin(dot(mod(p, 289.0), vec2(12.9898, 78.233))) * 43758.5453);
}

// How green a joint is at `along` meters: weeds are small triangles that grow out of it. off: meters from its middle.
float weeds(float along, float off, float id, float many) {
	float k = floor(along / 0.11);
	float r = own(vec2(k, id));
	float tall = (0.02 + 0.09 * fract(r * 57.0)) * step(1.0 - many, r) * step(0.35, own(vec2(floor(along / 0.9), id + 3.0)));
	return step(abs(off), tall * (1.0 - abs(fract(along / 0.11) * 2.0 - 1.0)));
}

// Poured concrete in slabs of `size` (meters). Every slab has a tone of its own; some have cracked, some were poured again.
// old: 0 new to 1 worn out. Returns the colour to multiply with.
vec3 slabs(vec2 uv, vec2 size, float old, float detail) {
	vec2 q = uv / size;
	vec2 id = floor(q);
	vec2 at = (q - id) * size;
	float r = own(id);
	float tone = 0.90 + 0.13 * r;
	tone = r > 0.93 ? 1.10 : tone;                               // poured again
	vec3 c = vec3(tone, tone, tone * (0.955 + 0.045 * fract(r * 17.0)));
	// Worn corners: flat triangles, a little darker.
	vec2 far = min(at, size - at);
	float corner = 0.22 * fract(r * 91.0) * old;
	c *= 1.0 - 0.10 * step(far.x + far.y, corner);
	if (detail > 0.0) {
		float joint = max(step(far.x, 0.011) * step(size.x, 90.0), step(far.y, 0.011));
		// A crack from side to side, or from a joint to a side.
		float broken = step(1.0 - 0.16 - 0.42 * old, fract(r * 23.0)) * step(r, 0.93);
		float slant = fract(r * 71.0) - 0.5;
		float turned = step(0.5, fract(r * 131.0)) * step(size.x, 90.0);
		float w = mix(at.x, at.y, turned);
		float v = mix(at.y, at.x, turned);
		float long = mix(size.y, min(size.x, 3.0), turned);
		float line = long * (0.5 + 0.5 * slant) + slant * w * 0.7 + 0.09 * (abs(fract(w * 1.3 + r * 9.0) * 2.0 - 1.0) - 0.5) + 0.03 * abs(fract(w * 4.7) * 2.0 - 1.0);
		float crack = broken * step(abs(v - line), 0.009);
		c *= 1.0 - detail * (0.34 * joint + 0.42 * crack * (1.0 - joint));
		float green = max(weeds(uv.x, far.y, id.y + step(at.y, size.y * 0.5) + 11.0, 0.10 + 0.5 * old), step(size.x, 90.0) * weeds(uv.y, far.x, id.x + step(at.x, size.x * 0.5) + 37.0, 0.10 + 0.5 * old));
		green = max(green, broken * weeds(w, v - line, r * 40.0, 0.15 + 0.5 * old));
		c = mix(c, vec3(0.50, 0.66, 0.28) * (0.75 + 0.5 * own(floor(uv * 9.0))), green * detail);
	}
	return c;
}

// Dark spots where cars have stood: angular, about one per car. x: from the middle, y: along.
float oil(vec2 uv, vec2 at_ground) {
	float k = floor(uv.y / 5.2);
	float r = own(vec2(k, 5.0));
	vec2 m = vec2((r - 0.5) * 0.7, (k + 0.35 + 0.3 * fract(r * 13.0)) * 5.2);
	vec3 f = facet(at_ground, 0.22);
	return step(0.35, r) * step(length((uv - m) * vec2(1.0, 0.7)) + 0.35 * f.z, 0.30 + 0.28 * fract(r * 7.0));
}

void fragment() {
	vec3 c = COLOR.rgb;
	float surface = floor(UV2.y / 100.0 + 0.0001);
	float half_w = UV2.y - surface * 100.0;
	float edge = half_w - abs(UV.x);                          // meters to the edge
	vec2 gx = dFdx(ground);
	vec2 gy = dFdy(ground);
	float px = fwidth(UV.x) + fwidth(UV.y);
	float detail = 1.0 - smoothstep(0.03, 0.10, px);
	if (surface > 6.5) {
		// Blacktop that somebody has to live with: gray with age, patched, broken off at its edges.
		vec3 f = facet(ground, 0.55);
		if (edge < (f.z - 0.55) * 0.35 * COLOR.a) discard;
		if (px < 0.5) c *= ground_at(G_ASPHALT, ground, gx, gy) / L_ASPHALT;
		vec3 g = facet(ground + 40.0, 2.0);
		c *= 1.0 + COLOR.a * (0.30 * step(0.80, g.z) - 0.10);
		c = mix(c, vec3(0.36, 0.42, 0.22), detail * COLOR.a * step(0.93, facet(ground, 0.16).z) * step(edge, 0.35));
		c *= 1.0 - 0.24 * oil(UV, ground);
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
		vec2 id = floor(q);
		vec2 far = (0.5 - abs(q - id - 0.5)) * size;
		float r = own(id);
		float near = 1.0 - smoothstep(0.012, 0.045, px);
		float sides = step(edge, 0.14) * step(-0.01, edge);       // a row along both edges
		r = mix(r, own(vec2(floor(UV.y / COLOR.a), 3.0 * sign(UV.x))), sides);
		c *= mix(0.97, 0.80 + 0.36 * r, near);
		c *= 1.0 - 0.10 * sides;
		float gap = mix(min(far.x, far.y), min(abs(edge - 0.14), (0.5 - abs(fract(UV.y / COLOR.a) - 0.5)) * COLOR.a), sides);
		c *= 1.0 - 0.38 * near * step(gap, 0.006);
		c = mix(c, vec3(0.36, 0.45, 0.20), near * step(0.95, own(floor(UV * 5.0) + 7.0)) * step(gap, 0.016));
	} else if (surface > 3.5) {
		// A poured driveway. COLOR.a: how old (0 to 0.45), + 0.5: only two strips for the wheels, grass between them.
		float two = step(0.5, COLOR.a);
		float old = (COLOR.a - 0.5 * two) * 2.2;
		vec3 f = facet(ground, 0.4);
		if (two > 0.5 && abs(UV.x) < 0.40 + 0.10 * f.z) discard;
		c *= slabs(vec2(UV.x + mix(0.0, 50.0, two), UV.y), vec2(two > 0.5 ? 100.0 : max(half_w, 1.2), 2.4), old, detail);
		c *= 1.0 - 0.20 * oil(UV, ground) * (1.0 - two);
	} else if (surface > 2.5) {
		float on = COLOR.a < 0.5 ? step(fract(UV.y / 1.22), 0.5) : step(edge, 0.3);
		if (on < 0.5) discard;
	} else if (surface > 1.5) {
		// Dirt and gravel with uneven edges. (The colour is in the vertices.) COLOR.a > 0.4: two tracks with grass between them.
		vec3 f = facet(ground, 1.25);
		if (edge < (f.z - 0.35) * 0.6) discard;
		if (COLOR.a > 0.4 && COLOR.a < 0.6 && abs(UV.x) < 0.12 + 0.42 * facet(ground, 0.5).z) discard;
		vec3 grit = f.z > 0.5 ? ground_at(G_GRAVEL, ground, gx, gy) / L_GRAVEL : ground_at(G_DIRT, ground, gx, gy) / L_DIRT;
		if (COLOR.a > 0.1 && COLOR.a < 0.3) grit = ground_at(G_GRAVEL, ground, gx, gy) / L_GRAVEL;      // gravel all over
		c *= 0.92 * mix(vec3(dot(grit, vec3(0.30, 0.59, 0.11))), grit, 0.3);
	} else if (surface > 0.5) {
		bool square = COLOR.a > 0.01;                             // pavement downtown
		c *= 0.96 * slabs(vec2(square ? UV.x : UV.x + 40.0, UV.y), vec2(square ? 1.5 : 100.0, 1.5), square ? 0.12 : 0.40, detail);
	} else {
		c *= 1.16;
		if (px < 0.5) c *= ground_at(G_ASPHALT, ground, gx, gy) / L_ASPHALT;
		if (COLOR.a > 0.05 && COLOR.a < 0.4) {
			// One-way: white dashes between lanes, on highways yellow left and white right edge lines.
			float lanes = max(1.0, round((2.0 * half_w - 3.5) / 3.7));
			float side = COLOR.a > 0.15 && COLOR.a < 0.25 ? -UV.x : UV.x;       // to the right
			float highway = step(COLOR.a, 0.25);
			float shoulder = highway * 0.95;                                   // wider on the right
			float lane = lanes > 1.5 ? 3.66 : 4.3;
			float x = side + shoulder + lanes * lane * 0.5;                     // from the left line
			float wide = max(0.07, 0.6 * fwidth(UV.x));
			float k = round(x / lane);
			float on = 1.0 - smoothstep(wide * 0.8, wide * 1.2, abs(x - k * lane));
			float between = step(0.5, k) * step(k, lanes - 0.5) * step(0.75, fract(UV.y / 12.0));
			float edges = highway * step(0.0, k + 0.5) * step(k, lanes + 0.5) * (1.0 - step(0.5, k) * step(k, lanes - 0.5));
			vec3 line = highway * step(k, 0.5) > 0.5 ? vec3(0.85, 0.68, 0.18) : vec3(0.82, 0.82, 0.80);
			c = mix(c, line, on * max(between, edges) * min(1.0, 0.09 / wide));
		} else if (COLOR.a > 0.4 && COLOR.a < 0.75) {
			// Dashed yellow centre line.
			float dash = step(0.45, fract(UV.y / 12.0));
			float centre = (1.0 - step(0.12, abs(UV.x))) * dash;
			c = mix(c, vec3(0.85, 0.68, 0.18), centre);
		}
	}
	if (surface < 0.5 && COLOR.a > 0.75) {
		// Two steel rails on gravel with sleepers.
		float rail = 1.0 - step(0.06, abs(abs(UV.x) - 0.72));
		float sleeper = step(0.6, fract(UV.y / 0.65)) * (1.0 - step(1.25, abs(UV.x)));
		c = mix(c, vec3(0.22, 0.16, 0.11), sleeper);
		c = mix(c, vec3(0.55, 0.55, 0.58), rail);
	}
	NORMAL = facet_normal(VERTEX);
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.9;
}
