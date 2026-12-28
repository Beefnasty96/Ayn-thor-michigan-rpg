// Vehicles (MeshKit.matte()): dull paint without any shine or reflection. COLOR = the paint, sRGB.
// They don't take the shadows of the sun: its map is about 5 cm coarse, and on something that moves across it the shadows of
// bars and wheels crawl and flicker. Vehicle._find_sun() looks whether the whole of it is in the sun instead.
shader_type spatial;
render_mode shadows_disabled, specular_disabled;

instance uniform float sunlit : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sunlit : 1.0) * LIGHT_COLOR / PI;
}
