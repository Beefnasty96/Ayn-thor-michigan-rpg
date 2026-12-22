// Trees, bushes and hay bales: simple shapes covered with a leaf pattern.
// COLOR = colour; COLOR.a: 1 leaves, 0.5 bark, 0.2 straw.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/ground_layers.gdshaderinc"

uniform sampler2DArray ground_color : filter_linear_mipmap, repeat_enable;

varying vec3 spot;
varying vec3 side;
varying vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	spot = VERTEX + floor(root) * 0.37;
	side = abs(NORMAL);
	// No two trees are quite the same green.
	float own = fract(sin(dot(floor(root.xz * 4.0), vec2(12.9898, 78.233))) * 437.5);
	float own2 = fract(own * 91.7);
	tint = mix(vec3(1.0), mix(vec3(0.86, 0.90, 0.88), vec3(1.18, 1.02, 0.86), own) * (0.86 + 0.22 * own2), step(0.75, COLOR.a));
}

void fragment() {
	vec2 p = side.x > side.z ? spot.zy : spot.xy;
	if (side.y > max(side.x, side.z)) p = spot.xz;
	bool leaves = COLOR.a > 0.75;
	bool straw = COLOR.a < 0.35;
	float layer = leaves ? float(G_FERNS) : straw ? float(G_STUBBLE) : float(G_CHIPS);
	vec3 pat = texture(ground_color, vec3(p * (leaves ? 0.22 : straw ? 0.5 : 0.9), layer)).rgb;
	float l = dot(pat, vec3(0.30, 0.59, 0.11)) * (leaves ? 2.84 : straw ? 2.19 : 2.51);
	vec3 c = COLOR.rgb * tint * (0.25 + 0.75 * l);
	if (leaves) c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 0.82);
	ALBEDO = pow(c, vec3(2.2));
	if (leaves) {
		// Light comes through a crown: its shadow side is not black.
		NORMAL = normalize(NORMAL + 0.55 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
	ROUGHNESS = 1.0;
}
