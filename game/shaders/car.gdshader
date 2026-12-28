// Cars (CarMaker): plain matte paint, no shine, no reflections. One mesh for a kind in every color and state.
//   COLOR            paint of this car (sRGB), a = dust
//   INSTANCE_CUSTOM  x parts 1 to 10 that are missing (bits), y parts 11 to 20,
//                    z rust 0 to 15 + 16 * blood 0 to 15 + 256 * (1 lights on, 2 braking, 4 wheels are drawn apart),
//                    w dents 0 to 4: front + 5 * rear + 25 * left + 125 * right
//   CUSTOM0.rgb      color of the piece, a * 15 = what it is made of      UV2.x  the part
shader_type spatial;
render_mode cull_back;

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform bool alone = false;   // not one of many: there is no paint and no state

varying flat vec4 v_col;      // color (linear), what it is made of
varying flat vec4 v_state;    // rust, blood, lights, dust
varying vec4 v_at;            // place on the car, how far from the eye
varying vec3 v_uv;            // on the face it belongs to; z = how badly it is dented

#define IN_VEHICLE max(step(6.5, v_col.a), step(5.5, v_col.a) * step(v_at.y, 1.35))
#include "res://shaders/sunlight.gdshaderinc"

vec3 linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	int part = int(UV2.x + 0.5);
	vec4 state = alone ? vec4(0.0) : INSTANCE_CUSTOM;
	int bits = part <= 10 ? int(state.x + 0.5) : int(state.y + 0.5);
	int more = int(state.z + 0.5);
	int flags = more / 256;
	bool gone = part > 0 && part <= 20 && ((bits >> ((part - 1) % 10)) & 1) == 1;
	gone = gone || (part > 16 && (flags & 4) != 0);
	int made = int(CUSTOM0.a * 15.0 + 0.5);
	vec3 paint = linear(COLOR.rgb);
	vec3 own = linear(CUSTOM0.rgb);
	v_col = vec4(made == 0 ? own * paint : made == 4 ? paint : own, float(made));
	v_state = vec4(float(more % 16) / 15.0, float((more / 16) % 16) / 15.0, float(flags % 4), alone ? 0.35 : COLOR.a);

	vec3 a = abs(NORMAL);
	v_uv.xy = a.x > max(a.y, a.z) ? VERTEX.zy : a.y > a.z ? VERTEX.xz : VERTEX.xy;
	v_at.xyz = VERTEX;
	// Dents: what was hit is pushed in, a little more here and a little less there.
	int d = int(state.w + 0.5);
	v_uv.z = 0.0;
	if (d > 0 && part < 17) {
		vec4 hit = vec4(float(d % 5), float((d / 5) % 5), float((d / 25) % 5), float(d / 125)) * 0.25;
		vec3 p = VERTEX;
		float rough = 0.55 + 0.45 * sin(p.x * 6.1 + p.y * 9.7 + p.z * 1.3) * cos(p.x * 3.3 - p.y * 5.1 + p.z * 4.7);
		vec4 near = smoothstep(vec4(1.0, 1.0, 0.35, 0.35), vec4(2.4, 2.4, 0.95, 0.95), vec4(-p.z, p.z, -p.x, p.x)) * hit;
		near.zw *= smoothstep(1.9, 0.6, abs(p.z));
		VERTEX.z += (near.x - near.y) * rough * 0.42;
		VERTEX.x += (near.z - near.w) * rough * 0.26;
		VERTEX.y += (near.x + near.y) * (rough - 0.6) * 0.20 * step(0.5, p.y);
		v_uv.z = max(max(near.x, near.y), max(near.z, near.w));
	}
	v_at.w = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	if (gone) {
		VERTEX = vec3(0.0, 0.5, 0.0);
	}
}

void fragment() {
	int made = int(v_col.a + 0.5);
	vec3 c = v_col.rgb;
	float big = texture(detail_noise, v_uv.xy / 1.7).r;
	float small = texture(detail_noise, v_uv.xy / 0.37 + vec2(0.3, 0.7)).r;
	if (v_uv.z > 0.02) {
		vec3 n = cross(dFdy(VERTEX), dFdx(VERTEX));
		n = normalize(n);
		NORMAL = normalize(mix(NORMAL, dot(n, NORMAL) < 0.0 ? -n : n, 0.85));
	}
	if (made == 4) {
		// The gaps between doors would only flicker from afar.
		c *= mix(0.10, 0.80, smoothstep(9.0, 32.0, v_at.w));
	}
	float rust = v_state.x;
	if (made == 0 || made == 4) {
		float edge = smoothstep(0.75, 0.25, v_at.y) * 0.24;
		float spot = smoothstep(0.80 - rust * 0.42 - edge * rust, 0.86 - rust * 0.42 - edge * rust, big * 0.72 + small * 0.28);
		c = mix(c, mix(vec3(0.105, 0.040, 0.018), vec3(0.21, 0.088, 0.034), small), spot * step(0.02, rust));
		// Scraped paint where it is dented.
		float bare = smoothstep(0.62 - v_uv.z * 0.22, 0.66 - v_uv.z * 0.22, small) * smoothstep(0.1, 0.5, v_uv.z);
		c = mix(c, vec3(0.16, 0.16, 0.165), bare * 0.8);
	}
	// Dust, most of it low down.
	float out_of_doors = made == 7 ? 0.35 : 1.0;
	float dust = out_of_doors * v_state.w * (0.28 + 0.5 * smoothstep(0.85, 0.2, v_at.y)) * (0.55 + 0.9 * big);
	c = mix(c, vec3(0.205, 0.165, 0.115), clamp(dust, 0.0, 0.75));
	float blood = made == 7 ? 0.0 : v_state.y * smoothstep(0.4, -1.6, v_at.z);
	c = mix(c, vec3(0.085, 0.006, 0.005), smoothstep(0.78 - blood * 0.5, 0.82 - blood * 0.5, big * 0.6 + small * 0.4) * step(0.02, blood) * 0.92);
	ALBEDO = c;
	int lit = int(v_state.z + 0.5);
	if (made == 2 && (lit & 1) == 1) {
		EMISSION = vec3(1.0, 0.93, 0.75) * 1.6;
	} else if (made == 3 && lit > 0) {
		EMISSION = vec3(1.0, 0.035, 0.02) * ((lit & 2) == 2 ? 1.3 : 0.35);
	} else if (made == 6 && (lit & 1) == 1) {
		EMISSION = c * 0.8;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
