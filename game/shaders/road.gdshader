// Roads, sidewalks, paths and railways. COLOR.rgb = surface, COLOR.a = 0.5 centre line, 1.0 railway,
//   one way: 0.3 lane lines, 0.1 / 0.2 highway along / against the line: lane and edge lines
//   UV  = meters from the centre line, meters along the road
//   UV2 = drawing order where roads cross, 100 * surface + half width
//         (surface 0 asphalt, 1 concrete slabs, 2 dirt or gravel with ragged edges,
//         COLOR.a > 0.01 on concrete: slabs are square,
//         3 crosswalk paint: bars where COLOR.a < 0.5, else two lines)
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shaders/ground_tex.gdshaderinc"

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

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

#define SHINE 0.2
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 c = COLOR.rgb;
	float surface = floor(UV2.y / 100.0 + 0.0001);
	float half_w = UV2.y - surface * 100.0;
	float edge = half_w - abs(UV.x);                          // meters to the edge
	float n1 = texture(detail_noise, ground / 6.25).r;        // periods divide 1000 m: no seams
	float n2 = texture(detail_noise, ground / 1.25).r;
	float px = fwidth(UV.x) + fwidth(UV.y);
	float detail = 1.0 - smoothstep(0.03, 0.10, px);
	if (surface > 2.5) {
		float on = COLOR.a < 0.5 ? step(fract(UV.y / 1.22), 0.5) : step(edge, 0.3);
		if (on < 0.5 || n2 + 0.35 * n1 < 0.32) discard;           // worn
		c *= 0.80 + 0.22 * n1;
	} else if (surface > 1.5) {
		// Dirt and gravel thin out into the grass.
		if (edge < (n2 * 0.8 + n1 * 0.4 - 0.25) * 0.8) discard;
		vec3 grit = ground_at(G_GRAVEL, M_GRAVEL, ground);
		vec3 dirt = ground_at(G_DIRT, M_DIRT, ground);
		vec3 mixed = mix(dirt, grit, smoothstep(0.35, 0.65, n2));
		mixed = mix(vec3(dot(mixed, vec3(0.30, 0.59, 0.11))), mixed, 0.35);   // the colour is in the vertices
		c *= (0.72 + 0.5 * n1) * mixed * 2.4;
	} else if (surface > 0.5) {
		c *= 0.90 + 0.10 * n1 + 0.07 * (n2 - 0.5);
		float joint = step(fract(UV.y / 1.5), 0.02);              // between slabs
		if (COLOR.a > 0.01) joint = max(joint, step(fract(UV.x / 1.5), 0.02));   // pavement downtown
		c *= 1.0 - 0.28 * detail * joint;
	} else {
		float wear = texture(detail_noise, UV * vec2(0.5, 0.05)).r;
		vec3 tar = ground_at(G_ASPHALT, M_ASPHALT, ground);
		c *= (1.08 + 0.12 * wear + 0.14 * n1 + 0.10 * n2) * mix(vec3(1.0), tar * 3.05, 0.8);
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
		// Grit and dust collect along the edges.
		if (half_w > 0.5) c = mix(c, vec3(0.38, 0.35, 0.29), 0.6 * (1.0 - smoothstep(0.0, 0.55, edge + 0.4 * (n2 - 0.5))));
	}
	if (COLOR.a > 0.75) {
		// Two steel rails on gravel with sleepers.
		float rail = 1.0 - step(0.06, abs(abs(UV.x) - 0.72));
		float sleeper = step(0.6, fract(UV.y / 0.65)) * (1.0 - step(1.25, abs(UV.x)));
		c = mix(c, vec3(0.22, 0.16, 0.11), sleeper);
		c = mix(c, vec3(0.55, 0.55, 0.58), rail);
	}
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
