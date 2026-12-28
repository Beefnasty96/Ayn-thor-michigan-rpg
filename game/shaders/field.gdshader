// What they play on, see stadium_exterior.gd. UV = meters from the middle of the field, x along it and y to the right (for
// ball fields: from home plate, x toward center field). UV2.x = 1: the warning track along a ball field's fence; 2: what is
// around a floor indoors. INDOOR (WorldAssets.field_material): lit by its own lamps, no sun.
shader_type spatial;
#ifdef INDOOR
render_mode unshaded, shadows_disabled;
#else
#define SHINE 0.2
#endif

#include "res://shaders/surface_tex.gdshaderinc"

// 0 football, 1 soccer, 2 lacrosse, 3 field hockey, 4 baseball and softball, 5 hockey, 6 basketball, 7 volleyball, 8 race track
uniform int kind = 0;
uniform vec2 size = vec2(109.73, 48.77);   // with its lines; for ball fields x = from base to base
uniform vec3 color_a = vec3(0.1, 0.2, 0.5);
uniform vec3 color_b = vec3(0.9, 0.8, 0.2);
uniform vec3 turf = vec3(0.27, 0.42, 0.17);
uniform vec4 oval = vec4(0.0);             // running track: its middle, half its straight, lanes
uniform vec2 cell = vec2(0.0);             // the team's prints: layer of `signs`, quarter of it
uniform float hash_y = 6.1;                // football: how far the inner marks are from the middle
uniform sampler2DArray signs : filter_linear_mipmap_anisotropic, repeat_disable;

varying flat float v_part;
varying flat vec3 v_wood;
#ifdef INDOOR
varying vec3 v_world;
#else
#include "res://shaders/sunlight.gdshaderinc"
#endif

