// Canoes, kayaks and their paddles (BoatMaker). COLOR.rgb = the paint (sRGB), alpha * 15 = what it is made of.
// UV = meters along the boat and across it, UV2.x = height above the bottom. Nothing here is finer than 48 per foot.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform float draft = 0.10;         // where the water leaves its line
uniform float wear : hint_range(0.0, 1.0) = 0.3;
uniform float salt = 0.0;           // moves the scratches, so that no two boats have the same

const float TEXEL = 0.00635;        // 48 to the foot

varying flat int kind;
varying flat float shine;

void vertex() {
	kind = int(COLOR.a * 15.0 + 0.5);
	float s = 0.40;                                      // plastic
	if (kind == 1 || kind == 2 || kind == 10) s = 0.60;  // glossy
	else if (kind == 3 || kind == 6 || kind == 12) s = 0.40;
	else if (kind == 5 || kind == 7 || kind == 9 || kind == 13) s = 0.28;
	shine = s;
}

#define SHINE shine
#include "res://shaders/sunlight.gdshaderinc"

// How much of a line of this width is here, d meters from its middle.
float line(float d, float width) {
	float soft = max(fwidth(d), TEXEL) * 0.75;
	return 1.0 - smoothstep(width * 0.5 - soft * 0.5, width * 0.5 + soft, abs(d));
}

float dice(float n) {
	return fract(sin(n * 91.17) * 4378.53);
}

