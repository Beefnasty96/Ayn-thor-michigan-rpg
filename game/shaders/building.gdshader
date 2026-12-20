// Buildings. COLOR.rgb = wall/roof colour, COLOR.a = 1 if the wall gets windows.
// Walls: UV.x = meters along the facade, UV.y = meters above the ground. Roofs: UV = -1.
shader_type spatial;
render_mode cull_back;

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.9;
	if (UV.x >= 0.0 && COLOR.a > 0.5) {
		float fx = fract(UV.x / 3.2);
		float fy = fract(UV.y / 3.1);
		float win = step(0.28, fx) * step(fx, 0.72) * step(0.32, fy) * step(fy, 0.78) * step(0.8, UV.y);
		c = mix(c, vec3(0.10, 0.12, 0.15), win);
		rough = mix(rough, 0.15, win);
		// Thin trim line at each floor.
		c *= 1.0 - 0.15 * (1.0 - step(0.06, fract(UV.y / 3.1)));
	}
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = rough;
	SPECULAR = mix(0.15, 0.5, 1.0 - rough);
}
