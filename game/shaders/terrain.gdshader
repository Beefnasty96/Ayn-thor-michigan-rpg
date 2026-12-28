// The ground. Every cell of the tile's `layers` grid names a texture (game/scripts/ground_paint.gd);
// neighbouring cells blend where the taller grass, stones or leaves of one stick out of the other.
// With DUG defined: the patches where somebody dug (digs.gd). COLOR = how much was dug here, daylight, depth
// below the old ground / 8 m, and 0 for the concrete foundations of houses.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://shaders/ground_tex.gdshaderinc"

uniform sampler2D layers : filter_nearest, repeat_disable;
uniform sampler2D layer_info : filter_nearest, repeat_disable;       // 1 / meters of a repeat, mean lightness, has rows (2: of a field), its share of the layer
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 rows = vec4(1.0, 0.0, 0.0, 0.0);                        // FarmData.across()

varying vec3 local_pos;
varying vec3 up;
#ifdef DUG
varying vec4 dug;
#endif

void vertex() {
	local_pos = VERTEX;
	up = NORMAL;
#ifdef DUG
	dug = COLOR;
#endif
}

float lightness(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

// A ground texture at p (meters in the tile). `height` is how much this spot sticks out.
vec3 ground(int code, vec2 p, vec2 dx, vec2 dy, out float height) {
	int layer = code & 63;
	vec4 info = texelFetch(layer_info, ivec2(layer, 0), 0);
	if (info.b > 1.5) {
		mat2 turn = mat2(vec2(rows.x, rows.y), vec2(-rows.y, rows.x));
		p = turn * p + rows.zw;
		dx = turn * dx;
		dy = turn * dy;
	}
	if (code >= 64) {
		p = p.yx;
		dx = dx.yx;
		dy = dy.yx;
	}
	float k = info.r;
	vec3 c = ground_grad(layer, info.a, p * k, dx * k, dy * k);
	height = lightness(c) / info.g;
	if (info.b < 0.5) {
		// Once more five times as big: hides that the texture repeats.
		k *= 0.2;
		vec3 wide = ground_grad(layer, info.a, p.yx * k + 0.37, dx.yx * k, dy.yx * k);
		c *= 0.45 + 0.55 * lightness(wide) / info.g;
	}
	return c;
}

#ifdef DUG
// Dark topsoil, brown clay under it, then paler sand and gravel.
vec3 soil(float n1, float n2) {
	vec3 w = pow(abs(up), vec3(4.0));
	w /= w.x + w.y + w.z;
	float depth = dug.b * 8.0 + (n2 - 0.5) * 0.35;
	vec3 c = vec3(0.0);
	float grit = 0.0;
	for (int q = 0; q < 3; q++) {
		vec2 s = q == 0 ? local_pos.zy : (q == 1 ? local_pos.xz : local_pos.xy);
		float k = q == 0 ? w.x : (q == 1 ? w.y : w.z);
		if (k < 0.04) continue;
		float h;
		c += k * ground(G_DIRT, s, dFdx(s), dFdy(s), h);
		grit += k * h;
	}
	c = mix(vec3(lightness(c)), c, 0.68);
	vec3 top = vec3(0.62, 0.56, 0.51);
	vec3 clay = vec3(1.06, 0.95, 0.83);
	vec3 sand = vec3(1.36, 1.30, 1.16);
	vec3 tint = mix(top, clay, smoothstep(0.22, 0.42, depth));
	tint = mix(tint, sand, smoothstep(2.0, 4.2, depth + (n1 - 0.5) * 2.5) * 0.8);
	return c * tint * (0.86 + 0.14 * grit) * (0.90 + 0.2 * n2);
}
#endif

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = local_pos.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	// Periods divide 1000 m so the pattern is seamless across tiles.
	float n1 = texture(detail_noise, p / 50.0).r;
	float n2 = texture(detail_noise, p / 6.25).r;
	float n3 = texture(detail_noise, p / 250.0).r;
	int last = textureSize(layers, 0).x - 1;
	vec2 t = UV * float(last + 1) - 0.5 + (vec2(n2, n1) - 0.5) * 0.9;
	ivec2 i0 = ivec2(floor(t));
	vec2 f = t - vec2(i0);
	ivec2 near = clamp(i0 + ivec2(step(0.5, f)), ivec2(0), ivec2(last));
	int a = int(texelFetch(layers, near, 0).r * 255.0 + 0.5);
	// The strongest other texture around.
	float wa = 0.0;
	float wb = 0.0;
	int b = a;
	for (int q = 0; q < 4; q++) {
		ivec2 o = ivec2(q & 1, q >> 1);
		int k = int(texelFetch(layers, clamp(i0 + o, ivec2(0), ivec2(last)), 0).r * 255.0 + 0.5);
		float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		if (k == a) {
			wa += w;
		} else if (k == b) {
			wb += w;
		} else if (w > wb) {
			b = k;
			wb = w;
		}
	}
	float ha;
	vec3 c = ground(a, p, dx, dy, ha);
	if (b != a && wb > 0.08) {
		float hb;
		vec3 cb = ground(b, p, dx, dy, hb);
		float at = wb / (wa + wb) + (hb - ha) * 0.16;
		c = mix(c, cb, smoothstep(0.38, 0.62, at));
	}
	float slope = 1.0 - up.y;
	if (slope > 0.16) {
		// Too steep for plants: bare earth, seen from the side.
		float hd;
		vec2 s = vec2(p.x + p.y, local_pos.y);
		vec3 bare = ground(G_DIRT, s, dFdx(s), dFdy(s), hd);
		c = mix(c, bare, smoothstep(0.20, 0.34, slope + (n2 - 0.5) * 0.12));
	}
	c *= 0.80 + 0.22 * n1 + 0.18 * n3;
#ifdef DUG
	if (dug.a < 0.5) {
		float speck = texture(detail_noise, vec2(p.x + p.y, local_pos.y) / 1.7).r;
		c = vec3(0.60, 0.59, 0.56) * (0.72 + 0.4 * speck) * (0.9 + 0.2 * n2);
	} else if (dug.r > 0.01) {
		c = mix(c, soil(n1, n2), smoothstep(0.34, 0.52, dug.r + (lightness(c) - 0.4) * 0.5 + (n2 - 0.5) * 0.3));
	}
	AO = dug.g;
	AO_LIGHT_AFFECT = 0.0;
#endif
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 0.95;
}
