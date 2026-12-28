// Hay bales: plain facets. COLOR = colour.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/facets.gdshaderinc"
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	NORMAL = facet_normal(VERTEX);
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
