// Surface textures: a texture array with one layer per material (tools/make_textures.py), in flat colours without bumps.
// Its alpha is how much the tint applies.
// A vertex colour's alpha is the layer, its RGB the tint.
#include "res://shaders/surfaces.gdshaderinc"

// Mixed with the palette in sRGB, so no source_color here.
uniform sampler2DArray surface_color : filter_linear_mipmap_anisotropic, repeat_enable;

int layer_of(float alpha) {
	return int(alpha * 255.0 + 0.5);
}

bool between(int layer, int first, int last) {
	return layer >= first && layer <= last;
}

// Colour (sRGB) of a material, uv in meters.
// size = SURFACE[layer].xy, looked up in the vertex shader: indexing the table for every pixel
// is slow on phones.
vec3 surface_at(int layer, vec2 size, vec3 tint, vec2 uv, vec2 dx, vec2 dy) {
	// One repeat lies in the middle of the layer (tools/texel.py).
	vec2 part = min(size / SURFACE_LAYER, vec2(1.0));
	vec2 k = vec2(1.0, -1.0) * part / size;
	vec3 at = vec3(0.5 - 0.5 * part + fract(uv / size * vec2(1.0, -1.0)) * part, float(layer));
	vec4 tex = textureGrad(surface_color, at, dx * k, dy * k);
	return mix(tex.rgb, tint * tex.rgb * 2.0, tex.a);
}
