// The panes of buildings you can look into: faint tint, sky mirrored at glancing angles. From afar they look
// just like those of buildings without an inside, and clear up as you come closer.
shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;

#include "res://shaders/facade.gdshaderinc"

const float CLEAR = 7.0;      // meters: from here on you see all there is to see in the rooms,
const float CLOSED = 27.0;    // and from here nothing

// Goes from 0 to 1 when the inside has just been built (WorldStreamer).
instance uniform float seen = 1.0;

varying flat int v_packed;
varying flat float v_storey;
varying flat float v_id;
varying flat float v_top;
varying flat int v_slot;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	v_storey = max(CUSTOM0.x, 0.5);
	v_packed = int(CUSTOM0.y + 0.5);
	v_id = CUSTOM0.z;
	v_slot = slot_of(v_id);
	v_top = floor(CUSTOM0.w / 1024.0) * 0.05;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	Win w = find_window(UV, UV2, v_storey, v_packed, v_top);
	if (!is_glass(w.style)) discard;
	int state = window_state(w, v_slot);
	// Only where the walls leave a hole for it. The frame, the bars and the curtains are drawn by the walls in
	// this same plane: glass over them flickers.
	if (part_at(w, state) != PART_GLASS || curtain(w, v_id) > 0.5) discard;
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 n = normalize(wnrm);
	vec3 r = reflect(v, n);
	vec3 sky = mix(vec3(0.70, 0.78, 0.86), vec3(0.32, 0.52, 0.80), clamp(r.y * 1.6, 0.0, 1.0));
	float fres = pow(1.0 - abs(dot(v, n)), 4.0);
	bool outside = dot(v, n) > 0.0;   // the normal points into the room
	// From outside a room looks darker than the street, and the sky shows in the pane.
	float dark = outside ? 0.50 : 0.04;
	float mirror = outside ? 0.13 + 0.65 * fres : 0.03 + 0.25 * fres;
	ALPHA = 1.0 - (1.0 - dark) * (1.0 - mirror);
	ALBEDO = (pow(sky, vec3(2.2)) * mirror + vec3(0.02, 0.025, 0.03) * dark * (1.0 - mirror)) / ALPHA;
	if (w.style == W_ARCHED) {
		float s = hash3(floor(w.p.x / 0.33), floor(w.p.y / 0.35), 4.0);
		ALBEDO = pow(0.75 * (0.5 + 0.5 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + s))), vec3(2.2));
		ALPHA = 0.72;
	}
	if (state == WIN_BROKEN) {
		// Dusty shards with bright edges, easy to see.
		ALBEDO = mix(ALBEDO, vec3(0.55, 0.64, 0.64), 0.6);
		ALPHA = max(ALPHA, 0.55);
	}
	if (outside && state == WIN_SHUT) {
		vec3 dir = vec3(dot(v, vec3(n.z, 0.0, -n.x)), v.y, max(dot(v, n), 0.05));
		vec3 closed = closed_glass(w, dir, r, v_storey, UV2.y, v_id, false, false);
		float clear = seen * (1.0 - smoothstep(CLEAR, CLOSED, distance(wpos, CAMERA_POSITION_WORLD)));
		float a = 1.0 - clear * (1.0 - ALPHA);
		ALBEDO = mix(closed, ALBEDO * ALPHA, clear) / a;
		ALPHA = a;
	}
}
