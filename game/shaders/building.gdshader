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

varying flat int v_packed;
varying flat int v_layer;
varying flat vec3 v_surface;   // SURFACE[v_layer]
varying flat int v_base;       // foundation
varying flat vec3 v_base_surface;
varying flat float v_storey;
varying flat float v_top;
varying flat float v_skirt;
varying flat float v_id;
varying flat float v_open;     // storeys with an inside to look into
varying flat int v_slot;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	v_storey = max(CUSTOM0.x, 0.5);
	v_packed = int(CUSTOM0.y + 0.5);
	v_id = CUSTOM0.z;
	v_layer = layer_of(COLOR.a);
	v_surface = SURFACE[v_layer];
	float r = hash3(mod(v_id, 977.0), 6.0, 1.0);
	v_base = r < 0.45 ? S_CMU : (r < 0.80 ? S_CONCRETE_OLD : S_FIELDSTONE);
	v_base_surface = SURFACE[v_base];
	v_top = floor(CUSTOM0.w / 1024.0) * 0.05;
	v_skirt = mod(CUSTOM0.w, 1024.0) * 0.05;
	v_slot = slot_of(v_id);
	v_open = v_slot >= 0 ? open_ids[v_slot].y : 0.0;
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

// What a window shows when the building isn't open: a plain room, by parallax.
vec3 painted_room(Win w, vec3 dir, float bw) {
	vec3 lo = vec3(-bw * 0.5 - 0.4, 0.0, 0.0);
	vec3 hi = vec3(bw * 0.5 + 0.4, v_storey - 0.3, 3.6);
	vec3 o = vec3(w.p, 0.0);
	vec3 t = (mix(lo, hi, step(0.0, dir)) - o) / (dir + vec3(1e-4) * sign(dir + 1e-6));
	float tm = min(t.x, min(t.y, t.z));
	vec3 h = o + dir * tm;
	float r = hash3(float(w.bay) + 7.0, float(w.level), mod(v_id, 977.0));
	vec3 paint = mix(vec3(0.62, 0.57, 0.48), vec3(0.50, 0.54, 0.56), r);
	vec3 c = paint;
	if (tm == t.y) c = dir.y > 0.0 ? vec3(0.74) : vec3(0.34, 0.27, 0.21);
	else if (tm == t.x) c = paint * 0.8;
	return c * mix(0.75, 0.4, h.z / 3.6) * (0.75 + 0.5 * fract(r * 9.0));
}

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
			if (w.style == W_SHOP) {
				// Panelled base, and a dark band over the glass for the name.
				if (w.p.y < w.size.y) c = trim * 0.55;
				float over = w.p.y - w.size.z;
				if (over > 0.0 && over < 0.75) {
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
			if (w.style != W_CURTAIN && w.style != W_SHOP && w.style != W_GLASSHOUSE && w.size.y > 0.1) {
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
				vec3 frame = (w.style == W_CURTAIN || w.style == W_SHOP || w.style == W_OFFICE) ? vec3(0.20, 0.21, 0.23) : (r < 0.80 ? vec3(0.88, 0.88, 0.86) : vec3(0.22, 0.19, 0.17));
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
					// Sky and ground mirrored in the glass, stronger at a glancing angle.
					vec3 r = reflect(v, n);
					vec3 sky = mix(vec3(0.70, 0.78, 0.86), vec3(0.32, 0.52, 0.80), clamp(r.y * 1.6, 0.0, 1.0));
					sky = mix(vec3(0.30, 0.33, 0.29), sky, smoothstep(-0.04, 0.04, r.y));
					float fres = 0.10 + 0.75 * pow(1.0 - dir.z, 4.0);
					vec3 room = cloth > 0.5 ? curtain_color(w, v_id) * 0.75 : painted_room(w, dir, UV2.y) * 0.62;
					if (w.style == W_ARCHED) {
						// Stained glass.
						float s = hash3(floor(w.p.x / 0.33), floor(w.p.y / 0.35), 4.0);
						room = 0.55 * (0.5 + 0.5 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + s)));
					}
					if (w.style == W_CURTAIN) fres += 0.22;
					if (part == PART_HOLE) {
						// No glass, so no reflection: cloth, or a dark room.
						fres = 0.0;
						if (w.style == W_ARCHED) room = painted_room(w, dir, UV2.y);
						if (cloth < 0.5) room *= 0.55;
					}
					vec3 g = mix(pow(room, vec3(2.2)), pow(sky, vec3(2.2)), min(fres, 0.9));
					// The reveal shades the top of the glass.
					g *= 0.65 + 0.35 * smoothstep(0.0, 0.22, w.size.z - w.p.y);
					glow = g * 0.95;
					c = vec3(0.0);
					rough = 0.12;
					spec = 0.5;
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
}
