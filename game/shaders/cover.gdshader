// Manhole covers, drain grates and hatches (scripts/underground.gd). UV: meters across, from the middle.
// UV2.x: 0 manhole cover, 1 grate, 2 hatch in a basement, 3 hatch in the woods, 4 plain iron, 5 a painted wheel, 6 an air pipe, 7 plain iron indoors
shader_type spatial;

instance uniform float dim = 1.0;      // the light in the basement it is in

varying flat int v_what;
varying vec3 v_right;
varying vec3 v_back;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// The cast pattern: blocks in a grid, a band and a rim round it, two holes for a bar.
float relief(vec2 p, float soft) {
	if (v_what == 0) {
		float r = length(p);
		vec2 g = abs(fract(p / 0.052) - 0.5) * 0.052;
		float blocks = smoothstep(0.019 + soft, 0.019 - soft, max(g.x, g.y)) * smoothstep(0.300 + soft, 0.300 - soft, r);
		float band = smoothstep(0.328 - soft, 0.328 + soft, r) * smoothstep(0.342 + soft, 0.342 - soft, r);
		float rim = smoothstep(0.385 - soft, 0.385 + soft, r);
		return max(blocks, max(band, rim));
	}
	if (v_what == 2 || v_what == 3) {
		// Tread plate.
		vec2 q = p / 0.045;
		vec2 c = floor(q);
		vec2 f = fract(q) - 0.5;
		f = mod(c.x + c.y, 2.0) < 0.5 ? vec2(f.x + f.y, f.x - f.y) : vec2(f.x - f.y, f.x + f.y);
		return smoothstep(1.0 + soft * 30.0, 1.0 - soft * 30.0, length(f / vec2(0.55, 0.15)));
	}
	return 0.0;
}

void vertex() {
	v_what = int(UV2.x + 0.5);
	v_right = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	v_back = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}

varying float shine;            // SPECULAR, for the sun
#define SHINE shine
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = UV;
	float wide = max(length(dFdx(UV)), length(dFdy(UV)));
	float soft = max(0.0022, wide * 0.8);
	float fade = clamp(1.0 - wide / 0.02, 0.0, 1.0);
	if (v_what == 1) {
		// Bars, with holes between them.
		float r = length(p);
		float slot = abs(fract(p.x / 0.062) - 0.5) * 0.062;
		if (r < 0.415 && slot < 0.018 && abs(p.y) > 0.018 && fade > 0.05) discard;
	}
	float h = relief(p, soft) * fade;
	float e = 0.003;
	vec2 slope = vec2(relief(p - vec2(e, 0.0), soft) - relief(p + vec2(e, 0.0), soft), relief(p - vec2(0.0, e), soft) - relief(p + vec2(0.0, e), soft)) * fade;
	float blot = noise(p * 9.0) * 0.6 + noise(p * 31.0) * 0.4;
	vec3 c = mix(vec3(0.105, 0.098, 0.094), vec3(0.23, 0.225, 0.22), h * (0.55 + 0.45 * blot));       // worn bright on top
	c = mix(c, vec3(0.20, 0.105, 0.055), smoothstep(0.50, 0.78, blot) * (0.65 - 0.4 * h));
	float metal = 0.55;
	if (v_what == 0) {
		float hole = min(length(p - vec2(0.352, 0.0)), length(p + vec2(0.352, 0.0)));
		c = mix(vec3(0.01), c, smoothstep(0.016 - soft, 0.016 + soft, hole));
	} else if (v_what == 2) {
		c = mix(vec3(0.16, 0.18, 0.17), vec3(0.27, 0.28, 0.27), h) * (0.75 + 0.5 * blot);
	} else if (v_what == 3) {
		// Green paint gone dull, with moss and leaves on it.
		c = mix(vec3(0.115, 0.135, 0.075), vec3(0.17, 0.185, 0.115), h) * (0.7 + 0.6 * blot);
		c = mix(c, vec3(0.10, 0.13, 0.045) * (0.6 + 0.9 * noise(p * 60.0)), smoothstep(0.42, 0.62, noise(p * 5.0 + 3.0)));
		c = mix(c, vec3(0.23, 0.15, 0.07) * (0.5 + noise(p * 45.0)), smoothstep(0.60, 0.68, noise(p * 14.0 + 9.0)));
		metal = 0.0;
	} else if (v_what == 5) {
		c = vec3(0.30, 0.06, 0.04) * (0.6 + 0.7 * blot);
		metal = 0.0;
	}
	if (v_what == 6) {
		c = mix(vec3(0.24, 0.12, 0.065), vec3(0.13, 0.15, 0.10), smoothstep(0.35, 0.6, blot)) * (0.7 + 0.5 * noise(p * 40.0));
		metal = 0.0;
	}
	ALBEDO = c * dim;
	METALLIC = metal * 0.5;
	ROUGHNESS = 0.62 - 0.12 * h;
	SPECULAR = 0.35;
	if (v_what == 1 || v_what == 2 || v_what == 7) {      // indoors: there is no sky to reflect, and its blue light shouldn't show
		ALBEDO *= vec3(1.35, 1.0, 0.58);
		METALLIC = 0.0;
		SPECULAR = 0.04;
	}
	NORMAL = normalize(NORMAL + (v_right * slope.x + v_back * slope.y) * 0.45);
	shine = SPECULAR;
}
