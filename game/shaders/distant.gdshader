// Land miles away (game/scripts/distant_land.gd): one color per point, no textures.
// COLOR.rgb = color (sRGB), COLOR.a = 1 for the ground, 0 for water and buildings.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled, shadows_disabled;

void vertex() {
	// That far away the depth buffer of a phone only tells things apart that are 100 m from each other, and the ground is coarse:
	// what is on it is drawn as if a little nearer. (Depth runs from 1, near, to 0, far.)
	vec4 at = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	at.z *= COLOR.a > 0.5 ? 1.0 : 1.015;
	POSITION = at;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
