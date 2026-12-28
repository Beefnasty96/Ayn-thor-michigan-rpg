// The windows of the State Capitol. From afar one sees the sky in them; close by they clear up and show the rooms, as
// window_glass.gdshader does for all other buildings. UV = meters from the middle of the pane.
shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;

const float CLEAR = 7.0;
const float CLOSED = 27.0;

// 1 when the inside has been built (WorldStreamer), 0 before.
instance uniform float seen = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 n = normalize(wnrm);
	vec3 r = reflect(v, n);
	bool outside = dot(v, n) < 0.0;   // the normal points out
	float fres = pow(1.0 - abs(dot(v, n)), 4.0);
	vec3 sky = mix(vec3(0.70, 0.78, 0.86), vec3(0.32, 0.52, 0.80), clamp(r.y * 1.6, 0.0, 1.0));
	sky = mix(vec3(0.24, 0.27, 0.22), sky, smoothstep(-0.06, 0.06, r.y));
	float dark = outside ? 0.45 : 0.04;
	float mirror = outside ? 0.12 + 0.65 * fres : 0.03 + 0.25 * fres;
	ALPHA = 1.0 - (1.0 - dark) * (1.0 - mirror);
	ALBEDO = (pow(sky, vec3(2.2)) * mirror + vec3(0.02, 0.025, 0.03) * dark * (1.0 - mirror)) / ALPHA;
	if (outside) {
		// Heavy curtains to the left and right of a dark room.
		float half_ = 0.55;
		float cloth = smoothstep(half_ - 0.30, half_ - 0.24, abs(UV.x));
		vec3 room = mix(vec3(0.045, 0.042, 0.04), vec3(0.20, 0.11, 0.07) * (0.8 + 0.2 * sin(UV.x * 60.0)), cloth);
		vec3 closed = pow(sky, vec3(2.2)) * (0.16 + 0.65 * fres) + pow(room, vec3(1.4)) * (0.85 - 0.65 * fres);
		float clear = seen * (1.0 - smoothstep(CLEAR, CLOSED, distance(wpos, CAMERA_POSITION_WORLD)));
		float a = 1.0 - clear * (1.0 - ALPHA);
		ALBEDO = mix(closed, ALBEDO * ALPHA, clear) / a;
		ALPHA = a;
	}
}
