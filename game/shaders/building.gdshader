// Buildings from outside. COLOR.rgb = tint (sRGB), COLOR.a = material (surface_tex.gdshaderinc,
// chosen by scripts/building_finish.gd). UV = meters; plain parts under the eaves have UV = -1.
// Windows: see facade.gdshaderinc. Buildings whose inside is built (open_ids) get real
// holes to look through; the others show a painted room behind reflecting glass.
// WorldAssets also makes a copy with SOLID defined, without the holes, for distant tiles:
// a shader that can't discard lets the GPU skip hidden buildings.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/facade.gdshaderinc"
#include "res://shaders/surface_tex.gdshaderinc"

// Packed, because phones have room for few varyings: with one too many Godot throws the whole shader away and
// everything it draws turns white (tools/check_shaders.py).
varying flat ivec4 v_kind;            // packed, layer, base, slot
varying flat vec4 v_house;            // storey, top, skirt, id
varying flat vec4 v_wall;             // SURFACE[v_layer], open
varying flat vec3 v_base_surface;
#define v_packed v_kind.x
#define v_layer v_kind.y
#define v_base v_kind.z               // foundation
#define v_slot v_kind.w
#define v_storey v_house.x
#define v_top v_house.y
#define v_skirt v_house.z
#define v_id v_house.w
#define v_surface v_wall.xyz
#define v_open v_wall.w               // storeys with an inside to look into
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	float id = CUSTOM0.z;
	int layer = layer_of(COLOR.a);
	float r = hash3(mod(id, 977.0), 6.0, 1.0);
	int base = r < 0.45 ? S_CMU : (r < 0.80 ? S_CONCRETE_OLD : S_FIELDSTONE);
	int slot = slot_of(id);
	v_kind = ivec4(int(CUSTOM0.y + 0.5), layer, base, slot);
	v_house = vec4(max(CUSTOM0.x, 0.5), floor(CUSTOM0.w / 1024.0) * 0.05, mod(CUSTOM0.w, 1024.0) * 0.05, id);
	v_wall = vec4(SURFACE[layer], slot >= 0 ? open_ids[slot].y : 0.0);
	v_base_surface = SURFACE[base];
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// Smooth random patches, 0..1.
float patches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash3(i.x, i.y, 1.0), hash3(i.x + 1.0, i.y, 1.0), f.x),
		mix(hash3(i.x, i.y + 1.0, 1.0), hash3(i.x + 1.0, i.y + 1.0, 1.0), f.x), f.y);
}

// Painted woodwork and shutters.
vec3 paint(float r) {
	if (r < 0.14) return vec3(0.13, 0.19, 0.17);
	if (r < 0.28) return vec3(0.18, 0.20, 0.29);
	if (r < 0.44) return vec3(0.12, 0.12, 0.13);
	if (r < 0.56) return vec3(0.38, 0.13, 0.12);
	if (r < 0.68) return vec3(0.33, 0.25, 0.20);
	if (r < 0.80) return vec3(0.36, 0.42, 0.38);
	if (r < 0.90) return vec3(0.34, 0.42, 0.52);
	return vec3(0.84, 0.83, 0.79);
}

varying float shine;            // SPECULAR, for the sun
#define SHINE shine
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float up = UV.y + v_skirt;
	bool roof = between(v_layer, ROOF_FIRST, ROOF_LAST);
	bool plain = v_layer == 0;                                        // under the eaves
	bool wall = !roof && !plain;
	float own = mod(v_id, 977.0);
	int layer = v_layer;
	vec3 material = v_surface;
	vec3 tint = COLOR.rgb;
	if (wall && up < -0.02) {
		layer = v_base;
		material = v_base_surface;
		tint = vec3(0.52, 0.51, 0.49);
	}
	vec3 relief;
	vec3 c = surface_at(layer, material.xy, tint, UV + vec2(floor(hash3(own, 3.0, 1.0) * 9.0) * 0.61, 0.0), dx, dy, relief);
	float rough = material.z;
	float spec = rough < 0.6 ? 0.4 : 0.15;
	vec3 glow = vec3(0.0);
#ifndef SOLID
	if (!plain) c *= 0.93 + 0.14 * patches(UV * 0.27 + own);         // weather
