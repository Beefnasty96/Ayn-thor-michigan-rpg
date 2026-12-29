// The boulders in the wild (Wilds). COLOR.rgb = the stone, COLOR.a = how much moss grows on it, UV.x = darker towards the ground.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://shaders/ground_tex.gdshaderinc"

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	// Each face takes the texture from the side it looks to most: they are flat, so there is no seam within one.
	vec3 a = abs(way);
	vec2 p = a.y > max(a.x, a.z) * 0.9 ? at.xz : a.x > a.z ? at.zy : at.xy;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float n = textureGrad(detail_noise, p / 5.0, dx / 5.0, dy / 5.0).r;
	float moss = COLOR.a * smoothstep(-0.25, 0.85, way.y) + (n - 0.5) * 0.9;
	vec3 c;
	if (moss > 0.46) {
		c = ground_at(G_MOSS, p, dx, dy) * 0.92;
	} else {
		c = ground_at(G_ROCK, p, dx, dy) / L_ROCK;
		c = COLOR.rgb * mix(vec3(dot(c, vec3(0.333))), c, 0.3);
	}
	ALBEDO = pow(clamp(c * UV.x, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 1.0;
}
