// People and zombies: the painted texture, lit softly. Also draws both sides, for hair.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

uniform sampler2D skin : source_color, filter_linear_mipmap;

void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
