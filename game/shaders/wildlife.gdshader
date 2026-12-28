// Animals: hundreds of corners each, all of a kind drawn in one go. `moves` holds where every bone is in every frame of
// every move (tools/wildlife/build.py): three points per bone side by side, one row per frame. Every triangle is lit as the
// flat facet it is, like people and zombies.
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;

uniform sampler2D moves : filter_nearest, repeat_disable;

varying vec3 coat;

#include "near.gdshaderinc"

mat4 bone(int b, float row) {
	int top = textureSize(moves, 0).y - 1;
	int r = min(int(row), top);
	int s = min(r + 1, top);
	float k = row - floor(row);
	vec4 x = mix(texelFetch(moves, ivec2(b, r), 0), texelFetch(moves, ivec2(b, s), 0), k);
	vec4 y = mix(texelFetch(moves, ivec2(b + 1, r), 0), texelFetch(moves, ivec2(b + 1, s), 0), k);
	vec4 z = mix(texelFetch(moves, ivec2(b + 2, r), 0), texelFetch(moves, ivec2(b + 2, s), 0), k);
	return transpose(mat4(x, y, z, vec4(0.0, 0.0, 0.0, 1.0)));
}

// INSTANCE_CUSTOM: the row it is at, the row of the move before, how much of the new move there is, light or dark.
void vertex() {
	int a = int(CUSTOM0.x + 0.5) * 3;
	int b = int(CUSTOM0.y + 0.5) * 3;
	mat4 m = bone(a, INSTANCE_CUSTOM.x) * CUSTOM0.z;
	if (CUSTOM0.w > 0.004) {
		m += bone(b, INSTANCE_CUSTOM.x) * CUSTOM0.w;
	}
	if (INSTANCE_CUSTOM.z < 0.996) {
		mat4 o = bone(a, INSTANCE_CUSTOM.y) * CUSTOM0.z + bone(b, INSTANCE_CUSTOM.y) * CUSTOM0.w;
		m = m * INSTANCE_CUSTOM.z + o * (1.0 - INSTANCE_CUSTOM.z);
	}
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = mat3(m) * NORMAL;
	coat = pow(COLOR.rgb, vec3(2.2)) * INSTANCE_CUSTOM.w;
}

#define WRAP
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 flat_side = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(flat_side, VIEW) < 0.0 ? -flat_side : flat_side;
	ALBEDO = coat;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	AO = daylight;
}
