// What one sees through in a fence panel (FenceKit): chain link, the bars of an iron fence, farm wire.
// Every pixel gets the share of it that is wire, so it neither flickers nor vanishes far away.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform int pattern = 0;

varying vec2 pos;
varying flat vec3 v_tint;
varying flat float v_high;

void vertex() {
	vec2 size = INSTANCE_CUSTOM.xy;
	VERTEX.xy += UV2 / size;
	pos = VERTEX.xy * size;
	pos.x += INSTANCE_CUSTOM.z;
	v_high = size.y;
	v_tint = COLOR.rgb;
}

float whole(float t, float duty) {
	return floor(t) * duty + min(fract(t), duty);
}

// How much of x +- w / 2 lies on lines of half width r at every multiple of `step_`.
float lines(float x, float step_, float r, float w) {
	float duty = 2.0 * r / step_;
	return (whole((x + w * 0.5 + r) / step_, duty) - whole((x - w * 0.5 + r) / step_, duty)) * step_ / w;
}

#define SHINE 0.4
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 w = max(fwidth(pos), vec2(1e-4));
	float a;
	vec3 n = NORMAL;
	if (pattern == 0) {
		// Diamonds of 5.7 cm.
		float d0 = pos.x + pos.y;
		float d1 = pos.x - pos.y;
		float s = 0.0806;
		float l0 = lines(d0, s, 0.0036, max(fwidth(d0), 1e-4));
		float l1 = lines(d1, s, 0.0036, max(fwidth(d1), 1e-4));
		a = 1.0 - (1.0 - l0) * (1.0 - l1);
	} else if (pattern == 1) {
		float r = 0.0085 * smoothstep(v_high, v_high - 0.05, pos.y);
		a = lines(pos.x, 0.115, max(r, 1e-4), w.x);
	} else {
		float r = 0.0016;
		float up = lines(pos.x, 0.16, r, w.x) * step(pos.y, v_high * 0.86);
		float along = lines(pos.y, v_high * 0.86 / 6.0, r, w.y) * step(pos.y, v_high * 0.89);
		float barbed = lines(pos.y - v_high * 0.98, 10.0, 0.0035, w.y);
		a = 1.0 - (1.0 - up) * (1.0 - along) * (1.0 - barbed);
	}
	ALBEDO = pow(v_tint, vec3(2.2)) * 0.9;
	ALPHA = clamp(a, 0.0, 1.0);
	// Round wires catch the light from above whichever way the fence runs.
	NORMAL = normalize(n + 0.6 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
}
