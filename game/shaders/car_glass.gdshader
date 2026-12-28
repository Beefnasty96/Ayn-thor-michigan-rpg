// The windows of cars near by: dark and matte from outside, almost clear from inside. Same instance data as car.gdshader.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying flat vec4 v_state;    // dust, blood, dented
varying vec3 v_at;

#include "res://shaders/sunlight.gdshaderinc"

void vertex() {
	int part = int(UV2.x + 0.5);
	int bits = part <= 10 ? int(INSTANCE_CUSTOM.x + 0.5) : int(INSTANCE_CUSTOM.y + 0.5);
	int more = int(INSTANCE_CUSTOM.z + 0.5);
	int d = int(INSTANCE_CUSTOM.w + 0.5);
	v_at = VERTEX;
	float hit = part == 7 ? float(d % 5) : part == 8 ? float((d / 5) % 5) : UV2.y;
	v_state = vec4(COLOR.a, float((more / 16) % 16) / 15.0, hit * 0.25, 0.0);
	if (part > 0 && ((bits >> ((part - 1) % 10)) & 1) == 1) {
		VERTEX = vec3(0.0, 0.5, 0.0);
	}
}

void fragment() {
	vec2 p = abs(NORMAL.x) > 0.7 ? v_at.zy : v_at.xy;
	float big = texture(detail_noise, p / 1.3).r;
	float small = texture(detail_noise, p / 0.31).r;
	float dust = v_state.x * (0.25 + 0.6 * big);
	// Cracks: thin lines where two kinds of noise cross.
	float line = 1.0 - smoothstep(0.0, 0.018, abs(big * 0.65 + small * 0.35 - 0.5));
	line *= step(0.2, v_state.z) * (0.35 + v_state.z);
	float blood = v_state.y * smoothstep(0.6, -1.4, v_at.z);
	float red = smoothstep(0.80 - blood * 0.4, 0.84 - blood * 0.4, small) * step(0.02, blood);
	vec3 c = mix(vec3(0.018, 0.026, 0.032), vec3(0.16, 0.135, 0.10), dust);
	c = mix(c, vec3(0.42), line);
	ALBEDO = mix(c, vec3(0.07, 0.005, 0.004), red);
	float clear = FRONT_FACING ? 0.60 : 0.07;
	ALPHA = clamp(clear + dust * 0.45 + line * 0.5 + red * 0.7, 0.0, 0.94);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
