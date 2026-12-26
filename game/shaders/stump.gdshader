// Where a limb was cut: bone in the middle, meat around it.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

#define SHINE 0.45
#define WRAP
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 d = UV - vec2(0.5);
	float a = atan(d.y, d.x);
	float r = length(d) * 2.0 * (1.0 + 0.07 * sin(a * 5.0) + 0.05 * sin(a * 11.0 + 2.0));
	vec3 meat = mix(vec3(0.34, 0.025, 0.025), vec3(0.16, 0.008, 0.010), smoothstep(-0.3, 0.6, sin(a * 7.0 + r * 9.0)));
	vec3 bone = mix(vec3(0.30, 0.05, 0.04), vec3(0.72, 0.66, 0.52), smoothstep(0.10, 0.20, r));
	ALBEDO = mix(bone, meat, smoothstep(0.32, 0.38, r));
	ROUGHNESS = 0.35;
	SPECULAR = 0.45;
}
