// The ground. Every cell of the tile's `layers` grid names a texture (game/scripts/ground_paint.gd);
// they meet in a crisp, uneven line. Far away only the colour is drawn.
// With DISTANT defined: tiles that are not near, only the colour.
// With DUG defined: the patches where somebody dug (digs.gd). COLOR = how much was dug here, daylight, depth
// below the old ground / 8 m, and 0 for the concrete foundations of houses.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://shaders/ground_tex.gdshaderinc"
#include "res://shaders/facets.gdshaderinc"

uniform sampler2D layers : filter_linear_mipmap, repeat_disable;      // rgb: colour from afar (sRGB), alpha: number of the texture
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 rows = vec4(1.0, 0.0, 0.0, 0.0);                         // FarmData.across()

const float FAR = 0.8;                  // meters per pixel
const vec3 DIRT = vec3(0.44, 0.35, 0.26);

varying vec3 local_pos;
varying vec3 up;
#ifdef DUG
varying vec4 dug;
#endif

void vertex() {
	local_pos = VERTEX;
	up = NORMAL;
#ifdef DUG
	dug = COLOR;
#endif
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = local_pos.xz;
#ifdef DISTANT
	vec3 c = up.y < 0.76 ? DIRT : texture(layers, UV).rgb;
#else
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 side = vec2(p.x + p.y, local_pos.y);
	vec2 sx = dFdx(side);
	vec2 sy = dFdy(side);
	vec3 c = texture(layers, UV).rgb;
	if (max(dot(dx, dx), dot(dy, dy)) < FAR * FAR) {
		// The period divides 1000 m so the pattern is seamless across tiles.
		float n = textureGrad(detail_noise, p / 12.5, dx / 12.5, dy / 12.5).r;
		int cells = textureSize(layers, 0).x;
		ivec2 cell = clamp(ivec2(UV * float(cells) + (n - 0.5) * vec2(1.1, -1.1)), ivec2(0), ivec2(cells - 1));
		int code = int(texelFetch(layers, cell, 0).a * 255.0 + 0.5);
		if (up.y < 0.76) {
			// Too steep for plants: bare earth, seen from the side.
			code = G_DIRT;
			p = side;
			dx = sx;
			dy = sy;
		} else {
			if (in_rows(code & 63)) {
				mat2 turn = mat2(vec2(rows.x, rows.y), vec2(-rows.y, rows.x));
				p = turn * p + rows.zw;
				dx = turn * dx;
				dy = turn * dy;
			}
			if (code >= 64) {
				p = p.yx;
				dx = dx.yx;
				dy = dy.yx;
			}
		}
		c = ground_at(code & 63, p, dx, dy) * (0.90 + 0.20 * n);
	}
#endif
#ifdef DUG
	if (dug.a < 0.5) {
		c = vec3(0.50, 0.49, 0.46);
	} else if (dug.r > 0.42) {
		// Dark topsoil, brown clay under it, then paler sand and gravel: plain facets.
		float own = facet(local_pos.xz, 1.25).z;
		float depth = dug.b * 8.0 + (own - 0.5) * 0.3;
		c = depth < 0.32 ? vec3(0.27, 0.20, 0.14) : depth < 3.0 ? vec3(0.44, 0.32, 0.21) : vec3(0.60, 0.51, 0.37);
		c *= 0.94 + 0.12 * own;
		NORMAL = facet_normal(VERTEX);
	}
	AO = dug.g;
	AO_LIGHT_AFFECT = 0.0;
#endif
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
