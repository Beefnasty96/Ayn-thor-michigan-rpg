// Building interiors. COLOR.rgb = surface colour (sRGB). COLOR.a = pattern:
//   walls with UV.x >= 0 (inside of the outer walls): facade style, windows drawn as daylight
//   (0.33 house windows, 0.66 brick-building windows, 1.0 window grid, 0 none);
//   floors (UV.x < 0, facing up): 0.1 wood planks, 0.2 tiles, else plain.
shader_type spatial;
render_mode cull_back;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float win_mask(vec2 uv, float spacing_x, float spacing_y, float w0, float w1, float h0, float h1) {
	float fx = fract(uv.x / spacing_x);
	float fy = fract(uv.y / spacing_y);
	return step(w0, fx) * step(fx, w1) * step(h0, fy) * step(fy, h1) * step(0.8, uv.y);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float style = COLOR.a;
	float win = 0.0;
	float trim = 0.0;
	// 0.43 / 0.76 / 0.9: same facades without windows (the wall a door is cut into).
	float has_win = 1.0 - step(0.4, style) * (1.0 - step(0.5, style))
		- step(0.72, style) * (1.0 - step(0.8, style))
		- step(0.8, style) * (1.0 - step(0.95, style));
	if (UV.x >= 0.0) {
		// Same window positions as the outside facade (building.gdshader), seen from inside.
		if (style > 0.2 && style < 0.5) {
			win = win_mask(UV, 4.5, 2.9, 0.38, 0.62, 0.30, 0.75);
			trim = win_mask(UV, 4.5, 2.9, 0.35, 0.65, 0.26, 0.79) * (1.0 - win);
		} else if (style > 0.5 && style < 0.8) {
			win = win_mask(UV, 3.4, 3.2, 0.28, 0.72, 0.30, 0.78);
			trim = win_mask(UV, 3.4, 3.2, 0.26, 0.74, 0.28, 0.80) * (1.0 - win);
			if (style < 0.6 && UV.y < 3.3) {
				float fx = fract(UV.x / 3.0);
				win = step(0.55, UV.y) * step(UV.y, 2.85) * step(0.03, fx) * step(fx, 0.97);
				trim = (1.0 - win) * step(0.45, UV.y) * step(UV.y, 2.95);
			}
		} else if (style > 0.8) {
			win = win_mask(UV, 3.2, 3.1, 0.28, 0.72, 0.32, 0.78);
			trim = win_mask(UV, 3.2, 3.1, 0.26, 0.74, 0.30, 0.80) * (1.0 - win);
		}
		win *= has_win;
		trim *= has_win;
		c = mix(c, vec3(0.95), trim);
	} else if (wnrm.y > 0.5) {
		if (style > 0.05 && style < 0.15) {
			float row = floor(wpos.z / 0.16);
			float board = floor((wpos.x + row * 0.37) / 1.3);
			float r = fract(sin(row * 12.9898 + board * 78.233) * 43758.5453);
			c *= 0.84 + 0.3 * r;
			c *= 1.0 - 0.3 * (1.0 - step(0.03, fract(wpos.z / 0.16)));
		} else if (style > 0.15 && style < 0.25) {
			vec2 f = fract(wpos.xz / 0.5);
			c = mix(c, c * 0.65, 1.0 - step(0.025, min(f.x, f.y)));
		}
	}
	vec3 albedo = pow(c, vec3(2.2)) * (1.0 - win);
	ALBEDO = albedo;
	// Indoors there is no sky light, only the (blue) ambient of the scene: add a warm
	// "room light" so insides read as lit rooms, darker towards the floor like real rooms.
	float h = clamp(fract(wpos.y / 3.2 + 0.02), 0.0, 1.0);
	EMISSION = albedo * vec3(1.0, 0.93, 0.82) * ((wnrm.y > 0.5 ? 1.0 : 0.6) + 0.25 * h) + win * vec3(0.55, 0.68, 0.86);
	ROUGHNESS = mix(0.95, 0.1, win);
	// Little specular: indoors there is no sky to reflect (it made floors look blue).
	SPECULAR = mix(0.04, 0.5, win);
}
