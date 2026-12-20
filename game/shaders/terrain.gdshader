// Terrain coloured from the ESA WorldCover land-cover grid of each tile.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform sampler2D landcover : filter_nearest, repeat_disable;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying vec3 local_pos;
varying float slope;

const int GRID = 128;

void vertex() {
	local_pos = VERTEX;
	slope = 1.0 - NORMAL.y;
}

vec3 class_color(int k) {
	if (k == 1) return vec3(0.26, 0.29, 0.16);   // tree cover (forest floor, leaf litter)
	if (k == 2) return vec3(0.33, 0.35, 0.18);   // shrubland
	if (k == 3) return vec3(0.36, 0.46, 0.20);   // grassland
	if (k == 4) return vec3(0.52, 0.48, 0.28);   // cropland
	if (k == 5) return vec3(0.36, 0.38, 0.27);   // built-up: lawns and lots
	if (k == 6) return vec3(0.80, 0.74, 0.58);   // bare ground / beach sand
	if (k == 7) return vec3(0.92, 0.94, 0.96);   // snow
	if (k == 8) return vec3(0.42, 0.38, 0.28);   // water bed (wet sand)
	if (k == 9) return vec3(0.26, 0.33, 0.20);   // wetland
	if (k == 11) return vec3(0.40, 0.42, 0.30);  // moss
	return vec3(0.35, 0.40, 0.25);
}

vec3 cell_color(ivec2 p) {
	p = clamp(p, ivec2(0), ivec2(GRID - 1));
	int code = int(texelFetch(landcover, p, 0).r * 255.0 + 0.5);
	vec3 c = class_color(code & 127);
	if (code >= 128 && (code & 127) != 8) {
		c = mix(c, vec3(0.40, 0.39, 0.35), 0.55);  // under roads / around buildings
	}
	return c;
}

void fragment() {
	vec2 t = UV * float(GRID) - 0.5;
	ivec2 i0 = ivec2(floor(t));
	vec2 f = fract(t);
	vec3 c = mix(mix(cell_color(i0), cell_color(i0 + ivec2(1, 0)), f.x),
	             mix(cell_color(i0 + ivec2(0, 1)), cell_color(i0 + ivec2(1, 1)), f.x), f.y);
	// Periods divide 1000 m so the pattern is seamless across tiles.
	float n1 = texture(detail_noise, local_pos.xz / 50.0).r;
	float n2 = texture(detail_noise, local_pos.xz / 6.25).r;
	c *= 0.78 + 0.32 * n1 + 0.18 * (n2 - 0.5);
	vec3 dirt = vec3(0.42, 0.36, 0.27) * (0.85 + 0.3 * n2);
	c = mix(c, dirt, smoothstep(0.22, 0.45, slope));
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.95;
}
