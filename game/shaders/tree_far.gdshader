// Trees farther away than tree_near: a trunk and a crown of five rings (TreeModels.far_mesh), as tall and wide as the
// model there would be. No pictures and nothing see-through, so what stands behind is never drawn. They also cast
// the shadows of the near ones.
// UV, UV2.x = (ring of the crown, or 5 and 6 for the foot and the top of the trunk; share of a turn; 0 on the axis).
// INSTANCE_CUSTOM = model, size, how far the place lies below the foot, its own shade of green (+ 2: casts no shadow,
// + 4: stands below other trees and is not drawn far away, where nobody would see it).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/tree_light.gdshaderinc"

// A row per model: 5 rings (height, radius, middle x and z), leaves and radius of the trunk, wood and its height.
uniform sampler2D crowns : filter_nearest, repeat_disable;

const float SMALL_VIEW = 110.0;

varying vec3 at;
varying flat vec3 paint;
varying float shade;

void vertex() {
	vec3 mark = vec3(UV, UV2.x);
	int part = int(mark.x + 0.5);
	int k = int(INSTANCE_CUSTOM.x + 0.5);
	float size = INSTANCE_CUSTOM.y;
	float own = fract(INSTANCE_CUSTOM.w);
	vec3 root = MODEL_MATRIX[3].xyz + vec3(0.0, INSTANCE_CUSTOM.z, 0.0);
	float d = distance(root, CAMERA_POSITION_WORLD);
	bool small = INSTANCE_CUSTOM.w > 3.5;
	if (IN_SHADOW_PASS ? INSTANCE_CUSTOM.w > 1.5 : d <= tree_near || small && d > SMALL_VIEW) {
		VERTEX = root;                  // nothing to draw, or a model stands there
	} else {
		vec4 leaves = texelFetch(crowns, ivec2(5, k), 0);
		vec4 wood = texelFetch(crowns, ivec2(6, k), 0);
		float turn = mark.y * TAU;
		vec3 p;
		if (part < 5) {
			vec4 ring = texelFetch(crowns, ivec2(part, k), 0);
			// No two crowns have the same corners.
			float bump = fract(sin(dot(vec2(mark.y * 5.0 + float(part) * 7.0, own * 91.0), vec2(12.9898, 78.233))) * 437.58);
			turn += float(part) * 0.63;
			float r = ring.y * mark.z * (0.88 + 0.30 * bump);
			p = vec3(ring.z + cos(turn) * r, ring.x, ring.w + sin(turn) * r);
			paint = leaves.rgb;
			// Below the crowns it is darker.
			shade = part == 0 ? 0.62 : part == 1 ? 0.80 : part == 2 ? 0.92 : 1.0;
		} else {
			float r = leaves.a * (part == 5 ? 1.0 : 0.55);
			vec4 ring = texelFetch(crowns, ivec2(2, k), 0);
			p = vec3(cos(turn) * r, part == 5 ? -0.25 : wood.a, sin(turn) * r);
			if (part == 6) p.xz += ring.zw;
			paint = wood.rgb;
			shade = part == 5 ? 0.62 : 0.72;
		}
		paint = pow(paint, vec3(2.2)) * (part < 5 ? tree_tint(own) : vec3(1.0));
		if (small) p.y *= 1.0 - smoothstep(SMALL_VIEW * 0.7, SMALL_VIEW, d);
		float a = own * TAU;
		VERTEX = root + size * vec3(p.x * cos(a) + p.z * sin(a), p.y, p.z * cos(a) - p.x * sin(a));
	}
	at = VERTEX;
}

void fragment() {
	vec3 view = at - CAMERA_POSITION_WORLD;
	ALBEDO = paint * tree_light(facet_of(at, view), shade);
}
