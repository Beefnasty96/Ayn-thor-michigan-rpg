// Garden plants, wild plants, crops and hedges, made of cards with pictures (game/scripts/plant_kit.gd), lit like the trees.
//   (nothing)  what people have planted: in the shadow of houses and trees
//   WILD       what grows around the player (GroundCover): no shadows, and it grows in one by one
//   HEDGE      a panel of a hedge (FenceKit), stretched to INSTANCE_CUSTOM = (length, height, from the start, 1 at the end)
// COLOR.rgb = the colour of what is grey in the picture, .a = how much of the colour of the single plant it takes.
// UV2.x = picture + meters it moves in the wind, UV2.y = 2 * (choices + 16 * pictures from one choice to the next) + how light
// it is there. INSTANCE_CUSTOM = the plant's colour, and which of the choices it is (0 to 1).
shader_type spatial;
#ifdef WILD
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled, fog_disabled;
#endif
#include "res://shaders/tree_light.gdshaderinc"

uniform sampler2DArray plants : filter_linear_mipmap, repeat_disable;
#ifdef WILD
uniform float fade_end = 34.0;
#endif

varying vec3 pic;               // UV and picture
varying vec3 tint_;
varying vec3 sky_;
varying vec3 sun_;
varying vec2 look_;             // what is thinner than this is a gap; how light things with a colour of their own are

void vertex() {
	int code = int(UV2.y * 0.5);
	float shade = UV2.y - 2.0 * float(code);
	float sway = fract(UV2.x);
	float layer = floor(UV2.x);
	vec3 root = MODEL_MATRIX[3].xyz;
#ifdef HEDGE
	// Twigs keep their size: CUSTOM0 = meters off the stretched place, and 1 for what is only at the end of a hedge.
	vec2 size = INSTANCE_CUSTOM.xy;
	VERTEX.xy += CUSTOM0.xy / size;
	if (CUSTOM0.z > 0.5 && INSTANCE_CUSTOM.w < 0.5) VERTEX = vec3(0.0);
	vec3 own = COLOR.rgb;
	float chance = fract(root.x * 0.37 + root.z * 0.71);
#else
	vec3 own = mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a) * COLOR.rgb;
	float chance = min(INSTANCE_CUSTOM.w, 0.999);
#endif
	layer += floor(chance * float(code & 15)) * float(code >> 4);
#ifdef WILD
	float d = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float when = fract(sin(dot(floor(root.xz * 8.0) / 8.0, vec2(12.9898, 78.233))) * 437.5);
	VERTEX *= 1.0 - smoothstep(fade_end * (0.45 + 0.45 * when), fade_end * (0.6 + 0.4 * when), d);
#else
	float when = fract(root.x * 0.31 + root.z * 0.47);
#endif
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view = at - CAMERA_POSITION_WORLD;
	float far = length(view);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sky_ = tree_sky(n, shade);
	sun_ = tree_sun(n, shade, view / max(far, 0.01));
#ifdef WILD
	sun_ += sky_;
#else
	// In the shadow of houses it is darker than the trees' light has it.
	sun_ += 0.38 * sky_;
	sky_ *= 0.62;
#endif
	tint_ = own;
	pic = vec3(UV, layer);
	// Coarser mipmaps are thinner: the limit goes down with them.
	look_ = vec2(mix(0.45, 0.22, clamp(far / 30.0, 0.0, 1.0)), 0.90 + 0.22 * when);
	float t = TIME * 1.7 + root.x * 0.16 + root.z * 0.21;
	float gust = 0.55 + 0.45 * sin(t * 0.37);
#ifdef HEDGE
	VERTEX += vec3(sin(t + at.x * 7.0) / size.x, 0.0, cos(t * 0.83 + at.z * 9.0)) * sway * 0.25 * gust;
#else
	VERTEX.xz += vec2(sin(t + when * 9.0) + 0.6, cos(t * 0.83 + when * 14.0)) * sway * 0.30 * gust;
#endif
}

#ifndef WILD
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += sun_ * ATTENUATION;
	} else {
		DIFFUSE_LIGHT += (0.35 + 0.65 * max(0.0, dot(NORMAL, LIGHT))) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
#endif

void fragment() {
	vec4 c = texture(plants, pic);
	if (c.a < look_.x) discard;
	// Grey takes the colour of the plant.
	float top = max(c.r, max(c.g, c.b));
	float grey = 1.0 - smoothstep(0.13, 0.26, (top - min(c.r, min(c.g, c.b))) / max(top, 0.01));
	vec3 rgb = c.rgb * mix(vec3(look_.y), tint_ * 1.70, grey);
	rgb = pow(clamp(rgb, 0.0, 1.0), vec3(2.2));
#ifdef WILD
	ALBEDO = rgb * sun_;
#else
	ALBEDO = rgb;
	EMISSION = rgb * sky_;
#endif
}
