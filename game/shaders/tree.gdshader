// Trees near the player (game/scripts/tree_models.gd): trunk, limbs and solid lumps of leaves, every facet in one colour.
// STAYS: a tree with a tree house, which is a model from afar too.
// COLOR.rgb = the colour (sRGB), .a = how far it moves in the wind. UV = how light it is there, when it moves.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/tree_light.gdshaderinc"

instance uniform float own = 0.5;

varying vec3 at;
varying flat vec3 paint;
varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	paint = pow(COLOR.rgb, vec3(2.2)) * (COLOR.a > 0.0 ? tree_tint(own) : vec3(1.0));
	shade = UV.x;
	float t = TIME * 1.7 + root.x * 0.13 + root.z * 0.09;
	float gust = 0.55 + 0.45 * sin(t * 0.31);
	VERTEX += vec3(sin(t + UV.y * 9.0), 0.5 * sin(t * 1.9 + UV.y * 21.0), cos(t * 0.83 + UV.y * 14.0)) * COLOR.a * 0.12 * gust;
#ifndef STAYS
	// From here on it is drawn by tree_far.gdshader.
	if (distance(root, CAMERA_POSITION_WORLD) > tree_near) VERTEX = vec3(0.0);
#endif
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view = at - CAMERA_POSITION_WORLD;
	ALBEDO = paint * tree_light(facet_of(at, view), shade);
}