void fragment() {
	vec3 c = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	vec2 p = UV + vec2(salt * 3.7, salt * 1.3);
	float broad = texture(detail_noise, p / 2.3).r;
	float small = texture(detail_noise, p / 0.42 + vec2(0.31, 0.77)).r;
	float grain = texture(detail_noise, vec2(p.x / 1.9, p.y / 0.055)).r;
	// Scratches from beaches and rocks run along the boat.
	float scratch = smoothstep(0.62, 0.74, texture(detail_noise, vec2(p.x / 2.7, p.y / 0.09) + 0.13).r) * smoothstep(0.40, 0.65, small);
	float rough = 0.42;
	float metal = 0.0;
	float dirt = 1.0;
	if (kind == 0) {                                      // molded plastic
		c *= 0.92 + 0.16 * broad;
		c = mix(c, c * 0.45 + vec3(0.22), scratch * wear * 0.55);
		rough = 0.46 + 0.2 * small;
	} else if (kind == 1) {                               // painted or gelcoat
		c = mix(c, c * 0.6 + vec3(0.12), scratch * wear * 0.35);
		rough = 0.16 + 0.25 * wear * small;
	} else if (kind == 2) {                               // cedar strips under varnish
		float strip = p.y / 0.021;
		float d = (fract(strip) - 0.5) * 0.021;
		float tone = dice(floor(strip));
		c *= 0.68 + 0.62 * tone;
		c = mix(c, c * vec3(1.10, 0.90, 0.72), dice(floor(strip) + 7.0));
		c *= 0.80 + 0.40 * grain;
		c *= 1.0 - 0.42 * line(abs(d) - 0.0105, 0.002);
		rough = 0.14 + 0.25 * wear * small;
	} else if (kind == 3) {                               // planks with ribs over them
		float d = (fract(UV.x / 0.095) - 0.5) * 0.095;
		float rib = 1.0 - smoothstep(0.022, 0.027, abs(d));
		float plank = p.y / 0.085;
		vec3 below = c * (0.55 + 0.35 * dice(floor(plank))) * (0.8 + 0.4 * grain);
		below *= 1.0 - 0.5 * line((fract(plank) - 0.5) * 0.085, 0.003);
		vec3 over = c * (0.95 + 0.35 * dice(floor(UV.x / 0.095))) * (0.85 + 0.3 * small);
		c = mix(below * (0.62 + 0.38 * smoothstep(0.026, 0.045, abs(d))), over, rib);
		rough = 0.40;
	} else if (kind == 4) {                               // aluminum
		c *= 0.80 + 0.25 * broad + 0.12 * grain;
		c = mix(c, c * 1.35, scratch * 0.6);
		rough = 0.50 + 0.22 * small;
		metal = 0.55;
	} else if (kind == 5) {                               // birchbark, sewn and sealed with pitch
		float ticks = texture(detail_noise, vec2(p.y / 0.9, p.x / 0.05)).r;
		c *= 0.72 + 0.5 * broad;
		c = mix(c, vec3(0.055, 0.035, 0.022), smoothstep(0.60, 0.70, ticks) * smoothstep(0.35, 0.6, small) * 0.75);
		float seam = (fract(UV.x / 0.92 + 0.25) - 0.5) * 0.92 + (small - 0.5) * 0.012;
		c = mix(c, vec3(0.020, 0.014, 0.010), line(seam, 0.034));
		rough = 0.82;
	} else if (kind == 6 || kind == 12) {                 // wood
		c *= 0.78 + 0.46 * grain;
		c *= 0.92 + 0.16 * broad;
		rough = 0.36 + 0.25 * wear;
		if (kind == 12) {                                 // wound with root
			float d = fract(UV.x / 0.11);
			float wrap = step(0.45, d) * (0.65 + 0.35 * abs(sin(d * 57.0)));
			c = mix(c, vec3(0.30, 0.20, 0.10), wrap);
			rough = 0.7;
		}
		dirt = 0.4;
	} else if (kind == 7) {                               // cloth, foam, cord
		c *= 0.85 + 0.3 * small;
		rough = 0.92;
		dirt = 0.3;
	} else if (kind == 8) {                               // camouflage
		float a = texture(detail_noise, p / 1.1).r;
		float b = texture(detail_noise, p / 0.8 + 0.4).r;
		c = mix(c, vec3(0.060, 0.045, 0.026), smoothstep(0.50, 0.53, a));
		c = mix(c, vec3(0.240, 0.200, 0.120), smoothstep(0.56, 0.59, b));
		c = mix(c, vec3(0.014, 0.016, 0.010), smoothstep(0.62, 0.65, texture(detail_noise, p / 0.6 + 0.7).r));
		rough = 0.62;
	} else if (kind == 9) {                               // cane and webbing
		vec2 g = abs(fract(UV / 0.026) - 0.5) * 2.0;
		float gap = smoothstep(0.45, 0.75, g.x) * smoothstep(0.45, 0.75, g.y);
		c *= 0.85 + 0.3 * small;
		c = mix(c, c * 0.18, gap);
		rough = 0.65;
		dirt = 0.3;
	} else if (kind == 10) {                              // aramid cloth in clear resin
		vec2 g = fract(UV / 0.014);
		c *= 0.90 + 0.14 * step(0.5, fract(floor(UV.x / 0.014) * 0.5 + floor(UV.y / 0.014) * 0.5));
		c *= 0.80 + 0.36 * broad;
		rough = 0.22;
	} else if (kind == 11) {                              // cloth stretched over a wooden frame
		float rib = line((fract(UV.x / 0.36) - 0.5) * 0.36, 0.022);
		float beam = line(abs(UV.y) - 0.115, 0.022) + line(UV.y, 0.022);
		c *= 0.82 + 0.3 * broad;
		c *= 1.0 - 0.30 * min(rib + beam, 1.0);
		rough = 0.40;
	} else {                                              // rubber
		c *= 0.92 + 0.14 * broad;
		rough = 0.55;
		c *= 1.0 - 0.25 * line((fract(UV.x / 0.62) - 0.5) * 0.62, 0.018);
	}
	// Dirt and algae below the waterline, dust on the rest.
	if (kind != 4 || UV2.x < 0.3) {
		float below = 1.0 - smoothstep(draft - 0.025, draft + 0.02, UV2.x + (small - 0.5) * 0.03);
		c = mix(c, vec3(0.115, 0.105, 0.065), below * dirt * wear * (0.25 + 0.55 * broad));
	}
	c = mix(c, vec3(0.15, 0.13, 0.10), dirt * wear * wear * 0.35 * smoothstep(0.45, 0.75, broad));
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
}
