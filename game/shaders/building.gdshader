// Buildings. COLOR.rgb = wall/roof colour. COLOR.a = facade style:
//   0 plain, 0.33 lap siding with house windows, 0.66 brick with windows, 1.0 window grid,
//   0.56 brick with shop windows at street level; 0.43 / 0.76 / 0.9 = 0.33 / 0.66 / 1.0 without windows.
// Walls: UV.x = meters along the facade, UV.y = meters above the ground. Roofs: UV = -1.
shader_type spatial;
render_mode cull_back;

float win_mask(vec2 uv, float spacing_x, float spacing_y, float w0, float w1, float h0, float h1) {
	float fx = fract(uv.x / spacing_x);
	float fy = fract(uv.y / spacing_y);
	return step(w0, fx) * step(fx, w1) * step(h0, fy) * step(fy, h1) * step(0.8, uv.y);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.9;
	float style = COLOR.a;
	// Fade fine patterns out with distance so they don't shimmer (no mipmaps for procedural detail).
	float detail = 1.0 - smoothstep(0.02, 0.06, fwidth(UV.y));
	// 0.43 / 0.76 / 0.9: same facades without windows (the wall a door is cut into).
	float has_win = 1.0 - step(0.4, style) * (1.0 - step(0.5, style))
		- step(0.72, style) * (1.0 - step(0.8, style))
		- step(0.8, style) * (1.0 - step(0.95, style));
	if (UV.x >= 0.0) {
		float win = 0.0;
		float shop_glass = 0.0;
		if (style > 0.2 && style < 0.5) {
			// Horizontal lap siding: a thin shadow line every 20 cm.
			c *= 1.0 - 0.10 * detail * smoothstep(0.75, 1.0, fract(UV.y / 0.2));
			win = win_mask(UV, 4.5, 2.9, 0.38, 0.62, 0.30, 0.75);
			// White window trim.
			float trim = win_mask(UV, 4.5, 2.9, 0.35, 0.65, 0.26, 0.79) * (1.0 - win) * has_win;
			c = mix(c, vec3(0.92), trim);
		} else if (style > 0.5 && style < 0.8) {
			// Running-bond brick.
			float row = floor(UV.y / 0.075);
			float bx = fract((UV.x + mod(row, 2.0) * 0.11) / 0.22);
			float by = fract(UV.y / 0.075);
			float mortar = max(1.0 - step(0.06, bx), 1.0 - step(0.12, by));
			c = mix(c * (0.9 + 0.2 * fract(sin(row * 12.9898 + floor((UV.x + mod(row, 2.0) * 0.11) / 0.22) * 78.233) * 43758.5453)), vec3(0.70, 0.68, 0.64), mortar * 0.7 * detail);
			win = win_mask(UV, 3.4, 3.2, 0.28, 0.72, 0.30, 0.78);
			if (style < 0.6) {
				// Storefront: shop windows along the street, thin mullions every 3 m.
				float fx = fract(UV.x / 3.0);
				float shop = step(0.55, UV.y) * step(UV.y, 2.85) * step(0.03, fx) * step(fx, 0.97);
				win = UV.y < 3.3 ? shop : win;
				shop_glass = UV.y < 3.3 ? shop : 0.0;
			}
		} else if (style > 0.8) {
			win = win_mask(UV, 3.2, 3.1, 0.28, 0.72, 0.32, 0.78);
			c *= 1.0 - 0.15 * (1.0 - step(0.06, fract(UV.y / 3.1)));
		}
		win *= has_win;
		// Shop glass: lighter, with a sky reflection fading down to the lit shop inside.
		vec3 glass = mix(vec3(0.10, 0.12, 0.15),
			mix(vec3(0.42, 0.40, 0.34), vec3(0.45, 0.55, 0.64), smoothstep(0.6, 2.8, UV.y)), shop_glass * has_win);
		c = mix(c, glass, win);
		rough = mix(rough, 0.15, win);
	}
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = rough;
	SPECULAR = mix(0.15, 0.5, 1.0 - rough);
}
