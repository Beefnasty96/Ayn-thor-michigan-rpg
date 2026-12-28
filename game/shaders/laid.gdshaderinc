// What lies flat on the ground (roads, sidewalks, driveways): its vertices, and slabs of concrete. UV = meters from the middle and
// along it, UV2.x = drawing order where things cross.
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

float own(vec2 p) {
	return fract(sin(dot(mod(p, 289.0), vec2(12.9898, 78.233))) * 43758.5453);
}

// How green a joint is at `along` meters: weeds are small triangles that grow out of it. off: meters from its middle.
float weeds(float along, float off, float id, float many) {
	float k = floor(along / 0.11);
	float r = own(vec2(k, id));
	many *= 0.2 + 1.5 * own(vec2(id, 7.0));                      // some joints are full of them, some have none
	float tall = (0.02 + 0.08 * fract(r * 57.0)) * step(1.0 - many, r) * step(0.35, own(vec2(floor(along / 0.9), id + 3.0)));
	float wide = 0.25 + 0.30 * fract(r * 311.0);
	return step(abs(off), tall * (1.0 - abs(fract(along / 0.11) - 0.5 - (0.5 - wide) * (2.0 * fract(r * 173.0) - 1.0)) / wide));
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
