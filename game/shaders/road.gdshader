// Roads, sidewalks, paths and railways. COLOR.rgb = surface, COLOR.a = 0.5 centre line, 1.0 railway,
//   one way: 0.3 lane lines, 0.1 / 0.2 highway along / against the line: lane and edge lines
//   UV  = meters from the centre line, meters along the road
//   UV2 = drawing order where roads cross, 100 * surface + half width
//         (surface 0 asphalt, 1 concrete slabs, 2 dirt or gravel with uneven edges,
//         COLOR.a > 0.01 on concrete: slabs are square,
//         3 crosswalk paint: bars where COLOR.a < 0.5, else two lines)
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

void fragment() {
	vec3 c = COLOR.rgb;
	float surface = floor(UV2.y / 100.0 + 0.0001);
	float half_w = UV2.y - surface * 100.0;
	float edge = half_w - abs(UV.x);                          // meters to the edge
	vec2 gx = dFdx(ground);
	vec2 gy = dFdy(ground);
	float px = fwidth(UV.x) + fwidth(UV.y);
	float detail = 1.0 - smoothstep(0.03, 0.10, px);
	if (surface > 2.5) {
		float on = COLOR.a < 0.5 ? step(fract(UV.y / 1.22), 0.5) : step(edge, 0.3);
		if (on < 0.5) discard;
	} else if (surface > 1.5) {
		// Dirt and gravel with uneven edges. (The colour is in the vertices.)
		vec3 f = facet(ground, 1.25);
		if (edge < (f.z - 0.35) * 0.6) discard;
		vec3 grit = f.z > 0.5 ? ground_at(G_GRAVEL, ground, gx, gy) / L_GRAVEL : ground_at(G_DIRT, ground, gx, gy) / L_DIRT;
		c *= 0.92 * mix(vec3(dot(grit, vec3(0.30, 0.59, 0.11))), grit, 0.3);
	} else if (surface > 0.5) {
		c *= 0.94;
		float joint = step(fract(UV.y / 1.5), 0.02);              // between slabs
		if (COLOR.a > 0.01) joint = max(joint, step(fract(UV.x / 1.5), 0.02));   // pavement downtown
		c *= 1.0 - 0.28 * detail * joint;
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
	if (COLOR.a > 0.75) {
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
