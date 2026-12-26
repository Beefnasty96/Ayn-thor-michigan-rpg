// Sewers (scripts/sewer_kit.gd). COLOR.rgb = tint, COLOR.a = material (surface_tex.gdshaderinc), UV in meters.
//   UV2.x: 0 walls and floors, 1 sewage, 2 the glass of a lamp, 3 shafts, 4 the mouth of a drain
//   UV2.y: height over the floor (in shafts: how far below the street)
// No light of the sky gets down here: only that of a lamp at either end, and of day under an open cover.
shader_type spatial;
render_mode cull_back, ambient_light_disabled;

#include "res://shaders/surface_tex.gdshaderinc"

instance uniform vec4 lamp_a = vec4(0.0);     // place in the tile, power: 0 out, below 0 flickers
instance uniform vec4 lamp_b = vec4(0.0);
instance uniform vec4 day_a = vec4(0.0);      // where an open shaft comes in, how far open
instance uniform vec4 day_b = vec4(0.0);

varying vec3 v_place;
varying vec3 wpos;
varying vec3 wnrm;
varying flat int v_layer;
varying flat int v_what;
varying flat vec3 v_surface;
varying float v_height;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float burning(vec4 lamp) {
	if (lamp.w >= 0.0) return lamp.w;
	float t = TIME * 9.0 + lamp.x;
	float on = step(0.35, fract(sin(floor(t)) * 43758.5)) * (0.7 + 0.3 * fract(sin(floor(t * 3.1)) * 9631.7));
	return -lamp.w * mix(on, 1.0, step(0.5, fract(TIME * 0.11 + lamp.z)));
}

vec3 lamp_light(vec4 lamp, vec3 n) {
	vec3 to = lamp.xyz - v_place;
	float far = dot(to, to);
	float toward = max(dot(n, to) * inversesqrt(max(far, 0.01)), 0.0);
	return vec3(1.0, 0.80, 0.52) * (burning(lamp) * (0.16 + 0.84 * toward) * 1.15 / (1.0 + far * 0.13) * smoothstep(26.0, 8.0, sqrt(far)));
}

// The sky, seen through the shaft: a bright spot below it, and what the floor there throws back.
vec3 day_light(vec4 day, vec3 n) {
	if (day.w <= 0.0) return vec3(0.0);
	vec3 to = day.xyz - v_place;
	float off = length(to.xz);
	float spot = smoothstep(1.15, 0.35, off) * smoothstep(0.05, 0.4, to.y) * max(n.y, 0.12);
	vec3 low = day.xyz - vec3(0.0, 2.7, 0.0) - v_place;
	float far = dot(low, low);
	float bounce = (0.35 + 0.65 * max(dot(n, low) * inversesqrt(max(far, 0.01)), 0.0)) / (1.0 + far * 0.35);
	return vec3(0.86, 0.94, 1.0) * day.w * (spot * 0.85 + bounce * 0.22);
}

void vertex() {
	v_layer = layer_of(COLOR.a);
	v_surface = SURFACE[v_layer];
	v_what = int(UV2.x + 0.5);
	v_height = UV2.y;
	v_place = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 n = normalize(wnrm);
	vec3 relief = vec3(0.0);
	vec3 c = surface_at(v_layer, v_surface.xy, COLOR.rgb, UV, dx, dy, relief);
	float rough = v_surface.z;
	float shine = 0.06;
	vec3 bumped = n;
	if (v_what == 1) {
		// Thick, slow and brown, with a skin that drifts along.
		vec2 p = v_place.xz;
		float t = TIME * 0.35;
		float a = noise(p * 2.2 + vec2(t, t * 0.6)) + 0.5 * noise(p * 5.1 - vec2(t * 0.8, t));
		c = mix(vec3(0.17, 0.155, 0.085), vec3(0.27, 0.26, 0.15), smoothstep(0.75, 1.2, a));
		float e = 0.06;
		float ax = noise((p + vec2(e, 0.0)) * 2.2 + vec2(t, t * 0.6)) + 0.5 * noise((p + vec2(e, 0.0)) * 5.1 - vec2(t * 0.8, t));
		float ay = noise((p + vec2(0.0, e)) * 2.2 + vec2(t, t * 0.6)) + 0.5 * noise((p + vec2(0.0, e)) * 5.1 - vec2(t * 0.8, t));
		bumped = normalize(vec3((a - ax) * 0.55, 1.0, (a - ay) * 0.55));
		rough = 0.12;
		shine = 0.5;
	} else if (v_what == 4) {
		c = vec3(0.02);
	} else {
		vec3 right;
		vec3 up;
		uv_axes(n, dFdx(wpos), dFdy(wpos), dx, dy, right, up);
		bumped = normalize(n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + up * relief.y);
		// Damp and slime: from the channel up, and in streaks down the walls.
		float spots = noise(UV * 1.7) * 0.6 + noise(UV * 4.3) * 0.4;
		float wet = v_what == 3 ? 0.35 * spots : smoothstep(0.75, -0.1, v_height - spots * 0.5);
		float streak = n.y > 0.5 || v_what == 3 ? 0.0 : smoothstep(0.62, 0.85, noise(vec2(UV.x * 2.6, UV.y * 0.18 + 3.0))) * 0.55;
		c = mix(c, c * vec3(0.44, 0.50, 0.34), clamp(wet * 0.8 + streak, 0.0, 0.9));
		// White salts where the water comes through.
		c = mix(c, vec3(0.62, 0.60, 0.54), smoothstep(0.80, 0.95, noise(UV * vec2(1.1, 0.6) + 11.0)) * 0.35 * step(n.y, 0.5));
		rough = mix(rough, 0.32, clamp(wet + streak, 0.0, 1.0) * 0.8);
		shine = mix(0.06, 0.4, clamp(wet + streak, 0.0, 1.0));
	}
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	vec3 light = vec3(0.018, 0.020, 0.023) + lamp_light(lamp_a, bumped) + lamp_light(lamp_b, bumped) + day_light(day_a, bumped) + day_light(day_b, bumped);
	if (v_what == 3) light += vec3(0.86, 0.94, 1.0) * max(day_a.w, 0.0) * exp(-max(v_height, 0.0) * 0.55) * 0.75;
	if (v_what == 2) {
		albedo = vec3(1.0, 0.84, 0.58);
		light = vec3(0.05 + 1.5 * clamp(burning(lamp_a), 0.0, 1.0));
	}
	ALBEDO = albedo;
	EMISSION = albedo * light;
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = shine;
}
