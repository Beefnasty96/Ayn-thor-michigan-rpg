// The light of the sun and of lamps on everything solid: the same as Godot's own (Burley, and GGX for the shine), but safe
// to look at against the sun. Godot's adds the way to the eye and the way to the light and makes that one meter long. Where
// they are opposite, right in front of the sun, nothing is left to make longer, and with the 16 bit numbers of a phone's GPU
// that already goes wrong some pixels away: a black square on whatever hides the sun.
//
// Before #include: #define SHINE x for a surface that shines (what SPECULAR is, a number or a varying), #define WRAP for light
// that goes a little round the edges (diffuse_lambert_wrap), #define IN_VEHICLE x where x is 1.0 for what is inside a vehicle: it
// gets a little of the sun evenly, as shadows in such a small room only flicker, #define NO_SUN for rooms with thin walls: lamps only,
// #define SUN_PART x for how much of the sun gets there at all (0.0 in tunnels),
// #define BOUNCE vec3(..) for what sunny ground sends back to the sides in the shade.

void light() {
	float nl = dot(NORMAL, LIGHT);
#ifdef NO_SUN
	nl = LIGHT_IS_DIRECTIONAL ? -1.0 : nl;
#endif
#ifdef BOUNCE
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += BOUNCE * (0.5 - 0.5 * nl) * LIGHT_COLOR / PI;
	}
#endif
#ifdef IN_VEHICLE
	float there = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 0.14, IN_VEHICLE) : ATTENUATION;
#else
	float there = ATTENUATION;
#endif
#ifdef SUN_PART
	there *= LIGHT_IS_DIRECTIONAL ? SUN_PART : 1.0;
#endif
#ifdef WRAP
	float wrap = ROUGHNESS;
	DIFFUSE_LIGHT += max(0.0, (nl + wrap) / ((1.0 + wrap) * (1.0 + wrap))) * there * LIGHT_COLOR / PI;
#endif
	if (nl > 0.0) {
		float nv = max(dot(NORMAL, VIEW), 0.0001);
		highp vec3 h = VIEW + LIGHT;
		h *= inversesqrt(max(dot(h, h), 0.0004));
		float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
#ifndef WRAP
		float edge = 2.0 * lh * lh * ROUGHNESS - 0.5;
		float a = 1.0 - nl;
		float b = 1.0 - min(nv, 1.0);
		float burley = (1.0 + edge * a * a * a * a * a) * (1.0 + edge * b * b * b * b * b) * nl;
		DIFFUSE_LIGHT += burley * there * LIGHT_COLOR / PI;
#endif
#ifdef SHINE
		float alpha = ROUGHNESS * ROUGHNESS;
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float d = 1.0 + (alpha * alpha - 1.0) * nh * nh;
		float spread = alpha * alpha / max(PI * d * d, 0.0001);
		float hidden = 0.5 / max(mix(2.0 * nl * nv, nl + nv, alpha), 0.001);
		vec3 f0 = mix(vec3(0.16 * SHINE * SHINE), ALBEDO, METALLIC);
		float c = 1.0 - lh;
		float f90 = clamp(dot(f0, vec3(16.5)), METALLIC, 1.0);
		vec3 f = f0 + (f90 - f0) * (c * c * c * c * c);
		SPECULAR_LIGHT += nl * spread * hidden * f * there * LIGHT_COLOR * SPECULAR_AMOUNT;
#endif
	}
}
