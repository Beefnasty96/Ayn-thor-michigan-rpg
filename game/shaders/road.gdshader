// Road ribbons. COLOR.rgb = surface, COLOR.a = 0.5 centre line, 1.0 railway.
// UV.x = meters from centre line, UV.y = meters along the road.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 c = COLOR.rgb;
	float grit = texture(detail_noise, UV * vec2(0.5, 0.05)).r;
	c *= 0.85 + 0.3 * grit;
	if (COLOR.a > 0.25 && COLOR.a < 0.75) {
		// Dashed yellow centre line, solid white edge lines.
		float dash = step(0.45, fract(UV.y / 12.0));
		float centre = (1.0 - step(0.12, abs(UV.x))) * dash;
		c = mix(c, vec3(0.85, 0.68, 0.18), centre);
	}
	if (COLOR.a > 0.75) {
		// Two steel rails on gravel with sleepers.
		float rail = 1.0 - step(0.06, abs(abs(UV.x) - 0.72));
		float sleeper = step(0.6, fract(UV.y / 0.65)) * (1.0 - step(1.25, abs(UV.x)));
		c = mix(c, vec3(0.22, 0.16, 0.11), sleeper);
		c = mix(c, vec3(0.55, 0.55, 0.58), rail);
	}
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
