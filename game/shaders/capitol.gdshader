// The State Capitol (scripts/capitol_kit.gd). COLOR.rgb = tint (sRGB), COLOR.a = surface (surface_tex.gdshaderinc).
//   From FIRST_TILED on it is a picture that covers a wall by the meter.
//   UV = meters, or 0 to 1 on a picture; UV2.x = 0, or 1 + a picture of textures/capitol.jpg; UV2.y = how much light gets there.
// WorldAssets makes a copy with CAPITOL_INSIDE defined: no sky and no sun in there, but the light of chandeliers, as in interior.gdshader.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/surface_tex.gdshaderinc"
#include "res://shaders/texel.gdshaderinc"
#include "res://shaders/capitol_pics.gdshaderinc"

uniform sampler2DArray pictures : filter_linear_mipmap_anisotropic, repeat_enable;

varying flat ivec2 v_what;       // surface, picture or -1
varying flat vec3 v_surface;     // SURFACE[surface], or for a picture: how often it fits into a meter (1 for those with UV of their own), 1 for those, how rough
varying vec3 wpos;
varying vec3 wnrm;
varying float v_light;

void vertex() {
	int layer = layer_of(COLOR.a);
	v_what = ivec2(layer, int(UV2.x + 0.5) - 1);
	if (v_what.y >= 0) {
		v_surface = vec3(1.0, 1.0, 0.7);
	} else if (layer >= FIRST_TILED) {
		vec3 tile = TILED[layer - FIRST_TILED];
		v_what.y = int(tile.x + 0.5);
		v_surface = vec3(1.0 / tile.y, 0.0, tile.z);
	} else {
		v_surface = SURFACE[layer];
	}
	v_light = UV2.y;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Smooth random patches, 0..1.
float patches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + 1.0), f.x), f.y);
}

#define SHINE 0.15
#ifndef CAPITOL_INSIDE
#define BOUNCE vec3(0.27, 0.20, 0.11)
#endif
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 px = dFdx(wpos);
	vec3 py = dFdy(wpos);
	vec3 n = normalize(wnrm);
	vec3 relief = vec3(0.0);
	vec3 c;
	float rough = 0.7;
	if (v_what.y >= 0) {
		// (By the meter the heights grow upwards, in a picture they grow downwards.)
		vec2 k = vec2(v_surface.x, v_surface.y > 0.5 ? 1.0 : -v_surface.x);
		c = textureGrad(pictures, vec3(UV * k, float(v_what.y)), at_most_48(dx * k, px), at_most_48(dy * k, py)).rgb * COLOR.rgb;
		rough = v_surface.z;
	} else {
		c = surface_at(v_what.x, v_surface.xy, COLOR.rgb, UV, dx, dy, relief);
		rough = v_surface.z;
	}
#ifndef CAPITOL_INSIDE
	// Weather: patches, and darker where the rain doesn't wash it.
	c *= 0.90 + 0.17 * patches(vec2(wpos.x + wpos.z, wpos.y) * 0.31);
	c *= n.y < -0.5 ? 0.80 : 1.0;
#endif
	vec3 right;
	vec3 up;
	uv_axes(n, px, py, dx, dy, right, up);
	vec3 bumped = normalize(n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + up * relief.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ROUGHNESS = rough;
#ifdef CAPITOL_INSIDE
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.96);
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.6));      // (deeper than painted: this light washes colors out)
	ALBEDO = albedo;
	float base = n.y > 0.5 ? 0.95 : (n.y < -0.5 ? 0.84 : 0.80);
	vec3 lamp = normalize(vec3(0.35, 0.85, 0.25));
	float shape = clamp(0.92 + 0.30 * dot(n, normalize(vec3(0.5, 0.25, 0.35))) + 0.9 * (dot(bumped, lamp) - dot(n, lamp)), 0.35, 1.6);
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float fres = pow(1.0 - clamp(-dot(v, bumped), 0.0, 1.0), 4.0);
	float gloss = clamp((0.6 - rough) * 1.6, 0.0, 1.0);
	vec3 shine = vec3(0.42, 0.40, 0.36) * gloss * step(0.5, n.y) * (0.04 + 0.5 * fres);
	EMISSION = (albedo * vec3(1.0, 0.93, 0.82) * base * shape + shine) * v_light * 0.58;
	SPECULAR = 0.04;
#else
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.84);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 0.8 * v_light;
	SPECULAR = 0.15;
#endif
}
