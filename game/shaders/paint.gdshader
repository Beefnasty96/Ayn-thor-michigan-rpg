// Plain painted things: vehicles (MeshKit) and ladders (RoofKit). COLOR = the paint, sRGB.
shader_type spatial;

uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float gloss = 0.3;
uniform vec3 tint : source_color = vec3(1.0);
uniform bool srgb = true;    // the colors of the mesh are, or else linear

#define SHINE gloss
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 c = !srgb ? COLOR.rgb : mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	ALBEDO = c * tint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = gloss;
}
