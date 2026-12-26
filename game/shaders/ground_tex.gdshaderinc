// The ground textures, at most 48 pixels per foot (tools/make_ground.py). One repeat lies in the middle of each
// layer (tools/texel.py): `part` is the share of the layer it takes, uv counts repeats.
#include "res://shaders/ground_layers.gdshaderinc"

// Blended in sRGB like the rest of the palette, so no source_color here.
uniform sampler2DArray ground_color : filter_linear_mipmap_anisotropic, repeat_enable;

vec3 ground_grad(int layer, float part, vec2 uv, vec2 dx, vec2 dy) {
	return textureGrad(ground_color, vec3(0.5 - 0.5 * part + fract(uv) * part, float(layer)), dx * part, dy * part).rgb;
}

// p in meters; `size` is one of the M_ constants.
vec3 ground_at(int layer, vec2 size, vec2 p) {
	return ground_grad(layer, size.y, p / size.x, dFdx(p) / size.x, dFdy(p) / size.x);
}
