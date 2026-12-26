// Door leaves (one box per door, InteriorBuilder.door_multimesh). Instance colour: RGB = paint
// (sRGB), A = (style + 8 if wood) / 16.
shader_type spatial;

#include "res://shaders/surface_tex.gdshaderinc"

const vec2 HALF = vec2(0.5, 1.04);   // about half a leaf, meters
const int PANELS = 0;       // six panels
const int HALF_GLASS = 1;   // window above, two panels below
const int GLASS = 2;        // shop door in a metal frame
const int FLUSH = 3;        // plain steel with a small window
const int FAN = 4;          // small lights at the top, long panels
const int PLANKS = 5;
const int ROLL = 6;         // doors for cars: slats ...
const int SECTIONS = 7;     // ... or panels, one row of them glass

varying vec3 pos;
varying vec3 side;
varying vec3 wpos;
varying vec3 wnrm;
varying flat vec3 v_paint;
varying flat int v_style;
varying flat int v_wood;
varying flat vec2 v_size;
varying flat vec2 v_leaf;    // of a door for cars, meters

void vertex() {
	pos = VERTEX;
	side = NORMAL;
	int k = int(COLOR.a * 16.0 + 0.5);
	v_style = k & 7;
	v_wood = k >> 3;
	v_size = SURFACE[v_wood == 1 ? S_F_WOOD : S_F_PAINTED].xy;
	v_paint = COLOR.rgb;
	v_leaf = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz) * 2.13) * vec2(0.96, 1.0);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// Signed distance to a rectangle, negative inside.
float box(vec2 p, vec2 a, vec2 b) {
	vec2 d = max(a - p, p - b);
	return max(d.x, d.y);
}

#define SHINE 0.3
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = pos.xy;                       // from the middle of the leaf
	float x = abs(p.x);
	vec3 relief;
	vec2 uv = v_wood == 1 ? p.yx : p;      // grain runs up
	vec3 c = surface_at(v_wood == 1 ? S_F_WOOD : S_F_PAINTED, v_size, v_paint, uv, dFdx(uv), dFdy(uv), relief);
	float pane = 1.0;                      // distance to the glass
	float panel = 1.0;                     // ... to a sunk panel
	bool bay = v_style >= ROLL;
	if (bay) {
		// Meters from the middle and up from the lower edge: it moves up as it opens.
		p = vec2(p.x * v_leaf.x / 0.96, (p.y / 2.13 + 0.5) * v_leaf.y);
		uv = p;
		c = surface_at(S_F_PAINTED, v_size, v_paint, uv, dFdx(uv), dFdy(uv), relief);
	}
	if (v_style == PANELS) {
		panel = min(box(vec2(x, p.y), vec2(0.06, 0.62), vec2(0.36, 0.88)), min(box(vec2(x, p.y), vec2(0.06, -0.10), vec2(0.36, 0.50)),
			box(vec2(x, p.y), vec2(0.06, -0.88), vec2(0.36, -0.24))));
	} else if (v_style == HALF_GLASS) {
		pane = box(p, vec2(-0.34, 0.0), vec2(0.34, 0.86));
		panel = box(vec2(x, p.y), vec2(0.06, -0.86), vec2(0.36, -0.16));
	} else if (v_style == GLASS) {
		pane = box(p, vec2(-0.40, -0.78), vec2(0.40, 0.94));
	} else if (v_style == FLUSH) {
		pane = box(p, vec2(0.12, 0.25), vec2(0.28, 0.75));
	} else if (v_style == FAN) {
		pane = box(vec2(abs(x - 0.13 * floor(x / 0.13 + 0.5)), p.y), vec2(-0.05, 0.64), vec2(0.05, 0.86));
		pane = max(pane, x - 0.34);
		panel = box(vec2(x, p.y), vec2(0.06, -0.88), vec2(0.36, 0.48));
	} else if (v_style == ROLL) {
		float slat = fract(p.y / 0.09);
		float far = smoothstep(0.02, 0.10, fwidth(p.y));
		c *= mix(0.62 + 0.46 * smoothstep(0.0, 0.25, slat) * (1.0 - 0.35 * smoothstep(0.5, 1.0, slat)), 0.93, far);
		c = mix(c, vec3(0.10), step(p.y, 0.06));
	} else if (v_style == SECTIONS) {
		float row = floor(p.y / 0.52);
		float up = p.y - row * 0.52;
		float n = max(floor(v_leaf.x / 0.62 + 0.5), 1.0);
		float bw = v_leaf.x / n;
		float at = abs(fract(p.x / bw + 0.5 * n) - 0.5) * bw;      // from the middle of a panel
		vec2 half_ = vec2(bw * 0.5 - 0.07, 0.18);
		float inset = max(at - half_.x, abs(up - 0.26) - half_.y);
		if (row == 2.0) {
			pane = inset;
		} else {
			panel = inset;
		}
		c *= 1.0 - 0.45 * step(up, 0.012);
		c = mix(c, vec3(0.10), step(p.y, 0.05));
	} else {
		c *= 1.0 - 0.45 * step(abs(fract(p.x / 0.16) - 0.5), 0.04) - 0.0;
		c *= 1.0 - 0.18 * step(abs(abs(p.y) - 0.72), 0.07);
	}
	vec3 n = normalize(wnrm);
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float rough = 0.55;
	vec3 glow = vec3(0.0);
	if (abs(side.z) > 0.5) {
		// Sunk panels: lit bottom edge, dark top edge.
		float edge = smoothstep(0.03, 0.0, abs(panel));
		c *= 1.0 + edge * 0.35 * sign(-(fract(p.y * 0.5 + 0.5) - 0.5)) - 0.10 * step(panel, 0.0);
		if (pane < 0.0) {
			vec3 r = reflect(v, n);
			vec3 sky = mix(vec3(0.30, 0.33, 0.29), vec3(0.62, 0.73, 0.84), smoothstep(-0.04, 0.10, r.y));
			float fres = 0.12 + 0.7 * pow(1.0 - abs(dot(v, n)), 4.0);
			glow = mix(vec3(0.03, 0.035, 0.04), pow(sky, vec3(2.2)), fres);
			c = vec3(0.0);
			rough = 0.12;
		} else if (pane < 0.025) {
			c = v_style == GLASS ? c * 0.7 : mix(c, vec3(0.85), 0.35);
		}
		// Handle and kick plate.
		float knob = v_style == GLASS ? box(p, vec2(0.33, -0.30), vec2(0.37, 0.22)) : length(p - vec2(0.40, -0.06)) - 0.032;
		if (knob < 0.0 && !bay) {
			c = vec3(0.72, 0.66, 0.50);
			glow = vec3(0.0);
			rough = 0.3;
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 0.85;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
