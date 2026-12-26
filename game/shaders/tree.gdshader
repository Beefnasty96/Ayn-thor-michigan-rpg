// Trees, bushes and hay bales: simple shapes covered with a leaf pattern.
// COLOR = colour; COLOR.a: 1 leaves, 0.5 bark, 0.2 straw.
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/ground_tex.gdshaderinc"


varying vec3 spot;
varying vec3 side;
varying vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	spot = VERTEX;
	// Bark and straw in meters, however large the tree.
	if (COLOR.a < 0.75) spot *= vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	spot += floor(root) * 0.37;
	side = abs(NORMAL);
	// No two trees are quite the same green.
	float own = fract(sin(dot(floor(root.xz * 4.0), vec2(12.9898, 78.233))) * 437.5);
	float own2 = fract(own * 91.7);
	tint = mix(vec3(1.0), mix(vec3(0.86, 0.90, 0.88), vec3(1.18, 1.02, 0.86), own) * (0.86 + 0.22 * own2), step(0.75, COLOR.a));
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 p = side.x > side.z ? spot.zy : spot.xy;
	if (side.y > max(side.x, side.z)) p = spot.xz;
	bool leaves = COLOR.a > 0.75;
	bool straw = COLOR.a < 0.35;
	vec3 pat = ground_at(leaves ? G_FERNS : straw ? G_STUBBLE : G_CHIPS, leaves ? vec2(4.5, M_FERNS.y) : straw ? M_STUBBLE : M_CHIPS, p);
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
