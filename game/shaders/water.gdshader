// Lakes, the Great Lakes, rivers and streams. Opaque for speed on mobile GPUs.
//   UV    = the current in m/s (east, south), zero on lakes
//   COLOR = (kind / 4: 0 Great Lake, 1 lake, 2 pond, 3 river; how steep the water runs, 0..1)
//   UV2   = on small streams: meters from the middle, half width. (0, 0) elsewhere.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D wave_normals : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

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
	vec3 n;
	float foam = 0.0;
	float speed = length(UV);
#ifndef FAR
	if (boats > 0 && in_boat(world_pos)) discard;
	if (speed > 0.03) {
		// The ripples ride on the current. Two copies take turns, each fading out before it has
		// been stretched too far by currents that differ from place to place.
		const float LIFE = 4.0;
		float t = TIME / LIFE + texture(detail_noise, p / 125.0).r;
		float a = fract(t);
		float b = fract(t + 0.5);
		vec2 pa = p - UV * (a - 0.5) * LIFE;
		vec2 pb = p - UV * (b - 0.5) * LIFE + vec2(3.1, 1.7);
		float mix_b = abs(a - 0.5) * 2.0;
		// Periods divide the 1 km tile, so there are no seams between tiles.
		vec3 na = texture(wave_normals, pa / 5.0).rgb;
		vec3 nb = texture(wave_normals, pb / 5.0).rgb;
		n = mix(na, nb, mix_b);
		// Flecks of foam show which way it runs; rapids and falls turn white.
		float fa = texture(detail_noise, pa / 6.25).r * texture(detail_noise, pa / 1.25).r;
		float fb = texture(detail_noise, pb / 6.25).r * texture(detail_noise, pb / 1.25).r;
		float fleck = mix(fa, fb, mix_b);
		float rough = clamp(COLOR.g * 1.3 + (speed - 0.5) * 0.10, 0.0, 1.0);
		if (rough > 0.3) {
			// Falling water is drawn out into long streaks.
			vec2 d = UV / speed * 0.45;
			float sa = 0.0;
			float sb = 0.0;
			for (int q = 0; q < 5; q++) {
				sa += texture(detail_noise, (pa + d * float(q)) / 2.5).r;
				sb += texture(detail_noise, (pb + d * float(q)) / 2.5).r;
			}
			float streak = mix(sa, sb, mix_b) * 0.2;
			fleck = mix(fleck, streak * streak, smoothstep(0.3, 0.6, rough));
		}
		foam = smoothstep(0.42 - rough * 0.36, 0.56 - rough * 0.30, fleck) * (0.35 + 0.65 * rough);
		NORMAL_MAP_DEPTH = 0.45 + 0.8 * rough;
	} else
#endif
	{
		vec3 n1 = texture(wave_normals, p / 25.0 + TIME * vec2(0.010, 0.018)).rgb;
		vec3 n2 = texture(wave_normals, p / 12.5 - TIME * vec2(0.016, 0.006)).rgb;
		n = mix(n1, n2, 0.5);
		NORMAL_MAP_DEPTH = 0.5;
	}
	NORMAL_MAP = normalize(n);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(deep, vec3(0.071, 0.172, 0.268), fres * 0.35);
	float gloss = 0.06;
	float spec = 0.45;
	if (UV2.y > 0.0) {
		// A small stream: shallow at the sides, then wet mud that thins out into the grass.
		float n1 = texture(detail_noise, p / 6.25).r;
		float n2 = texture(detail_noise, p / 1.25).r;
		float edge = UV2.y - abs(UV2.x) + (n1 - 0.5) * 0.9 + (n2 - 0.5) * 0.35;
		if (edge < -0.45) discard;
		vec3 bed = vec3(0.095, 0.070, 0.042) * (0.6 + 0.8 * n2);
		float wet = smoothstep(-0.06, 0.05, edge);
		c = mix(bed, mix(bed * 0.75, c, smoothstep(0.0, 0.9, edge)), wet);
		foam = max(foam * wet, wet * (1.0 - smoothstep(0.02, 0.12, edge)) * 0.25 * smoothstep(0.1, 0.5, speed));
		gloss = mix(0.75, gloss, wet);
		spec = mix(0.25, spec, wet);
	}
	ALBEDO = mix(c, vec3(0.70, 0.74, 0.74), foam);
	ROUGHNESS = mix(gloss, 0.6, foam);
	SPECULAR = spec;
}
