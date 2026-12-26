// Trees farther away than tree_near: a picture of the model on a strip that turns to the camera. In the shadow map
// it turns to the sun instead, and stands there for the near trees too.
// INSTANCE_CUSTOM = model, how wide the strip is at four heights (two packed numbers), its own shade of green (+ 2: casts no shadow,
// + 4: stands below other trees and is not drawn far away, where nobody would see it).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/tree_light.gdshaderinc"

uniform sampler2DArray pictures : source_color, filter_linear_mipmap, repeat_disable;

const float SMALL_VIEW = 110.0;
const vec2 CELL = vec2(1.0 / 16.0, 1.0 / 10.0);

varying vec3 light_;
varying vec3 pic;
varying vec2 cut;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float half_ = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	int row = VERTEX_ID / 2;
	float side = (VERTEX_ID & 1) == 1 ? 1.0 : -1.0;
	int packed = int((row < 2 ? INSTANCE_CUSTOM.y : INSTANCE_CUSTOM.z) + 0.5);
	float wide = float((row & 1) == 0 ? packed >> 4 : packed & 15) / 15.0;
	float up = float(row) / 3.0;

	vec3 to_eye;
	float d = 0.0;
	if (IN_SHADOW_PASS) {
		to_eye = INV_VIEW_MATRIX[2].xyz;
		// A little behind the tree, or the tree would stand in its own shadow.
		root -= to_eye * (0.5 + 0.35 * half_);
	} else {
		to_eye = CAMERA_POSITION_WORLD - (root + vec3(0.0, tall * 0.5, 0.0));
		d = distance(root, CAMERA_POSITION_WORLD);
		to_eye /= max(length(to_eye), 0.01);
	}
	vec3 right = normalize(vec3(to_eye.z, 0.0, -to_eye.x) + vec3(1e-5, 0.0, 0.0));
	// Seen from high above, the strip leans back.
	vec3 rise = normalize(mix(vec3(0.0, 1.0, 0.0), cross(to_eye, right), IN_SHADOW_PASS ? 0.0 : 0.55 * smoothstep(0.35, 0.9, abs(to_eye.y))));
	bool small = INSTANCE_CUSTOM.w > 3.5;
	if (small) tall *= 1.0 - smoothstep(SMALL_VIEW * 0.7, SMALL_VIEW, d);
	if (IN_SHADOW_PASS ? INSTANCE_CUSTOM.w > 1.5 : d < tree_near - FADE || small && d > SMALL_VIEW) {
		VERTEX = root;                  // nothing to draw, or a model stands there
	} else {
		VERTEX = root + right * (side * wide * half_) + rise * (up * tall);
	}
	// Lit like a ball: the middle of the crown faces the camera, its edges look sideways.
	vec3 facing = normalize(vec3(to_eye.x, 0.0, to_eye.z) + vec3(1e-5, 0.0, 0.0));
	vec3 n = normalize(right * (side * 0.85) + facing * 0.55 + vec3(0.0, (up - 0.45) * 1.1 + 0.20, 0.0));
	// Below the crowns it is darker.
	light_ = tree_light(n, row == 0 ? 0.60 : row == 1 ? 0.90 : 1.0, -to_eye) * tree_tint(fract(INSTANCE_CUSTOM.w));
	int k = int(INSTANCE_CUSTOM.x + 0.5);
	pic = vec3((vec2(float(k % 16), float((k / 16) % 10)) + vec2(0.5 + 0.5 * side * wide, 1.0 - up)) * CELL, float(k / 160));
	cut = vec2(mix(0.45, 0.30, clamp(d / 300.0, 0.0, 1.0)), smoothstep(tree_near - FADE, tree_near, d));
	if (IN_SHADOW_PASS) cut = vec2(0.4, 1.0);
}

void fragment() {
	vec4 c = texture(pictures, pic);
	if (c.a < cut.x || (cut.y < 1.0 && tree_grain(FRAGCOORD.xy) >= cut.y)) discard;
	ALBEDO = c.rgb * light_;
}