void vertex() {
	v_part = UV2.x;
	v_wood = SURFACE[144];                 // GYM_FLOOR
#ifdef INDOOR
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How much of a pixel w wide a line covers whose middle is d away.
float line(float d, float half_, float w) {
	return clamp((half_ - abs(d)) / w + 0.5, 0.0, 1.0) * min(1.0, 2.0 * half_ / w + 0.12);
}

float inside(float d, float w) {           // d < 0: inside
	return clamp(0.5 - d / w, 0.0, 1.0);
}

float every(float x, float step_) {
	return mod(x + step_ * 0.5, step_) - step_ * 0.5;
}

float box(vec2 p, vec2 half_) {            // distance to the edge of a rectangle
	vec2 q = abs(p) - half_;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

// The team's prints (tools/make_stadium_signs.py): x, y, w, h of the quarter, in 512ths.
vec4 print(vec2 uv, vec4 part, vec2 dx, vec2 dy) {
	vec2 corner = vec2(mod(cell.y, 2.0), floor(cell.y * 0.5)) * 0.5;
	vec2 at = corner + (part.xy + clamp(uv, 0.004, 0.996) * part.zw) * 0.5;
	vec3 t = textureGrad(signs, vec3(at, cell.x), dx * part.zw * 0.5, dy * part.zw * 0.5).rgb;
	return vec4(t, uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 ? 1.0 : 0.0);
}

float digit(float n, vec2 uv, vec2 dx, vec2 dy) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 0.0;
	return textureGrad(signs, vec3((n + uv.x) * 0.1, uv.y * 0.125, 0.0), dx * vec2(0.1, 0.125), dy * vec2(0.1, 0.125)).r;
}

void fragment() {
	vec2 p = UV;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec2 wide = abs(dx) + abs(dy);
	float w = max(length(vec2(length(dx), length(dy))) * 0.75, 0.004);
	float wx = max(wide.x, 0.004);
	float wy = max(wide.y, 0.004);
	float away = smoothstep(0.02, 0.35, w);
	// Grass: patches, and blades up close.
	float patch_ = noise(p * 0.31) * 0.6 + noise(p * 1.7) * 0.4;
	float blades = mix(noise(p * vec2(41.0, 47.0)), 0.5, away);
	vec3 grass = turf * (0.88 + 0.12 * patch_ + 0.22 * (blades - 0.5));
	vec3 dirt = vec3(0.56, 0.36, 0.24) * (0.94 + 0.08 * patch_ + 0.14 * (blades - 0.5));
	vec3 white = vec3(0.93, 0.93, 0.91) * (0.96 + 0.08 * (blades - 0.5));
	vec3 c = grass;
	float rough = 0.95;
	float shine = 0.0;
	if (kind == 0) {
		vec2 y = p / 0.9144;
		vec2 a = abs(y);
		float field = step(a.x, 60.0) * step(a.y, 26.67);
		if (field > 0.5) {
			float band = smoothstep(-0.5, 0.5, sin(y.x * 0.62832) / max(wx * 0.7, 0.05));
			c *= mix(0.94, 1.05, band);
			if (a.x > 50.0) {
				c = color_a * (0.88 + 0.16 * (blades - 0.5) + 0.1 * patch_);
				vec2 q = vec2(y.y * sign(y.x), 55.0 - a.x);      // read from the field
				vec4 t = print(vec2(0.5 + q.x / 46.0, 0.5 + q.y / 8.6), vec4(0.0, 0.25, 1.0, 0.25), vec2(dx.y, dx.x) / vec2(42.0, 7.9), vec2(dy.y, dy.x) / vec2(42.0, 7.9));
				c = mix(c, t.rgb * (0.94 + 0.12 * (blades - 0.5)), t.a);
			} else {
				float l = line(every(y.x, 5.0), 0.055, wx * 1.09);
				float marks = line(every(y.x, 1.0), 0.055, wx * 1.09) * max(max(inside(abs(a.y - hash_y) - 0.33, wy), inside(abs(a.y - 26.0) - 0.33, wy)), 0.0);
				l = max(l, marks * (1.0 - smoothstep(0.1, 0.5, wx)));
				// 10 20 30 40 50 40 30 20 10
				float ten = floor(y.x / 10.0 + 0.5) * 10.0;
				if (abs(ten) < 45.0) {
					float sy = sign(y.y);
					vec2 q = vec2((y.x - ten) * sy, 19.2 - a.y);       // up = to the middle
					float left = q.x < 0.0 ? 1.0 : 0.0;
					vec2 uv = vec2((abs(q.x) - 0.35) / 1.5, 0.5 - q.y / 2.1);
					if (left > 0.5) uv.x = 1.0 - uv.x;
					float d = digit(left > 0.5 ? 5.0 - abs(ten) * 0.1 : 0.0, vec2(uv.x, uv.y), dx / vec2(1.37, 1.92), dy / vec2(1.37, 1.92));
					l = max(l, d);
				}
				c = mix(c, white, l);
				vec2 q = vec2(y.x, -y.y) / 13.0 + 0.5;
				vec4 t = print(vec2(q.x, 1.0 - q.y), vec4(0.0, 0.5, 0.5, 0.5), dx / 11.9, dy / 11.9);
				c = mix(c, t.rgb * (0.94 + 0.12 * (blades - 0.5)), t.a * inside(length(y) - 6.3, w));
			}
			c = mix(c, white, line(a.x - 50.0, 0.11, wx * 1.09));
		} else {
			c = mix(c, white, step(a.x, 62.0) * step(a.y, 28.67));
		}
	} else if (kind == 1) {
		vec2 h = size * 0.5;
		vec2 a = abs(p);
		c *= mix(0.93, 1.06, smoothstep(-0.5, 0.5, sin(p.x * 3.14159 / 5.5) / max(wx, 0.05)) * inside(box(p, h), w));
		float in_ = inside(box(p, h) - 0.06, w);
		float l = line(box(p, h), 0.06, w);
		l = max(l, line(p.x, 0.06, wx));
		l = max(l, line(length(p) - 9.15, 0.06, w));
		l = max(l, inside(length(p) - 0.2, w));
		vec2 g = vec2(h.x - a.x, p.y);           // from the goal line
		l = max(l, line(box(g, vec2(16.5, 20.15)), 0.06, w));
		l = max(l, line(box(g, vec2(5.5, 9.16)), 0.06, w));
		l = max(l, inside(length(g - vec2(11.0, 0.0)) - 0.15, w));
		l = max(l, line(length(g - vec2(11.0, 0.0)) - 9.15, 0.06, w) * step(16.5, g.x));
		l = max(l, line(length(vec2(h.x - a.x, h.y - a.y)) - 1.0, 0.06, w));
		c = mix(c, white, l * in_);
	} else if (kind == 2 || kind == 3) {
		vec2 h = size * 0.5;
		vec2 a = abs(p);
		c *= mix(0.95, 1.05, smoothstep(-0.5, 0.5, sin(p.x * 3.14159 / 9.144) / max(wx, 0.05)) * inside(box(p, h), w));
		float in_ = inside(box(p, h) - 0.06, w);
		float l = max(line(box(p, h), 0.06, w), line(p.x, 0.06, wx));
		vec2 g = vec2(h.x - a.x, p.y);
		if (kind == 2) {
			l = max(l, line(a.x - 18.29, 0.05, wx));
			l = max(l, line(a.y - h.y + 9.14, 0.05, wy) * step(a.x, 9.14));
			l = max(l, line(length(g - vec2(13.72, 0.0)) - 2.74, 0.05, w));
			l = max(l, line(g.x - 13.72, 0.05, wx) * step(a.y, 0.91));
			vec2 q = vec2(p.x, -p.y) / 11.0 + 0.5;
			vec4 t = print(vec2(q.x, 1.0 - q.y), vec4(0.0, 0.5, 0.5, 0.5), dx / 11.0, dy / 11.0);
			c = mix(c, t.rgb, t.a * inside(length(p) - 5.3, w));
		} else {
			l = max(l, line(a.x - h.x + 22.9, 0.05, wx));
			l = max(l, line(length(vec2(g.x, max(abs(g.y) - 1.83, 0.0))) - 14.63, 0.05, w));
			l = max(l, inside(length(g - vec2(6.4, 0.0)) - 0.12, w));
		}
		c = mix(c, white, l * in_);
	} else if (kind == 4) {
		float b = size.x;                     // from base to base
		bool soft = b < 20.0;
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.70711;      // along the foul lines to first and to third
		float mound = soft ? 13.1 : 18.44;
		// Mown in stripes toward center field and across.
		float mow = sin(q.x * 3.14159 / 6.1) / max(w, 0.06);
		float mow2 = sin(q.y * 3.14159 / 6.1) / max(w, 0.06);
		c *= 1.0 + 0.055 * (clamp(mow, -1.0, 1.0) + clamp(mow2, -1.0, 1.0)) * (1.0 - smoothstep(2.0, 6.0, w));
		float far = length(p - vec2(mound, 0.0)) - (soft ? 18.3 : 28.96);
		float skin = max(far, -min(q.x, q.y) - 2.4);          // the dirt infield
		vec2 mid = q - vec2(b * 0.5);
		float lawn = box(mid, vec2(b * 0.5 - (soft ? 99.0 : 3.2))) - 1.6;       // and the grass in it
		lawn = max(lawn, 3.96 - length(p));
		vec2 near = abs(mid) - vec2(b * 0.5);
		lawn = max(lawn, 3.96 - length(near));
		lawn = min(lawn, 99.0);
		float d = max(skin, soft ? -99.0 : -lawn);
		d = min(d, length(p) - (soft ? 3.6 : 3.96));
		float m = length(p - vec2(mound, 0.0)) - (soft ? 2.44 : 2.74);
		d = min(d, m);
		c = mix(c, dirt, inside(d + 0.12 * (patch_ - 0.5), max(w, 0.05)));
		c = mix(c, dirt * 1.08, inside(m + 0.9, 0.5) * 0.6);
		// Chalk.
		float l = max(line(q.y, 0.05, w) * step(1.6, q.x), line(q.x, 0.05, w) * step(1.6, q.y));
		vec2 e = vec2(p.x - 0.2, abs(p.y) - 1.0);
		l = max(l, line(box(e, vec2(0.91, 0.61)), 0.04, w));
		l = max(l, line(box(p - vec2(-1.4, 0.0), vec2(0.7, 0.55)), 0.04, w) * step(p.x, -0.75));
		c = mix(c, white, l * step(-0.05, min(q.x, q.y) + (length(p) < 4.0 ? 9.0 : 0.0)));
		// Where the next ones wait.
		vec2 o = vec2(p.x - 1.0, abs(p.y) - (soft ? 8.0 : 11.3));
		vec4 t = print(vec2(o.x, o.y * sign(p.y)) / 2.9 + 0.5, vec4(0.0, 0.5, 0.5, 0.5), dx / 2.9, dy / 2.9);
		c = mix(c, t.rgb, inside(length(o) - 1.4, w));
		if (v_part > 0.5) c = dirt * vec3(0.90, 0.86, 0.84);
	} else if (kind == 5) {
		// Ice.
		vec2 h = size * 0.5;
		vec2 a = abs(p);
		float edge = box(p, h - 8.53) - 8.53;
		vec3 red = vec3(0.76, 0.12, 0.16);
		vec3 blue = vec3(0.10, 0.24, 0.60);
		c = vec3(0.90, 0.93, 0.95) * (0.985 + 0.03 * patch_);
		float scratch = noise(vec2(p.x * 3.0 + p.y * 9.0, p.y * 0.8 - p.x * 0.3)) * noise(vec2(p.y * 11.0 - p.x * 2.0, p.x * 0.7));
		c -= 0.05 * scratch * (1.0 - away);
		vec4 t = print(vec2(p.x, p.y) / 8.6 + 0.5, vec4(0.0, 0.5, 0.5, 0.5), dx / 8.6, dy / 8.6);
		c = mix(c, t.rgb, t.a * inside(length(p) - 4.2, w) * 0.92);
		c = mix(c, blue, line(length(p) - 4.57, 0.04, w));
		c = mix(c, red, line(p.x, 0.15, wx) * (0.35 + 0.65 * step(0.25, fract(p.y * 0.8))) * step(4.3, a.y));
		c = mix(c, blue, line(a.x - 7.62, 0.15, wx));
		c = mix(c, red, line(a.x - 27.13, 0.04, wx));
		vec2 f = vec2(a.x - 21.03, a.y - 6.71);
		c = mix(c, red, max(line(length(f) - 4.57, 0.04, w), inside(length(f) - 0.3, w)));
		c = mix(c, red, inside(length(vec2(a.x - 6.1, a.y - 6.71)) - 0.3, w));
		vec2 g = vec2(27.13 - a.x, p.y);
		float crease = max(length(g) - 1.83, -g.x);
		c = mix(c, vec3(0.45, 0.68, 0.88), inside(crease, w) * 0.8);
		c = mix(c, red, line(crease, 0.03, w));
		c = mix(c, vec3(0.23, 0.23, 0.24), step(0.0, edge));
		rough = edge > 0.0 ? 0.9 : 0.12;
		shine = edge > 0.0 ? 0.0 : 0.5;
	} else if (kind == 6 || kind == 7) {
		vec2 h = size * 0.5;
		vec2 a = abs(p);
		vec3 relief;
		vec3 wood = surface_at(144, v_wood.xy, vec3(0.80, 0.62, 0.40), p, dx, dy, relief);
		c = wood;
		vec3 paint_a = mix(color_a, wood, 0.12);
		if (kind == 6) {
			vec2 g = vec2(h.x - a.x, p.y);       // from the base line
			float key = box(g, vec2(5.79, 2.44));
			c = mix(c, paint_a, inside(key, w));
			vec4 t = print(vec2(p.x, p.y) / 7.4 + 0.5, vec4(0.0, 0.5, 0.5, 0.5), dx / 7.4, dy / 7.4);
			c = mix(c, t.rgb, t.a * inside(length(p) - 3.6, w));
			float l = max(line(box(p, h), 0.025, w), line(p.x, 0.025, wx) * step(3.6, length(p)));
			l = max(l, line(key, 0.025, w));
			l = max(l, line(length(g - vec2(5.79, 0.0)) - 1.83, 0.025, w));
			l = max(l, line(length(p) - 3.6, 0.025, w));
			vec2 r = g - vec2(1.575, 0.0);
			float three = r.x > 1.4 ? length(r) - 6.75 : a.y - 6.60;
			l = max(l, line(three, 0.03, w) * step(0.0, g.x));
			l = max(l, line(length(r) - 1.22, 0.025, w) * step(0.0, r.x));
			c = mix(c, vec3(0.95), l);
			// The border, with the team's name behind the baskets.
			float out_ = box(p, h);
			float band = inside(-out_ + 0.04, w) * inside(out_ - 2.0, w);
			c = mix(c, paint_a, band);
			vec2 q = vec2(p.y * sign(p.x), a.x - h.x - 1.0);
			t = print(vec2(0.5 + q.x / 6.6, 0.5 - q.y / 1.65), vec4(0.0, 0.25, 1.0, 0.25), vec2(dx.y, dx.x) / vec2(6.6, 1.65), vec2(dy.y, dy.x) / vec2(6.6, 1.65));
			c = mix(c, t.rgb, t.a * step(0.0, a.x - h.x));
		} else {
			float d = box(p, h);
			c = mix(paint_a, mix(wood, color_b, 0.35), inside(d, w));
			c = mix(c, vec3(0.95), max(max(line(d, 0.025, w), line(p.x, 0.025, wx) * inside(d, w)), line(a.x - 3.0, 0.025, wx) * inside(d, w)));
			c = mix(c, wood, inside(-d + 3.0, w));
		}
		rough = 0.25;
		shine = 0.28;
	} else {
		// The race track: UV.x round it, UV.y from the wall down to the grass.
		float wear = noise(vec2(p.x * 0.15, p.y * 1.3)) * 0.5 + noise(vec2(p.x * 0.03, p.y * 0.5)) * 0.5;
		c = vec3(0.23, 0.23, 0.235) * (0.90 + 0.22 * wear + 0.14 * (blades - 0.5));
		float groove = smoothstep(4.0, 0.0, abs(p.y - 12.5)) * 0.6 + smoothstep(2.5, 0.0, abs(p.y - 7.0)) * 0.4;
		c *= 1.0 - 0.22 * groove;
		c = mix(c, white, line(p.y - 1.4, 0.08, wy));
		c = mix(c, vec3(0.88, 0.72, 0.16), max(line(p.y - size.y + 1.6, 0.07, wy), line(p.y - size.y + 1.3, 0.07, wy)));
		c = mix(c, white, line(p.y - size.y + 0.3, 0.08, wy));
		// Where they start.
		float s = p.x - cell.y;
		float flag = step(0.5, fract(s / 0.6 * 0.5)) == step(0.5, fract(p.y / 0.6 * 0.5)) ? 0.92 : 0.08;
		c = mix(c, mix(vec3(flag), vec3(0.5), smoothstep(0.2, 0.7, w)), inside(abs(s) - 0.6, wx));
	}
	if (oval.w > 0.5) {
		vec2 q = p - oval.xy;
		float d = length(vec2(max(abs(q.x) - oval.z, 0.0), q.y)) - 36.5;
		float wide_ = oval.w * 1.22;
		if (d > 0.0 && d < wide_) {
			vec3 lane = vec3(0.55, 0.23, 0.17) * (0.95 + 0.10 * patch_ + 0.12 * (blades - 0.5));
			c = mix(lane, vec3(0.92), line(every(d, 1.22), 0.03, w));
			c = mix(c, vec3(0.92), line(q.x - oval.z, 0.03, wx) * step(0.0, q.y));
		}
	}
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
#ifdef INDOOR
	if (v_part > 1.5) albedo = vec3(0.045);
	// What shines on ice and varnish: the lamps in rows under the roof.
	vec3 v = normalize(v_world - CAMERA_POSITION_WORLD);
	float fres = pow(1.0 - clamp(-v.y, 0.0, 1.0), 3.0);
	vec2 up = v_world.xz + v.xz / max(-v.y, 0.05) * 14.0;
	vec2 lamp = abs(fract(up / vec2(9.0, 7.0)) - 0.5);
	float glow = smoothstep(0.16, 0.05, max(lamp.x, lamp.y));
	ALBEDO = albedo * vec3(1.0, 0.98, 0.95) * 1.12 + shine * (0.10 * glow + 0.22 * fres) * vec3(0.9, 0.95, 1.0);
#else
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
#endif
}
