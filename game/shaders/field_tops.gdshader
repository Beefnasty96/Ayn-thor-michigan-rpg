// Tall crops from far away (game/scripts/field_tops.gd). COLOR.rgb = half the tint, COLOR.a = height above the
// ground / 4 m, UV = meters across and along the rows, UV2 = the ground texture and how far its rows are apart.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/ground_tex.gdshaderinc"

uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;

varying flat vec2 look;
varying vec2 place;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The plants around the player stand here instead (GroundCover.CROP_VIEW).
	float up = smoothstep(20.0, 43.0, distance(at, CAMERA_POSITION_WORLD));
	VERTEX.y -= (1.0 - up) * (COLOR.a * 4.0 + 0.4);
	look = UV2;
	place = VERTEX.xz;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	int layer = int(look.x + 0.5);
	vec2 p = UV / 4.0;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	// Twice, the second time between the rows: from above one sees no soil.
	vec3 c = ground_grad(layer, 1.0, p, dx, dy);
	vec3 c2 = ground_grad(layer, 1.0, p + vec2(look.y * 0.125, 0.37), dx, dy);
	c = max(c, c2);
	float n1 = texture(detail_noise, place / 50.0).r;
	float n3 = texture(detail_noise, place / 250.0).r;
	c *= COLOR.rgb * 2.0 * (0.80 + 0.22 * n1 + 0.18 * n3);
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
