// Furniture in homes (furniture_kit.gd). COLOR.rgb = tint (sRGB), COLOR.a = texture (skins.gdshaderinc).
//   An alpha of 1 (255) means the weed shops' own sheet: red = which print, green = how bright.
//   UV = meters along and up the surface.
//   CELLAR (see WorldAssets.cellar_materials): in a basement, lit by its lamps.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;   // lit like the rooms, see interior.gdshader

#include "res://shaders/skins.gdshaderinc"
#include "res://shaders/weed_skins.gdshaderinc"
#include "res://shaders/texel.gdshaderinc"

uniform sampler2DArray skin_color : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray skin_relief : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray weed_color : filter_linear_mipmap_anisotropic, repeat_enable;

#ifdef CELLAR
#include "res://shaders/cellar.gdshaderinc"

varying vec3 v_place;
#endif

varying vec3 wpos;
varying vec3 wnrm;
varying flat int v_layer;
varying flat vec3 v_skin;
varying flat float v_glow;          // of a print from the other sheet

void vertex() {
	v_layer = layer_of(COLOR);
	v_glow = 0.0;
	if (COLOR.a > 0.998) {
		v_layer = WEED_SHEET + min(int(COLOR.r * 255.0 + 0.5), WEED.length() - 1);
		v_skin = vec3(1.0, 1.0, WEED[v_layer - WEED_SHEET].z);
		v_glow = WEED[v_layer - WEED_SHEET].y;
	} else {
		v_skin = SKIN[v_layer];
	}
#ifdef CELLAR
	v_place = VERTEX;
#endif
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 k = vec2(1.0, -1.0) / v_skin.xy;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	// (VERTEX is where this spot is seen from the camera, in meters.)
	vec2 tx = at_most_48(dx, dFdx(VERTEX)) * k;
	vec2 ty = at_most_48(dy, dFdy(VERTEX)) * k;
	vec3 relief = vec3(0.0);
	vec3 c;
	if (v_layer >= WEED_SHEET) {
		c = textureGrad(weed_color, vec3(UV * k, float(v_layer - WEED_SHEET)), tx, ty).rgb * COLOR.g;
	} else {
		vec3 tex = textureGrad(skin_color, vec3(UV * k, float(v_layer)), tx, ty).rgb;
		relief = textureGrad(skin_relief, vec3(UV * k, float(v_layer)), tx, ty).rgb;
		relief.xy = relief.xy * 2.0 - 1.0;
		c = mix(tex, COLOR.rgb * tex * 2.0, relief.b);
	}
	vec3 n = normalize(wnrm) * (FRONT_FACING ? 1.0 : -1.0);
	// World directions in which the texture runs.
	vec3 px = dFdx(wpos);
	vec3 py = dFdy(wpos);
	float s = dx.x * dy.y - dx.y * dy.x < 0.0 ? -1.0 : 1.0;
	vec3 right = normalize((px * dy.y - py * dx.y) * s + vec3(1e-7));
	vec3 up = normalize((py * dx.x - px * dy.x) * s + vec3(1e-7));
	vec3 bumped = normalize(n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + up * relief.y);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9);
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = albedo;
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	// The room light of interior.gdshader. Insides (back faces) are in the dark.
	float base = n.y > 0.0 ? mix(0.76, 1.0, n.y) : mix(0.76, 0.42, -n.y);
	if (!FRONT_FACING) base *= 0.55;
	vec3 lamp = normalize(vec3(0.35, 0.85, 0.25));
	float shape = clamp(1.0 + 0.9 * (dot(bumped, lamp) - dot(n, lamp)) + 0.16 * dot(n, normalize(vec3(0.8, 0.0, 0.5))), 0.35, 1.6);
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float fres = pow(1.0 - clamp(-dot(v, bumped), 0.0, 1.0), 4.0);
	float gloss = clamp((0.62 - v_skin.z) * 1.6, 0.0, 1.0);
	// Polished tops mirror the ceiling; polished fronts a little of the windows.
	vec3 r = reflect(v, bumped);
	float shine = gloss * (0.05 + 0.5 * fres) * mix(0.35, 1.0, clamp(bumped.y, 0.0, 1.0))
		+ gloss * gloss * 0.35 * smoothstep(0.90, 0.99, dot(r, lamp));
	vec3 light = vec3(1.0, 0.93, 0.82) * base * shape;
	vec3 mirror = vec3(0.42, 0.40, 0.36) * shine * (FRONT_FACING ? 1.0 : 0.0);
#ifdef CELLAR
	light = cellar_light(v_place, bumped) * (FRONT_FACING ? 1.0 : 0.55);
	mirror *= light;
#endif
	EMISSION = albedo * light + mirror;
	if (v_layer == 189) EMISSION = pow(COLOR.rgb, vec3(2.2)) * vec3(1.0, 0.98, 0.93);            // a lamp (AM_LAMP)
	else if (v_layer == 185 || v_layer == 187 || v_layer == 208 || v_layer == 234 || v_layer == 271 || v_layer == TS_KIOSK || v_layer == TS_TILL || v_layer == BQ_KIOSK || v_layer == BQ_TILL) EMISSION = albedo;     // screens (AM_TV, AM_TILL, WJ_TILL, SB_TILL, CB_TILL, TS_KIOSK, TS_TILL, BQ_KIOSK, BQ_TILL)
	else if (v_layer == 211) EMISSION = albedo * 0.8;                // fish tanks (WJ_FISH)
	else if (v_layer == 229 || v_layer == 231 || v_layer == 278 || v_layer == 282 || v_layer == TS_TACOS || v_layer == BQ_BURGERS || v_layer == BQ_GLASS) EMISSION = albedo * 0.6;      // slush and warm food (SB_SLUSH, SB_HOTCASE, CB_BURGERS, CB_POTATO, TS_TACOS, BQ_BURGERS), stained glass
	else if (v_layer >= HP_VITALS && v_layer <= HP_GLASS) EMISSION = albedo;                       // monitors, X-rays, the chapel's window
	else if (v_layer >= SC_SLIDE && v_layer <= SC_SCREENS) EMISSION = albedo;                      // smart boards, score boards, computers in schools
	EMISSION = mix(EMISSION, albedo, v_glow);
	ROUGHNESS = v_skin.z;
	SPECULAR = 0.04;
}
