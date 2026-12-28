// What stands in front yards (YardKit). COLOR.rgb = the colour of a face, COLOR.a: how much of the tint of the single thing
// it takes (INSTANCE_CUSTOM.rgb). UV = (1 for clipped leaves, meters it moves in the wind).
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://shaders/facets.gdshaderinc"

varying flat vec3 paint;
varying flat float leaf;
varying vec3 pos;
varying flat vec3 side;

void vertex() {
	paint = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a);
	leaf = UV.x;
	pos = VERTEX + vec3(INSTANCE_CUSTOM.w * 20.0);
	side = abs(NORMAL);
	float t = TIME * 1.7 + INSTANCE_CUSTOM.w * 40.0;
	VERTEX.xz += UV.y * vec2(sin(t), cos(t * 0.8)) * 0.6;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 c = paint;
	if (leaf > 0.5) {
		// A clipped shrub: facets of leaves, as on hedges, darker below.
		vec2 uv = side.z > max(side.x, side.y) ? pos.xy : side.x > side.y ? pos.zy : pos.xz;
		c *= 0.62 + 0.50 * facet(uv, 0.13).z;
		NORMAL = normalize(NORMAL + 0.35 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
	ALBEDO = pow(c, vec3(2.2)) * 0.85;
	ROUGHNESS = 0.9;
}
