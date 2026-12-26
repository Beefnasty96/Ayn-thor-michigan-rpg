// Hay bales: straw in meters, however large the bale. COLOR = colour.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/ground_tex.gdshaderinc"

varying vec3 spot;
varying vec3 side;

void vertex() {
	spot = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) + floor(MODEL_MATRIX[3].xyz) * 0.37;
	side = abs(NORMAL);
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = side.x > side.z ? spot.zy : spot.xy;
	if (side.y > max(side.x, side.z)) p = spot.xz;
	float l = dot(ground_at(G_STUBBLE, M_STUBBLE, p), vec3(0.30, 0.59, 0.11)) * 2.19;
	ALBEDO = pow(COLOR.rgb * (0.25 + 0.75 * l), vec3(2.2));
	ROUGHNESS = 1.0;
}
