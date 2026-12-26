// Surface textures: two texture arrays with one layer per material (tools/make_textures.py).
// A vertex colour's alpha is the layer, its RGB the tint.
#include "res://shaders/surfaces.gdshaderinc"

// Mixed with the palette in sRGB, so no source_color here.
uniform sampler2DArray surface_color : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_relief : filter_linear_mipmap, repeat_enable;

int layer_of(float alpha) {
	return int(alpha * 255.0 + 0.5);
}

bool between(int layer, int first, int last) {
	return layer >= first && layer <= last;
}

// Colour (sRGB) of a material, uv in meters. relief: slope to the right and up, tint mask.
// size = SURFACE[layer].xy, looked up in the vertex shader: indexing the table for every pixel
// is slow on phones.
vec3 surface_at(int layer, vec2 size, vec3 tint, vec2 uv, vec2 dx, vec2 dy, out vec3 relief) {
	// One repeat lies in the middle of the layer (tools/texel.py).
	vec2 part = min(size / SURFACE_LAYER, vec2(1.0));
	vec2 k = vec2(1.0, -1.0) * part / size;
	vec3 at = vec3(0.5 - 0.5 * part + fract(uv / size * vec2(1.0, -1.0)) * part, float(layer));
	vec3 tex = textureGrad(surface_color, at, dx * k, dy * k).rgb;
	relief = textureGrad(surface_relief, at, dx * k, dy * k).rgb;
	relief.xy = relief.xy * 2.0 - 1.0;
	return mix(tex, tint * tex * 2.0, relief.b);
}

// World directions in which uv grows, for any flat surface.
void uv_axes(vec3 n, vec3 px, vec3 py, vec2 dx, vec2 dy, out vec3 right, out vec3 up) {
	float s = dx.x * dy.y - dx.y * dy.x;
	s = s < 0.0 ? -1.0 : 1.0;
	right = normalize((px * dy.y - py * dx.y) * s + vec3(1e-7));
	up = normalize((py * dx.x - px * dy.x) * s + vec3(1e-7));
}
