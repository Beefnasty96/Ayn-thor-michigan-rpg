// A ring that spreads on the water (Ripples). INSTANCE_CUSTOM = (when it began, how long it lasts, its size at first, how
// fast it grows), COLOR = (current east, south, -, how strong).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/boat_hole.gdshaderinc"

global uniform float daylight;
uniform float now = 0.0;

varying float age;
varying float strong;
varying vec2 world_pos;

void vertex() {
	float t = now - INSTANCE_CUSTOM.x;
	age = t / INSTANCE_CUSTOM.y;
	strong = COLOR.a * (1.0 - age) * (1.0 - age);
	if (age < 0.0 || age > 1.0) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX.xz *= INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.w * t * (1.0 - 0.25 * age);
		VERTEX.xz += (COLOR.rg - 0.5) * 8.0 * t;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// A little nearer, so that the water does not show through it from afar.
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz *= 1.0 - min(0.004 + length(view.xyz) * 0.0004, 0.02);
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	if (boats > 0 && in_boat(world_pos)) discard;
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.62, 0.86, r) * (1.0 - smoothstep(0.88, 1.0, r));
	ring += 0.45 * smoothstep(0.25, 0.42, r) * (1.0 - smoothstep(0.42, 0.60, r));
	ring += 0.5 * (1.0 - smoothstep(0.0, 0.5, r)) * (1.0 - smoothstep(0.0, 0.35, age));
	ALBEDO = vec3(0.60, 0.68, 0.72) * daylight;
	ALPHA = clamp(ring * strong, 0.0, 1.0) * 0.75;
}
