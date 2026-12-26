// The waves a boat leaves behind (Wake): ribbons just above the water. UV = (across, meters along), COLOR.a = how strong,
// COLOR.r = 1 for the churned water behind the stern.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/boat_hole.gdshaderinc"

global uniform float daylight;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz *= 1.0 - min(0.004 + length(view.xyz) * 0.0004, 0.02);
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	if (boats > 0 && in_boat(world_pos)) discard;
	float x = UV.x;
	float n = texture(detail_noise, vec2(UV.y * 0.31, x * 0.23)).r;
	float m = texture(detail_noise, vec2(UV.y * 0.09, x * 0.6 + 0.4)).r;
	float light_, dark;
	if (COLOR.r > 0.5) {
		float edge = smoothstep(0.0, 0.3, x) * smoothstep(1.0, 0.7, x);
		light_ = edge * smoothstep(0.35, 0.8, n * 0.6 + m * 0.5) * 0.75;
		dark = edge * 0.12;
	} else {
		// Two crests, each with a trough on its inner side.
		float w = x + (n - 0.5) * 0.10;
		light_ = smoothstep(0.62, 0.78, w) * smoothstep(0.96, 0.80, w) + 0.5 * smoothstep(0.20, 0.32, w) * smoothstep(0.48, 0.34, w);
		light_ *= 0.55 + 0.7 * m;
		dark = 0.5 * smoothstep(0.42, 0.54, w) * smoothstep(0.70, 0.58, w) + 0.25 * smoothstep(0.0, 0.1, w) * smoothstep(0.24, 0.12, w);
	}
	float a = clamp(light_ + dark, 0.0, 1.0);
	ALBEDO = mix(vec3(0.03, 0.12, 0.17), vec3(0.66, 0.74, 0.78), light_ / max(light_ + dark, 0.001)) * daylight;
	ALPHA = a * COLOR.a * 0.8;
}
