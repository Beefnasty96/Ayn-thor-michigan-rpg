// The ground: flat triangles in the colour of what the ground is there (game/scripts/ground_paint.gd), without textures.
// `colors` has a pixel per cell of the tile, sRGB; its alpha says whether it has rows: 0 none, 0.5 north to south, 1 east to west.
// With DUG defined: the patches where somebody dug (digs.gd). COLOR = how much was dug here, daylight, depth
// below the old ground / 8 m, and 0 for the concrete foundations of houses.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://shaders/ground_layers.gdshaderinc"
#include "res://shaders/facets.gdshaderinc"

uniform sampler2D colors : filter_linear_mipmap, repeat_disable;

const float SIDE = 2.5;

varying vec3 local_pos;
#ifdef DUG
varying vec4 dug;
#endif

void vertex() {
	local_pos = VERTEX;
#ifdef DUG
	dug = COLOR;
#endif
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = local_pos.xz;
	float wide = max(length(dFdx(p)), length(dFdy(p)));      // meters per pixel
	float close = 1.0 - smoothstep(0.25, 1.0, wide);         // far away the triangles are too small to be drawn one by one
	vec3 f = facet(p, SIDE);
	vec4 ground = textureGrad(colors, mix(p, f.xy, close) / 1000.0, dFdx(UV), dFdy(UV));
	vec3 c = ground.rgb * (1.0 + (f.z - 0.5) * 0.13 * close);
	if (ground.a > 0.4) {
		// Furrows.
		float x = (ground.a > 0.75 ? p.y : p.x) / 0.8;
		c *= 1.0 - 0.22 * step(0.5, fract(x)) * (1.0 - smoothstep(0.05, 0.25, wide));
	}
	NORMAL = facet_normal(VERTEX);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (up.y < 0.74) c = C_DIRT * (0.95 + 0.1 * f.z);         // too steep for plants
#ifdef DUG
	if (dug.a < 0.5) {
		c = vec3(0.50, 0.49, 0.46);
	} else if (dug.r > 0.42) {
		// Dark topsoil, brown clay under it, then paler sand and gravel.
		float depth = dug.b * 8.0 + (f.z - 0.5) * 0.3;
		c = depth < 0.32 ? vec3(0.27, 0.20, 0.14) : depth < 3.0 ? vec3(0.44, 0.32, 0.21) : vec3(0.60, 0.51, 0.37);
		c *= 0.94 + 0.12 * f.z;
	}
	AO = dug.g;
	AO_LIGHT_AFFECT = 0.0;
#endif
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