#endif
	if (wall) {
		// Fade fine patterns out with distance so they don't shimmer.
		float detail = 1.0 - smoothstep(0.02, 0.06, abs(dx.x) + abs(dx.y) + abs(dy.x) + abs(dy.y));
		float seg = UV2.y < 0.0 ? -UV2.y : float(v_packed >> 16) * UV2.y + 1.0;
		float corner = min(UV.x, seg - UV.x);
		bool siding = between(v_layer, SIDING_FIRST, SIDING_LAST) && v_layer != S_LOGS && v_layer != S_BARN_BOARD
				&& v_layer != S_HEWN_LOGS && v_layer != S_WOOD_SLATS && v_layer != S_CEDAR_BOARDS;
		bool masonry = between(v_layer, MASONRY_FIRST, MASONRY_LAST);
		float r = hash3(own, 4.0, 1.0);
		vec3 white = r < 0.62 ? vec3(0.90, 0.90, 0.87) : (r < 0.80 ? vec3(0.84, 0.79, 0.68) : (r < 0.92 ? vec3(0.24, 0.21, 0.19) : COLOR.rgb * 0.75));
		vec3 stone = r < 0.5 ? vec3(0.70, 0.67, 0.61) : (r < 0.8 ? vec3(0.60, 0.57, 0.52) : COLOR.rgb * 0.8);
		vec3 trim = siding ? white : (masonry ? stone : COLOR.rgb * 0.82);
		// Corner boards, eaves board or cornice, and grime near the ground.
		float board = siding && up > -0.02 ? step(corner, 0.11) : 0.0;
		board = max(board, step(v_top - UV.y, siding ? 0.2 : 0.3));
		c = mix(c, trim, board);
		relief.xy *= 1.0 - board;
		if (masonry) c *= 1.0 - 0.25 * step(abs(v_top - UV.y - 0.34), 0.04);
		if (up >= -0.02) c *= 0.88 + 0.12 * smoothstep(0.0, 0.7, up);

		Win w = find_window(UV, UV2, v_storey, v_packed, v_top);
		if (w.style != W_NONE) {
			float hw = w.size.x * 0.5;
			if (w.style == W_SHOP || w.style == W_FRONT) {
				// Panelled base, and a dark band over the glass for the name. On a wall with windows in it, only at
				// the window (and no band at the chains, which have no style for windows upstairs: they bring their own).
				bool at = w.style == W_SHOP || abs(w.p.x) < hw + 0.10;
				if (at && w.p.y < w.size.y) c = trim * 0.55;
				float over = w.p.y - w.size.z;
				at = w.style == W_SHOP ? over < 0.75 : abs(w.p.x) < hw + 0.22 && over < 0.42 && ((v_packed >> 5) & 31) != 0;
				if (at && over > 0.0) {
					c = paint(hash3(own, 2.0, 1.0) * 0.89);
					relief.xy = vec2(0.0);
				}
			} else if (w.style == W_SHUTTERS && w.p.y > w.size.y && w.p.y < w.size.z && abs(w.p.x) > hw + 0.09 && abs(w.p.x) < hw + 0.50) {
				c = paint(hash3(own, 5.0, 1.0)) * (1.0 - 0.3 * detail * step(0.6, fract(w.p.y / 0.07)));
				relief.xy = vec2(0.0);
			}
			// Surround: boards on siding, stone sill and lintel on brick.
			bool framed = siding || w.style == W_ARCHED;
			if (framed && w.d > 0.0 && w.d < 0.10) c = trim;
			if (w.style != W_CURTAIN && w.style != W_SHOP && w.style != W_FRONT && w.style != W_GLASSHOUSE && w.size.y > 0.1) {
				if (abs(w.p.x) < hw + 0.12 && w.p.y < w.size.y && w.p.y > w.size.y - 0.12) c = trim;
				if (masonry && w.style != W_ARCHED && abs(w.p.x) < hw + 0.15 && w.p.y > w.size.z && w.p.y < w.size.z + 0.2) c = trim;
				// Soft shade under the sill.
				if (abs(w.p.x) < hw + 0.1) c *= 1.0 - 0.28 * smoothstep(0.3, 0.12, w.size.y - w.p.y) * step(w.p.y, w.size.y - 0.12);
			}
			if (w.d < 0.0) {
				relief.xy = vec2(0.0);
				vec3 n = normalize(wnrm);
				vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
				vec3 along = vec3(-n.z, 0.0, n.x);
				vec3 dir = vec3(dot(v, along), v.y, max(-dot(v, n), 0.05));
#ifdef SOLID
				int part = part_at(w, WIN_SHUT);
#else
				int part = part_at(w, window_state(w, v_slot));
#endif
				vec3 frame = (w.style == W_CURTAIN || w.style == W_SHOP || w.style == W_FRONT || w.style == W_OFFICE) ? vec3(0.20, 0.21, 0.23) : (r < 0.80 ? vec3(0.88, 0.88, 0.86) : vec3(0.22, 0.19, 0.17));
				if (w.style == W_DECK) {
					c = vec3(0.10, 0.10, 0.11) * (0.6 + 0.6 * step(0.7, w.p.y));
				} else if (!is_glass(w.style)) {
					c = big_door(w, v_id);
				} else if (part == PART_FRAME) {
					c = frame;
				} else {
					float cloth = curtain(w, v_id);
#ifndef SOLID
					if (cloth < 0.5 && float(w.level) < v_open - 0.5) discard;
#endif
					glow = closed_glass(w, dir, reflect(v, n), v_storey, UV2.y, v_id, cloth > 0.5, part == PART_HOLE);
					c = vec3(0.0);
					rough = 0.12;
					spec = 0.0;           // the sky is in it already, and window_glass.gdshader has to match
				}
			}
		}
	}
	// The palette is written in sRGB; real paint and brick are duller than it is.
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.82);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 0.8;
#ifndef SOLID
	if (!plain) {
		vec3 n = normalize(wnrm);
		vec3 right;
		vec3 high;
		uv_axes(n, dFdx(wpos), dFdy(wpos), dx, dy, right, high);
		vec3 bumped = n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + high * relief.y;
		NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	}
#endif
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = spec;
	shine = spec;
}
