// Lit signs of malls and their stores. UV = place in the layer, UV2.x = layer of textures/mall_signs
// (tools/make_mall_signs.py). They glow, so they need neither sun nor room light.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://shaders/texel.gdshaderinc"

uniform sampler2DArray signs : filter_linear_mipmap_anisotropic, repeat_disable;

varying flat float layer;

void vertex() {
	layer = floor(UV2.x + 0.5);
}

void fragment() {
	vec3 c = textureGrad(signs, vec3(UV, layer), at_most_48(dFdx(UV), dFdx(VERTEX)), at_most_48(dFdy(UV), dFdy(VERTEX))).rgb;
	ALBEDO = pow(c, vec3(2.2)) * 0.92;
}
