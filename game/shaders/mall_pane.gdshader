// Clear glass inside a mall: hardly there from the front, a little milky at a glancing angle.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float facing = abs(dot(normalize(wpos - CAMERA_POSITION_WORLD), normalize(wnrm)));
	// A few broad streaks of light, as in every shop window.
	float streak = smoothstep(0.80, 1.0, sin((UV.x + UV.y * 0.6) * 2.3)) * 0.05;
	ALBEDO = vec3(0.72, 0.80, 0.82);
	ALPHA = 0.06 + 0.42 * pow(1.0 - facing, 4.0) + streak;
}
