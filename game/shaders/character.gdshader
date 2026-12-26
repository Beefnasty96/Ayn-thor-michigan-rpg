// People and zombies with their clothes, all in one: the skin's painted picture and small pictures of the clothes,
// lit softly. Also draws both sides, for hair and open jackets.
// Every triangle is lit as the flat facet it is. That is worked out here, so that the models can share their
// corners between triangles: a third of the corners to move with the bones.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2DArray clothes : source_color, filter_linear_mipmap, repeat_enable;
// How clothes get old: red says where they tear, green where blood dried, blue where dirt sticks. All values equally often.
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
// Bullet holes: xy where on the skin's picture, z picture per meter, w size of the stain in meters.
const int MOST = 12;
uniform int wound_count = 0;
uniform vec4 wounds[MOST];

// Which layer of the clothes (1023 is skin), whether it hangs free of the skin, how worn, and a number of its own.
// See Wardrobe._sew().
varying flat vec4 piece;

#include "near.gdshaderinc"

void vertex() {
	float high = floor(COLOR.g * 255.0 + 0.5);
	float loose = step(3.5, high);
	piece = vec4(floor(COLOR.r * 255.0 + 0.5) + (high - loose * 4.0) * 256.0, loose, COLOR.b, COLOR.a);
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

float rough_edge(vec2 p) {
	return sin(p.x * 310.0 + sin(p.y * 270.0) * 2.0) * sin(p.y * 350.0 + sin(p.x * 230.0) * 2.0);
}

varying float shine;            // SPECULAR, for the sun
#define SHINE shine
#define WRAP
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 body = texture(skin, UV).rgb;
	vec3 cloth = texture(clothes, vec3(UV2, min(piece.x, 1022.0))).rgb;
	// Holes show the skin, so what hangs free only gets dirty.
	vec3 old = texture(wear, (piece.y > 0.5 ? UV2 : UV * 3.0) + vec2(piece.w, piece.w * 7.0)).rgb;
	float worn = piece.z;
	cloth = mix(cloth, vec3(0.115, 0.085, 0.055), smoothstep(1.0 - worn * 0.9, 1.6 - worn * 0.5, old.b) * 0.8);
	cloth = mix(cloth, vec3(0.075, 0.008, 0.007), smoothstep(1.02 - worn * 0.24, 1.08 - worn * 0.22, old.g) * 0.85);
	float torn = old.r - (1.01 - worn * 0.13);
	cloth *= 1.0 - 0.55 * smoothstep(-0.05, 0.0, torn) * (1.0 - piece.y);
	float is_skin = max(step(1022.5, piece.x), step(0.0, torn) * (1.0 - piece.y) * step(0.01, worn));
	vec3 c = mix(cloth, body, is_skin);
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
	shine = SPECULAR;
	AO = daylight;
}
