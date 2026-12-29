// Furniture in homes (furniture_kit.gd). COLOR.rgb = tint (sRGB), COLOR.a = texture (skins.gdshaderinc).
//   An alpha of 1 (255) means the weed shops' own sheet: red = which print, green = how bright.
//   UV = meters along and up the surface.
//   CELLAR (see WorldAssets.cellar_materials): in a basement, lit by its lamps.
//   LOOSE (see WorldAssets.loose_material): something small out in the open, in the sun, or where only a part of the day gets in.
shader_type spatial;
#ifdef LOOSE
render_mode cull_disabled;
#else
render_mode cull_disabled, ambient_light_disabled;   // lit like the rooms, see interior.gdshader
#endif

#include "res://shaders/skins.gdshaderinc"
#include "res://shaders/weed_skins.gdshaderinc"
#include "res://shaders/texel.gdshaderinc"

uniform sampler2DArray skin_color : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray weed_color : filter_linear_mipmap_anisotropic, repeat_enable;

#ifdef CELLAR
#include "res://shaders/cellar.gdshaderinc"

varying vec3 v_place;
#endif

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
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

#ifdef LOOSE
instance uniform float lit : hint_range(0.0, 1.0) = 1.0;        // how much of the day there is
#define SUN_PART (lit > 0.95 ? 1.0 : 0.0)
#endif
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 k = vec2(1.0, -1.0) / v_skin.xy;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	// (VERTEX is where this spot is seen from the camera, in meters.)
	vec2 tx = at_most_48(dx, dFdx(VERTEX)) * k;
	vec2 ty = at_most_48(dy, dFdy(VERTEX)) * k;
	vec3 c;
	if (v_layer >= WEED_SHEET) {
		c = textureGrad(weed_color, vec3(UV * k, float(v_layer - WEED_SHEET)), tx, ty).rgb * COLOR.g;
	} else {
		// Its alpha is how much the tint applies.
		vec4 tex = textureGrad(skin_color, vec3(UV * k, float(v_layer)), tx, ty);
		c = mix(tex.rgb, COLOR.rgb * tex.rgb * 2.0, tex.a);
	}
	vec3 n = normalize(wnrm) * (FRONT_FACING ? 1.0 : -1.0);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9);
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = albedo;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// The room light of interior.gdshader. Insides (back faces) are in the dark.
	float base = n.y > 0.0 ? mix(0.76, 1.0, n.y) : mix(0.76, 0.42, -n.y);
	if (!FRONT_FACING) base *= 0.55;
	float shape = 1.0 + 0.22 * dot(n, vec3(0.848, 0.0, 0.530));      // sides are told apart by their light
	vec3 light = vec3(1.0, 0.93, 0.82) * base * shape;
#ifdef CELLAR
	light = cellar_light(v_place, n) * (FRONT_FACING ? 1.0 : 0.55);
#endif
#ifdef LOOSE
	EMISSION = vec3(0.0);
	AO = lit;
	AO_LIGHT_AFFECT = 0.0;
#else
	EMISSION = albedo * light;
#endif
#ifdef LOOSE
	if (v_layer == 189) ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.5;      // (by day, too, a flame is orange and a glow stick green)
#endif
	if (v_layer == 189) EMISSION = pow(COLOR.rgb, vec3(2.2)) * vec3(1.0, 0.98, 0.93);            // a lamp (AM_LAMP)
	else if (v_layer == 185 || v_layer == 187 || v_layer == 208 || v_layer == 234 || v_layer == 271 || v_layer == TS_KIOSK || v_layer == TS_TILL || v_layer == BQ_KIOSK || v_layer == BQ_TILL) EMISSION = albedo;     // screens (AM_TV, AM_TILL, WJ_TILL, SB_TILL, CB_TILL, TS_KIOSK, TS_TILL, BQ_KIOSK, BQ_TILL)
	else if (v_layer == 211) EMISSION = albedo * 0.8;                // fish tanks (WJ_FISH)
	else if (v_layer == 229 || v_layer == 231 || v_layer == 278 || v_layer == 282 || v_layer == TS_TACOS || v_layer == BQ_BURGERS || v_layer == BQ_GLASS) EMISSION = albedo * 0.6;      // slush and warm food (SB_SLUSH, SB_HOTCASE, CB_BURGERS, CB_POTATO, TS_TACOS, BQ_BURGERS), stained glass
	else if (v_layer >= HP_VITALS && v_layer <= HP_GLASS) EMISSION = albedo;                       // monitors, X-rays, the chapel's window
	else if (v_layer >= SC_SLIDE && v_layer <= SC_SCREENS) EMISSION = albedo;                      // smart boards, score boards, computers in schools
	else if (v_layer >= FD_TURNOUT && v_layer <= FD_SCOPE) EMISSION = albedo;                    // the call board and the heat camera of fire stations
	else if (v_layer >= AP_DEPART && v_layer <= AP_PANEL) EMISSION = albedo;                      // departures, radar, X-ray and cockpits at airports
	else if (v_layer >= PD_CCTV && v_layer <= PD_SIM) EMISSION = albedo;                         // cameras, maps, the board of the cell doors
	EMISSION = mix(EMISSION, albedo, v_glow);
	ROUGHNESS = v_skin.z;
	SPECULAR = 0.04;
}
