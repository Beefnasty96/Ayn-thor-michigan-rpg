// The pool in a cave (scripts/cave_kit.gd): still, black and clear, with a ring where a drop has fallen. UV.x = 0 in the middle, 1 at its rim.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
#include "res://shaders/cave_light.gdshaderinc"

uniform float day = 0.0;
varying vec3 at;

#define SHINE 0.6
#include "res://shaders/sunlight.gdshaderinc"

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float t = TIME * 0.45 + float(i) * 0.53;
		float n = floor(t) + float(i) * 31.0;
		vec2 drop = at.xz - (floor(at.xz / 3.0) + fract(sin(vec2(n * 12.99, n * 78.23)) * 43758.5)) * 3.0;
		float r = length(drop);
		float wave = r - fract(t) * 1.6;
		slope += drop / max(r, 0.05) * sin(wave * 26.0) * exp(-wave * wave * 40.0) * (1.0 - fract(t)) * 0.22;
	}
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	ALBEDO = vec3(0.010, 0.026, 0.028);
	EMISSION = vec3(0.05, 0.10, 0.11) * cave_light(at, n, day);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	ALPHA = mix(0.88, 0.45, smoothstep(0.55, 0.95, UV.x));
}
