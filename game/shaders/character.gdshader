// People and zombies: the painted texture, lit softly. Also draws both sides, for hair.
// Every triangle is lit as the flat facet it is. That is worked out here, so that the models can share their
// corners between triangles: a third of the corners to move with the bones.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

uniform sampler2D skin : source_color, filter_linear_mipmap;
// Bullet holes: xy where on the texture, z texture per meter, w size of the stain in meters.
const int MOST = 12;
uniform int wound_count = 0;
uniform vec4 wounds[MOST];

#include "near.gdshaderinc"

void vertex() {
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

float rough_edge(vec2 p) {
	return sin(p.x * 310.0 + sin(p.y * 270.0) * 2.0) * sin(p.y * 350.0 + sin(p.x * 230.0) * 2.0);
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float wet = 0.0;
	for (int i = 0; i < wound_count; i++) {
		vec2 d = (UV - wounds[i].xy) / wounds[i].z;
		float r = length(d) * (1.0 + 0.28 * rough_edge(d));
		float stain = 1.0 - smoothstep(wounds[i].w * 0.45, wounds[i].w, r);
		c = mix(c, vec3(0.17, 0.012, 0.012), stain * 0.88);
		c = mix(c, vec3(0.018, 0.002, 0.002), 1.0 - smoothstep(0.005, 0.009, r));
		wet = max(wet, stain);
	}
	vec3 flat_side = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(flat_side, VIEW) < 0.0 ? -flat_side : flat_side;
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.35, wet);
	SPECULAR = mix(0.15, 0.4, wet);
	AO = daylight;
}
