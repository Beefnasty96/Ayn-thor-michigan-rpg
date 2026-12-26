// Trunks and limbs of trees near the player. COLOR = the tint of the bark / 2, UV2.x = which bark.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2DArray bark : source_color, filter_linear_mipmap, repeat_enable;

const vec3 BARK_SHADE = vec3(0.27, 0.27, 0.23);

varying vec3 pic;

void vertex() {
	pic = vec3(UV, UV2.x);
}

void fragment() {
	ALBEDO = texture(bark, pic).rgb * COLOR.rgb * 2.0;
	// What comes from the sky and from the leaves around, instead of looking up the open sky.
	EMISSION = ALBEDO * BARK_SHADE;
	ROUGHNESS = 1.0;
}

// Plain and safe to look at against the sun, where the way to the eye and to the light cancel out.
void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
