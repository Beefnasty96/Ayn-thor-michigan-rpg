// Grass, ferns, reeds, crops and stones near the player (game/scripts/ground_cover.gd).
// COLOR.a of the mesh = how far this vertex sways in the wind.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform float fade_end = 34.0;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	// Plants grow in one by one instead of popping up.
	float own = fract(sin(dot(floor(root.xz * 8.0) / 8.0, vec2(12.9898, 78.233))) * 437.5);
	float size = 1.0 - smoothstep(fade_end * (0.45 + 0.45 * own), fade_end * (0.6 + 0.4 * own), d);
	VERTEX *= size;
	float gust = textureLod(detail_noise, root.xz / 40.0 + TIME * vec2(0.035, 0.02), 0.0).r;
	float sway = (gust - 0.35) * 0.9 + 0.12 * sin(TIME * 2.3 + own * 6.28);
	VERTEX.xz += vec2(0.8, 0.5) * sway * COLOR.a * 0.35 * size;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	// Light plants like the ground they stand on, whichever way a blade faces.
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
