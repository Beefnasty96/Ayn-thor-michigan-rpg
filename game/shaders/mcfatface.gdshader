// The outside of McFatface, All-Mart, Weijer, Speedball, Clown Bitch, Taco Shell, Burger Queen, the mechanics and the weed shops (McFatExterior and what extends it): the
// furniture's textures in the sun, and signs that glow. COLOR.rgb = tint (sRGB), COLOR.a = texture (skins.gdshaderinc),
// or 1 for the weed shops' own sheet, see furniture.gdshader.
// ONE_SIDED (see WorldAssets.camp_material): faces show only from the front, for what is on campgrounds.
// CAVE: the same for what is in caves, UV2.x = how much daylight gets there (cave_light.gdshaderinc).
// CAMP_ROOM: the same for the inside of campers, tents and cabins, lit like the rooms of houses and not by the sun.
shader_type spatial;
#if defined(CAMP_ROOM) || defined(CAVE)
render_mode cull_back, ambient_light_disabled;
#elif defined(ONE_SIDED)
render_mode cull_back;
#else
render_mode cull_disabled;
#endif

#include "res://shaders/skins.gdshaderinc"
#include "res://shaders/weed_skins.gdshaderinc"
#include "res://shaders/texel.gdshaderinc"

uniform sampler2DArray skin_color : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray weed_color : filter_linear_mipmap_anisotropic, repeat_enable;

varying flat int v_layer;
varying flat vec3 v_skin;
varying flat float v_glow;
#ifdef CAMP_ROOM
varying vec3 v_way;                 // which way the surface faces in the world
#endif
#ifdef CAVE
#include "res://shaders/cave_light.gdshaderinc"
varying vec3 v_place;
varying vec3 v_face;
#endif

void vertex() {
#ifdef CAVE
	v_place = VERTEX;
	v_face = NORMAL;
#endif
#ifdef CAMP_ROOM
	v_way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
#endif
	v_layer = layer_of(COLOR);
	if (COLOR.a > 0.998) {
		v_layer = WEED_SHEET + min(int(COLOR.r * 255.0 + 0.5), WEED.length() - 1);
		v_skin = vec3(1.0, 1.0, WEED[v_layer - WEED_SHEET].z);
		v_glow = WEED[v_layer - WEED_SHEET].x;
	} else {
		v_skin = SKIN[v_layer];
		// The logo, the name, the menus and the letter boards have lamps inside.
		v_glow = (v_layer >= 102 && v_layer <= 112) || v_layer == 189 || (v_layer >= 256 && v_layer <= 265) || (v_layer >= TS_FACE && v_layer <= TS_BOARD) || (v_layer >= BQ_FACE && v_layer <= BQ_GLASS) || (v_layer >= VV_NAME_A && v_layer <= FS_OUT) || (v_layer >= HP_VITALS && v_layer <= HP_GLASS) || (v_layer >= PD_CCTV && v_layer <= PD_SIM) ? 0.42 : ((v_layer >= 127 && v_layer <= 131) || (v_layer >= 190 && v_layer <= 194) || (v_layer >= 216 && v_layer <= 220) ? 0.12 : 0.0);
	}
}

#define SHINE 0.3
#ifdef CAMP_ROOM
#define NO_SUN
#endif
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 k = vec2(1.0, -1.0) / v_skin.xy;
	vec2 dx = at_most_48(dFdx(UV), dFdx(VERTEX)) * k;
	vec2 dy = at_most_48(dFdy(UV), dFdy(VERTEX)) * k;
	vec3 c;
	if (v_layer >= WEED_SHEET) {
		c = textureGrad(weed_color, vec3(UV * k, float(v_layer - WEED_SHEET)), dx, dy).rgb * COLOR.g;
	} else {
		vec3 tex = textureGrad(skin_color, vec3(UV * k, float(v_layer)), dx, dy).rgb;
		c = v_glow > 0.0 || v_layer >= 113 ? tex : clamp(COLOR.rgb * tex * 2.0, 0.0, 1.0);
	}
	c = pow(c, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * v_glow;
#ifdef CAMP_ROOM
	// The room light of furniture.gdshader.
	vec3 n = normalize(v_way);
	float base = n.y > 0.0 ? mix(0.76, 1.0, n.y) : mix(0.76, 0.42, -n.y);
	EMISSION += c * vec3(1.0, 0.93, 0.82) * base * (1.0 + 0.16 * dot(n, normalize(vec3(0.8, 0.0, 0.5))));
#endif
#ifdef CAVE
	EMISSION += c * cave_light(v_place, normalize(v_face), UV2.x);
#endif
	ROUGHNESS = clamp(v_skin.z + 0.15, 0.3, 1.0);
	SPECULAR = 0.3;
#ifdef ROOFED
	// In a barn: little of the sky gets in, and what does has been thrown back by straw and wood.
	AO = 0.40;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION += c * vec3(0.060, 0.042, 0.020);
#endif
}
