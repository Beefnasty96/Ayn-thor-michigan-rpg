// Stadiums (stadium_mesh.gd): walls, rows of seats, steel. COLOR.rgb = tint (sRGB), COLOR.a = material
// (surface_tex.gdshaderinc), UV in meters. UV2.x says how it is drawn:
//   0 with the material's texture, 1 in one colour, 2 backs of chairs and 3 their seats (UV.x counts chairs, UV.y from 0 to 1),
//   4 rows of seats from afar (UV.y counts rows).
// UV2.y = how light it is there. INDOOR (WorldAssets.stadium_material): lit by its own lamps, no sun.
shader_type spatial;
#ifdef INDOOR
render_mode unshaded, shadows_disabled;
#endif

#include "res://shaders/surface_tex.gdshaderinc"

varying flat ivec2 v_what;     // mode, material
varying flat vec3 v_surface;
#ifdef INDOOR
varying vec3 v_up;
#else
#include "res://shaders/sunlight.gdshaderinc"
#endif

void vertex() {
	v_what = ivec2(int(UV2.x + 0.5), layer_of(COLOR.a));
	v_surface = SURFACE[v_what.y];
#ifdef INDOOR
	v_up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
#endif
}

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 c = COLOR.rgb;
	vec3 n = NORMAL;
	float rough = 0.7;
	float dark = 1.0;
	if (v_what.x == 0) {
		vec3 relief;
		c = surface_at(v_what.y, v_surface.xy, c, UV, dx, dy, relief);
		rough = max(v_surface.z, 0.45);
#ifndef INDOOR
		vec3 right;
		vec3 up;
		uv_axes(n, dFdx(VERTEX), dFdy(VERTEX), dx, dy, right, up);
		n = normalize(n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + up * relief.y);
#endif
	} else if (v_what.x == 4) {
		// Row by row: the seats, their shadow, the step. Too far away for that: what they are together.
		float w = fwidth(UV.y);
		float y = fract(UV.y);
		float seat = smoothstep(0.30 - w, 0.30 + w, y) * (1.0 - smoothstep(0.88 - w, 0.88 + w, y));
		vec3 stone = vec3(0.58, 0.57, 0.55);
		vec3 near = mix(stone * (0.55 + 0.45 * smoothstep(0.0, 0.3, y)), c * 0.96, seat);
		c = mix(near, mix(stone * 0.8, c, 0.62), clamp(w * 1.6 - 0.2, 0.0, 1.0));
	} else if (v_what.x >= 2) {
		// Between two chairs one sees the step behind them.
		float w = fwidth(UV.x);
		float x = abs(fract(UV.x) - 0.5);
		float y = UV.y;
		float round_ = v_what.x == 2 ? 0.46 - 0.10 * smoothstep(0.80, 1.0, y) * smoothstep(0.80, 1.0, y) : 0.46;
		float gap = smoothstep(round_ - w, round_ + w, x) * (1.0 - clamp(w * 2.0 - 0.6, 0.0, 1.0));
		if (y < 0.0) gap = max(gap, smoothstep(0.10 - w, 0.10 + w, x) * 0.9);
		c *= v_what.x == 2 ? 0.86 + 0.18 * clamp(y, 0.0, 1.0) : 1.0 - 0.18 * y;
		c *= 1.0 - 0.10 * smoothstep(0.30, 0.44, x);
		c = mix(c, vec3(0.36, 0.355, 0.345), gap);
		rough = 0.55;
	}
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
#ifdef INDOOR
	vec3 up3 = normalize(v_up);
	float base = up3.y > 0.5 ? 1.0 : (up3.y < -0.5 ? 0.72 : 0.80 + 0.10 * up3.x + 0.05 * up3.z);
	ALBEDO = albedo * vec3(1.0, 0.97, 0.92) * base * UV2.y * 1.15;
#else
	ALBEDO = albedo;
	NORMAL = n;
	AO = UV2.y;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
#endif
}
