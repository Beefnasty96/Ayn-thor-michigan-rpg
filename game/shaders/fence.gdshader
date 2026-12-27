// Fence panels (FenceKit): meshes of 1 x 1, stretched here to INSTANCE_CUSTOM = (length, height, meters
// from the start of the fence, 1 at its end). UV2 = meters off the stretched place, UV = (surface layer,
// 0: the panel's own; part, + 32: INSTANCE_CUSTOM.w is how deep it is, + 16: only at the end). COLOR = tint, alpha: surface layer.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/surface_tex.gdshaderinc"
#include "res://shaders/ground_tex.gdshaderinc"


const int POST = 1;          // the grain runs up
const int RAILS = 2;         // ... or along
const int STONE_PART = 3;    // caps, concrete and iron: not in the fence's own colour
const int LEAVES = 4;
const int BOARDS = 5;

varying vec3 pos;
varying vec3 side;
varying vec3 right;
varying vec3 up;
varying flat vec3 v_tint;
varying flat int v_layer;
varying flat int v_part;
varying flat vec3 v_size;

void vertex() {
	vec2 size = INSTANCE_CUSTOM.xy;
	int part = int(UV.y + 0.5);
	if (part >= 32) {
		part -= 32;
		VERTEX.z *= INSTANCE_CUSTOM.w;
		VERTEX.xy += UV2 / size;
	} else if (part >= 16) {
		part -= 16;
		// Only the last panel of a fence has a post at its end.
		VERTEX = INSTANCE_CUSTOM.w > 0.5 ? VERTEX : vec3(0.0);
		VERTEX.xy += INSTANCE_CUSTOM.w > 0.5 ? UV2 / size : vec2(0.0);
	} else {
		VERTEX.xy += UV2 / size;
	}
	pos = vec3(VERTEX.xy * size, VERTEX.z);
	pos.x += INSTANCE_CUSTOM.z;
	side = abs(NORMAL);
	v_part = part;
	v_layer = UV.x < 0.5 ? int(COLOR.a * 255.0 + 0.5) : int(UV.x + 0.5);
	v_tint = COLOR.rgb;
	if (part == STONE_PART) {
		v_tint = v_layer == S_CONCRETE_OLD ? vec3(0.62, 0.61, 0.58) : vec3(0.16, 0.16, 0.17);
	}
	v_size = SURFACE[v_layer];
	mat3 m = mat3(MODELVIEW_MATRIX);
	vec3 along = side.x > max(side.y, side.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 rise = side.y > max(side.x, side.z) ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	right = normalize(m * along);
	up = normalize(m * rise);
}

#define SHINE 0.25
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 uv = side.z > max(side.x, side.y) ? pos.xy : side.x > side.y ? pos.zy : pos.xz;
	vec3 c;
	float rough = v_size.z;
	if (v_part == LEAVES) {
		vec3 pat = ground_at(G_FERNS, M_FERNS, uv);
		float l = dot(pat, vec3(0.30, 0.59, 0.11)) * 2.84;
		c = v_tint * (0.22 + 0.78 * l) * (0.55 + 0.45 * smoothstep(0.0, 0.9, pos.y));
		NORMAL = normalize(NORMAL + 0.35 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		rough = 1.0;
	} else {
		if (v_part == POST) uv = uv.yx;
		vec3 relief;
		c = surface_at(v_layer, v_size.xy, v_tint, uv, dFdx(uv), dFdy(uv), relief);
		if (v_part == BOARDS && v_layer == S_F_PLASTIC) {
			// Tongue and groove.
			float w = fwidth(uv.x);
			float groove = abs(fract(uv.x / 0.15) - 0.5) * 0.15;
			c *= 1.0 - 0.30 * (1.0 - smoothstep(0.004, 0.004 + w, 0.075 - groove)) * clamp(0.02 / w, 0.0, 1.0);
		}
		NORMAL = normalize(NORMAL - (relief.x * right + relief.y * up) * 0.55);
		// Dirt and splashes near the ground.
		c *= mix(0.68, 1.0, smoothstep(-0.05, 0.30, pos.y));
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 0.85;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
