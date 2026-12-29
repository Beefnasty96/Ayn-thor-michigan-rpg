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
// Bullet holes and wounds: xy where on the skin's picture, z picture per meter, w size of the stain in meters.
// With w below 0 it is a gauze pad of that size taped over a wound, a dirty one if z is below 0, too. Clothes hide it.
const int MOST = 12;
uniform int wound_count = 0;
uniform vec4 wounds[MOST];

// What the player's own clothes have been through, see ClothesCare.look(). For every slot of Wardrobe.SLOTS: dirt, blood, how wet.
uniform vec4 care[12];
// Holes and patches: where on the skin's picture, picture per meter. And: which slot, 0 a hole or 1 and up the cloth of a patch, how big in meters,
// the picture of what is worn below (-1: nothing, 0 and up).
// (Only with TORN: one whose clothes are whole has no need for all this, and there are hundreds of them. See Character.show_care().)
#ifdef TORN
const int MOST_RIPS = 20;
uniform int rip_count = 0;
uniform vec4 rips[MOST_RIPS];
uniform vec4 rip_what[MOST_RIPS];
uniform vec4 patch_color[4];
#endif

// Which layer of the clothes (4095 is skin), whether it hangs free of the skin, how worn, and a number of its own.
// See Wardrobe._sew().
varying flat vec4 piece;
varying flat vec4 cared;        // dirt, blood, wet, and the slot or -1

#include "res://shaders/near.gdshaderinc"

void vertex() {
	float high = floor(COLOR.g * 255.0 + 0.5);
	float own = step(31.5, high);           // clothes that look after themselves: alpha is their slot
	high -= own * 32.0;
	float loose = step(15.5, high);
	int slot = int(COLOR.a * 255.0 / 16.0 + 0.5);
	cared = own > 0.5 ? vec4(care[min(slot, 11)].xyz, float(slot)) : vec4(0.0, 0.0, 0.0, -1.0);
	piece = vec4(floor(COLOR.r * 255.0 + 0.5) + (high - loose * 16.0) * 256.0, loose, COLOR.b, COLOR.a);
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
	vec3 cloth = texture(clothes, vec3(UV2, min(piece.x, 2047.0))).rgb;
	// Holes show the skin, so what hangs free only gets dirty.
	vec3 old = texture(wear, (piece.y > 0.5 ? UV2 : UV * 3.0) + vec2(piece.w, piece.w * 7.0)).rgb;
	float worn = piece.z;
	cloth = mix(cloth, vec3(0.115, 0.085, 0.055), smoothstep(1.0 - worn * 0.9, 1.6 - worn * 0.5, old.b) * 0.8);
	cloth = mix(cloth, vec3(0.075, 0.008, 0.007), smoothstep(1.02 - worn * 0.24, 1.08 - worn * 0.22, old.g) * 0.85);
	if (cared.w > -0.5) {
		cloth *= 1.0 - 0.45 * cared.z;
		cloth = mix(cloth, vec3(0.105, 0.075, 0.045), smoothstep(1.0 - cared.x * 1.1, 1.6 - cared.x * 0.6, old.b) * 0.80 * min(cared.x * 3.0, 1.0));
		cloth = mix(cloth, vec3(0.070, 0.007, 0.006), smoothstep(1.00 - cared.y * 0.60, 1.16 - cared.y * 0.48, old.g) * 0.88);
	}
	float bare = 0.0;
#ifdef TORN
	for (int i = 0; i < rip_count; i++) {
		if (abs(rip_what[i].x - cared.w) > 0.5) {
			continue;
		}
		vec2 d = (UV - rips[i].xy) / abs(rips[i].z);
		float big = rip_what[i].z;
		if (length(d) > big * 1.6) {
			continue;
		}
		if (rip_what[i].y < 0.5) {
			float r = length(d * vec2(1.25, 0.8)) * (1.0 + 0.22 * rough_edge(d * 0.6));
			float hole = step(r, big);
			// Pale threads around it, and dark just inside.
			cloth = mix(cloth, cloth * 1.35 + 0.03, step(r, big * 1.18));
			vec3 below = rip_what[i].w < -0.5 ? body : texture(clothes, vec3(UV2, rip_what[i].w)).rgb;
			cloth = mix(cloth, below * mix(0.75, 0.25, smoothstep(0.72, 1.0, r / big)), hole);
			bare = max(bare, hole * step(rip_what[i].w, -0.5) * step(r, big * 0.8));
		} else {
			float turn = 0.30 * sin(rips[i].x * 91.0 + rip_what[i].x * 2.0);
			d = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * d;
			vec2 q = abs(d) / big;
			float edge = max(q.x, q.y);
			vec3 stuff = patch_color[int(rip_what[i].y - 0.5)].rgb * (0.88 + 0.12 * sin(d.x * 1500.0) * sin(d.y * 1500.0));
			// A seam of pale stitches just inside its edge.
			float along = q.x > q.y ? d.y : d.x;
			float seam = step(0.80, edge) * step(edge, 0.89) * step(0.0, sin(along * 620.0));
			stuff = mix(stuff, vec3(0.62, 0.57, 0.46), seam);
			stuff = mix(stuff, vec3(0.105, 0.075, 0.045), 0.45 * cared.x);
			cloth = mix(cloth, stuff * mix(1.0, 0.55, step(0.95, edge)), step(edge, 1.0));
		}
	}
#endif
	float torn = old.r - (1.01 - worn * 0.13);
	cloth *= 1.0 - 0.55 * smoothstep(-0.05, 0.0, torn) * (1.0 - piece.y);
	float is_skin = max(step(4094.5, piece.x), step(0.0, torn) * (1.0 - piece.y) * step(0.01, worn));
	is_skin = max(is_skin, bare);
	vec3 c = mix(cloth, body, is_skin);
	float wet = cared.z * 0.5 * (1.0 - is_skin);
	for (int i = 0; i < wound_count; i++) {
		vec2 d = (UV - wounds[i].xy) / abs(wounds[i].z);
		if (wounds[i].w < 0.0) {
			vec2 off = abs(d) / -wounds[i].w;
			float pad = step(max(off.x, off.y), 1.0);
			float tape = step(off.x, 1.55) * step(0.62, off.y) * step(off.y, 0.90);
			float weave = 0.90 + 0.10 * sin(d.x * 1900.0) * sin(d.y * 1900.0);
			float old_blood = step(wounds[i].z, 0.0) * (1.0 - smoothstep(0.25, 0.85, length(off) * (1.0 + 0.2 * rough_edge(d))));
			vec3 gauze = mix(vec3(0.80, 0.78, 0.72) * weave, vec3(0.24, 0.05, 0.03), old_blood * 0.85);
			c = mix(c, gauze, pad * is_skin);
			c = mix(c, vec3(0.86, 0.80, 0.68), tape * is_skin * 0.85);
			continue;
		}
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
