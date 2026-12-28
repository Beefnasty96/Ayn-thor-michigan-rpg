// Lakes, the Great Lakes, rivers and streams: flat triangles that rock a little, each in its own light. Opaque for speed.
//   UV    = the current in m/s (east, south), zero on lakes
//   COLOR = (kind / 4: 0 Great Lake, 1 lake, 2 pond, 3 river; how steep the water runs, 0..1)
//   UV2   = on small streams: meters from the middle, half width. (0, 0) elsewhere.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shaders/facets.gdshaderinc"
#include "res://shaders/boat_hole.gdshaderinc"

varying vec3 local_pos;
varying vec2 world_pos;
varying flat vec3 deep;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	int kind = int(COLOR.r * 4.0 + 0.5);
	vec3 c = vec3(0.10, 0.33, 0.40);                       // Great Lakes: clear blue green
	if (kind == 1) c = vec3(0.11, 0.27, 0.33);
	else if (kind == 2) c = vec3(0.17, 0.24, 0.20);
	else if (kind == 3) c = vec3(0.20, 0.24, 0.19);       // rivers carry silt and tannin
	deep = pow(c, vec3(2.2));
#ifdef FAR
	// The distant ground is coarse and would cover the rivers: draw water as if a little nearer.
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = length(view.xyz);
	float pull = min(d * 0.012, 60.0) * (kind == 3 ? 1.0 : 0.15);
	vec4 at = PROJECTION_MATRIX * view;
	if (at.w > 0.5) {
		vec4 near = PROJECTION_MATRIX * vec4(view.xyz * (1.0 - pull / d), 1.0);
		at.z = near.z / near.w * at.w;
	}
	POSITION = at;
#endif
}

void fragment() {
	vec2 p = local_pos.xz;
	float wide = max(length(dFdx(p)), length(dFdy(p)));
	float close = 1.0 - smoothstep(0.4, 1.6, wide);          // far away the triangles are too small to be drawn one by one
	float speed = length(UV);
	float foam = 0.0;
	float own;
#ifndef FAR
	if (boats > 0 && in_boat(world_pos)) discard;
	if (speed > 0.03) {
		// The triangles ride on the current. Two copies take turns, each fading out before it has
		// been stretched too far by currents that differ from place to place.
		const float LIFE = 4.0;
		float t = TIME / LIFE;
		float a = fract(t);
		float b = fract(t + 0.5);
		float fa = facet(p - UV * (a - 0.5) * LIFE, 2.5).z;
		float fb = facet(p - UV * (b - 0.5) * LIFE + vec2(3.1, 1.7), 2.5).z;
		own = mix(fa, fb, abs(a - 0.5) * 2.0);
		// Flecks of foam show which way it runs; rapids and falls turn white.
		float rough = clamp(COLOR.g * 1.3 + (speed - 0.5) * 0.10, 0.0, 1.0);
		foam = smoothstep(0.975 - rough * 0.80, 1.0 - rough * 0.70, own) * (0.20 + 0.80 * rough) * mix(rough, 1.0, close);
	} else
#endif
	{
		own = facet(p, 4.0).z;
	}
	float rock = TIME * (0.5 + 0.5 * own) + own * 40.0;
	vec3 n = normalize(vec3(0.018 * sin(rock) * close, 1.0, 0.018 * cos(rock * 0.83) * close));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(deep * 1.25, vec3(0.071, 0.172, 0.268), fres * 0.35) * (1.0 + (own - 0.5) * 0.30 * close);
	float gloss = 0.5;
	float spec = 0.22;
	if (UV2.y > 0.0) {
		// A small stream: shallow at the sides, then wet mud.
		vec3 f = facet(p, 0.625);
		float edge = UV2.y - abs(UV2.x) + (f.z - 0.5) * 0.5;
		if (edge < -0.25) discard;
		vec3 bed = vec3(0.080, 0.056, 0.034) * (0.85 + 0.3 * f.z);
		if (edge < 0.0) {
			c = bed;
			foam = 0.0;
			gloss = 0.8;
			spec = 0.2;
		} else if (edge < 0.45) {
			c = mix(bed, c, 0.55);
		}
	}
	ALBEDO = mix(c, vec3(0.70, 0.74, 0.74), foam);
	ROUGHNESS = mix(gloss, 0.8, foam);
	SPECULAR = spec;
}
