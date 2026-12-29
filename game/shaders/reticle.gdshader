// The pane of a red dot sight. The dot is as far away as what one shoots at: it stays on the target however the eye moves behind the pane,
// and where it is depends only on which way the gun points.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform int mark = 0;                // 0 a dot, 1 a ring with a dot, 2 a chevron
uniform vec3 color : source_color = vec3(1.0, 0.10, 0.05);
uniform bool round = false;          // the shape of the pane
uniform float zoom = 1.0;            // makes the mark bigger where the picture is not
varying vec3 eye;
varying flat vec3 ahead;
varying flat vec3 right;
varying flat vec3 up;

#include "near.gdshaderinc"

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	eye = v.xyz;
	ahead = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	right = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	POSITION = place(PROJECTION_MATRIX * v);
}

void fragment() {
	if (round && length(UV - vec2(0.5)) > 0.5) {
		discard;
	}
	vec3 d = normalize(eye);
	vec2 a = vec2(dot(d, right), dot(d, up)) / max(dot(d, ahead), 0.01) * 640.0 / zoom;       // a little more than thousandths, to be seen on a small screen
	float soft = max(fwidth(a.x), fwidth(a.y)) * 0.8 + 0.02;
	float r = length(a);
	float on = 1.0 - smoothstep(1.5 - soft, 1.5 + soft, r);
	if (mark == 1) {
		on = max(on, 1.0 - smoothstep(0.9 - soft, 0.9 + soft, abs(r - 10.0)));
		on = max(on, (1.0 - smoothstep(0.9 - soft, 0.9 + soft, min(abs(a.x), abs(a.y)))) * step(10.0, r) * step(r, 13.0));
	}
	float halo = exp(-r * r * 0.05) * 0.10;
	ALBEDO = mix(vec3(0.35, 0.45, 0.60), color, clamp(on + halo, 0.0, 1.0));
	ALPHA = clamp(on + halo + 0.05, 0.0, 1.0);
}
