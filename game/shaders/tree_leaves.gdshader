// Branch tips of trees near the player (game/scripts/tree_models.gd).
// STAYS: a tree with a tree house, which is a model from afar too.
// COLOR.r = how light it is there, .g = how far it moves in the wind, .b = when. UV2.x = which picture.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tree_light.gdshaderinc"

uniform sampler2DArray leaves : source_color, filter_linear_mipmap, repeat_disable;
instance uniform float own = 0.5;

varying vec3 light_;
varying vec3 pic;               // UV and picture
varying vec2 cut;               // what is thinner than this is a gap, and how much of the tree has turned into a picture

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view = at - CAMERA_POSITION_WORLD;
	float d = length(view);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	light_ = tree_light(n, COLOR.r, view / d) * tree_tint(own);
	pic = vec3(UV, UV2.x);
	// Coarser mipmaps are thinner: the limit goes down with them.
	cut = vec2(mix(0.50, 0.26, clamp(d / 40.0, 0.0, 1.0)), smoothstep(tree_near - FADE, tree_near, distance(root, CAMERA_POSITION_WORLD)));
#ifdef STAYS
	cut.y = 0.0;
#endif
	float t = TIME * 1.7 + root.x * 0.13 + root.z * 0.09;
	float gust = 0.55 + 0.45 * sin(t * 0.31);
	VERTEX += vec3(sin(t + COLOR.b * 9.0), 0.5 * sin(t * 1.9 + COLOR.b * 21.0), cos(t * 0.83 + COLOR.b * 14.0)) * COLOR.g * 0.09 * gust;
}

void fragment() {
	// Whoever pushes through a tree sees past the leaves right in front of the eyes.
	float grain = tree_grain(FRAGCOORD.xy);
	if (grain >= smoothstep(0.3, 1.3, -VERTEX.z)) discard;
	vec4 c = texture(leaves, pic);
	if (c.a < cut.x || (cut.y > 0.0 && grain < cut.y)) discard;
	ALBEDO = c.rgb * light_;
}
