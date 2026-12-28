// The ground textures (tools/make_ground.py). Each layer is one repeat.
#include "res://shaders/ground_layers.gdshaderinc"

// Blended in sRGB like the rest of the palette, so no source_color here.
uniform sampler2DArray ground_color : filter_linear_mipmap, repeat_enable;

// Asks for sharper mipmaps than usual: seen flat, the ground would be a blur, and anisotropic filtering costs more.
const float SHARP = 0.5;

// p in meters, dx and dy how it changes from pixel to pixel.
vec3 ground_at(int layer, vec2 p, vec2 dx, vec2 dy) {
	const float K = 1.0 / GROUND_SIZE;
	return textureGrad(ground_color, vec3(p * K, float(layer)), dx * (K * SHARP), dy * (K * SHARP)).rgb;
}
