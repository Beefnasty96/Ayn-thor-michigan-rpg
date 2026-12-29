// The walls and floors of caves (scripts/cave_kit.gd). COLOR.rgb = the stone, COLOR.a = how much daylight gets there, UV.x = how wet it is,
// UV.y = 1 on the floor. The sun doesn't shine on them (render layer 2): only what comes in through the mouth, what glows, and lamps.
shader_type spatial;
render_mode cull_back, ambient_light_disabled;
#include "res://shaders/ground_tex.gdshaderinc"
#include "res://shaders/cave_light.gdshaderinc"

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying vec3 way;

#define SHINE 0.35
#include "res://shaders/sunlight.gdshaderinc"

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	// (As in boulder.gdshader: every face takes the texture from the side it looks to most.)
	vec3 a = abs(way);
	vec2 p = a.y > max(a.x, a.z) * 0.9 ? at.xz : a.x > a.z ? at.zy : at.xy;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float n = textureGrad(detail_noise, p / 5.0, dx / 5.0, dy / 5.0).r;
	vec3 c = ground_at(G_ROCK, p, dx, dy) / L_ROCK;
	c = COLOR.rgb * mix(vec3(dot(c, vec3(0.333))), c, 0.3);
	// Bands in the stone, and streaks where water runs down.
	c *= 0.93 + 0.09 * sin(at.y * 5.0 + n * 5.0 + sin(at.x * 0.4) * 1.5);
	if (UV.y > 0.5) {
		// Bare rock here and there, else dirt with gravel in it, of the color of the stone.
		float m = textureGrad(detail_noise, p / 13.0 + 0.37, dx / 13.0, dy / 13.0).r;
		vec3 soil = mix(ground_at(G_DIRT, p, dx, dy) * 0.80, ground_at(G_GRAVEL, p, dx, dy) * 0.80, smoothstep(0.42, 0.56, n));
		soil = mix(soil, vec3(dot(soil, vec3(0.333))) * COLOR.rgb * 1.6, 0.45);
		c = mix(c * 0.85, soil, smoothstep(0.36, 0.52, m));
	}
	c *= mix(1.0, 0.55, UV.x);
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = albedo;
	EMISSION = albedo * cave_light(at, way, COLOR.a);
	ROUGHNESS = mix(0.72, 0.25, UV.x);
	SPECULAR = 0.35;
}
