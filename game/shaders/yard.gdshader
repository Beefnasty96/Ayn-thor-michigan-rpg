// What stands in front yards (YardKit). COLOR.rgb = the colour of a face, COLOR.a: how much of the tint of the single thing
// it takes (INSTANCE_CUSTOM.rgb). UV.y = meters it moves in the wind.
shader_type spatial;
render_mode cull_back, specular_disabled;

varying flat vec3 paint;

void vertex() {
	paint = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a);
	float t = TIME * 1.7 + INSTANCE_CUSTOM.w * 40.0;
	VERTEX.xz += UV.y * vec2(sin(t), cos(t * 0.8)) * 0.6;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 c = paint;
	ALBEDO = pow(c, vec3(2.2)) * 0.85;
	ROUGHNESS = 0.9;
}
