// Building interiors. COLOR.rgb = surface colour (sRGB). COLOR.a = pattern:
//   walls with UV.x >= 0 (inside of the outer walls): windows, see facade.gdshaderinc;
//   floors (UV.x < 0, facing up): 0.1 wood planks, 0.2 tiles, else plain.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/facade.gdshaderinc"

varying vec3 wpos;
varying vec3 wnrm;
varying flat int v_packed;
varying flat float v_storey;
varying flat float v_id;
varying flat float v_top;

void vertex() {
	v_storey = max(CUSTOM0.x, 0.5);
	v_packed = int(CUSTOM0.y + 0.5);
	v_id = CUSTOM0.z;
	v_top = floor(CUSTOM0.w / 1024.0) * 0.05;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float style = COLOR.a;
	float lit = 0.0;
	if (UV.x >= 0.0) {
		// Same windows as outside (facade.gdshaderinc). The glass is a hole: you see the real
		// street through it.
		Win w = find_window(UV, UV2, v_storey, v_packed, v_top);
		if (w.style != W_NONE && w.d < 0.0) {
			if (!is_glass(w.style)) {
				c = big_door(w, c) * 0.8;
			} else if (w.d > -frame_width(w.style) || w.bar > 0.5) {
				c = vec3(0.93);
			} else if (curtain(w, v_id) > 0.5) {
				c = curtain_color(w, v_id);
				lit = 0.25;
			} else {
				discard;
			}
		} else if (w.d < 0.09 && is_glass(w.style)) {
			c = vec3(0.95);
		} else if (UV.y < 0.12) {
			c = vec3(0.90, 0.89, 0.86);   // skirting board
		}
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
	vec3 albedo = pow(c, vec3(2.2));
	ALBEDO = albedo;
	// Indoors there is no sky light, only the (blue) ambient of the scene: add a warm
	// "room light" so insides read as lit rooms, darker towards the floor like real rooms.
	float h = clamp(fract(wpos.y / 3.2 + 0.02), 0.0, 1.0);
	EMISSION = albedo * vec3(1.0, 0.93, 0.82) * ((wnrm.y > 0.5 ? 1.0 : 0.6) + 0.25 * h + lit);
	ROUGHNESS = 0.95;
	// Little specular: indoors there is no sky to reflect (it made floors look blue).
	SPECULAR = 0.04;
}
