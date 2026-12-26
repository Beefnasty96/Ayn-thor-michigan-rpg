// Building interiors. COLOR.rgb = tint (sRGB), COLOR.a = material (surface_tex.gdshaderinc).
//   UV = meters along and up the surface (along x and y of the building for floors and ceilings).
//   Inside of the outer walls (CUSTOM0.x > 0): windows, see facade.gdshaderinc.
//   Partitions: UV2.x = 1, UV2.y = skirting board; the outer walls have it in CUSTOM0.w.
//   CELLAR (see WorldAssets.cellar_materials): dark, but for its own lamps. UV2.x = 2 + n: lamp n itself.
shader_type spatial;
render_mode cull_back, ambient_light_disabled;   // no sky light indoors: see "room light" below

#include "res://shaders/facade.gdshaderinc"
#include "res://shaders/surface_tex.gdshaderinc"

#ifdef CELLAR
#include "res://shaders/cellar.gdshaderinc"

varying vec3 v_place;
varying flat int v_lamp;
#endif

varying vec3 wpos;
varying vec3 wnrm;
varying flat int v_packed;
varying flat int v_layer;
varying flat vec3 v_surface;   // SURFACE[v_layer]
varying flat int v_skirt;
varying flat float v_storey;
varying flat float v_id;
varying flat float v_top;
varying flat int v_slot;

void vertex() {
	v_storey = CUSTOM0.x;
	v_packed = int(CUSTOM0.y + 0.5);
	v_id = CUSTOM0.z;
	v_top = floor(CUSTOM0.w / 1024.0) * 0.05;
	v_slot = v_storey > 0.0 ? slot_of(v_id) : -1;
	v_layer = layer_of(COLOR.a);
	v_surface = SURFACE[v_layer];
	v_skirt = v_storey > 0.0 ? int(mod(CUSTOM0.w, 1024.0) + 0.5) : (UV2.x > 0.5 ? int(UV2.y + 0.5) : 4);
#ifdef CELLAR
	v_place = VERTEX;
	v_lamp = int(UV2.x + 0.5) - 2;
	if (v_lamp >= 0) v_skirt = 4;
#endif
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 n = normalize(wnrm);
	bool outer = v_storey > 0.0;
	vec2 uv = UV;
	if (outer) uv.y = mod(UV.y, v_storey);   // each storey starts at its own floor
	vec3 relief;
	vec3 c = surface_at(v_layer, v_surface.xy, COLOR.rgb, uv, dx, dy, relief);
	float rough = v_surface.z;
	float lit = 0.0;

	// Skirting boards: white, wood, dark, rubber.
	if (v_skirt < 4 && uv.y < 0.11) {
		c = v_skirt == 0 ? vec3(0.90, 0.89, 0.86) : (v_skirt == 1 ? vec3(0.50, 0.33, 0.19) : (v_skirt == 2 ? vec3(0.22, 0.20, 0.19) : vec3(0.52, 0.53, 0.54)));
		c *= 1.0 - 0.45 * smoothstep(0.085, 0.108, uv.y);
		relief.xy = vec2(0.0);
	}
	if (outer) {
		// Same windows as outside (facade.gdshaderinc). The glass is a hole: you see the real
		// street through it.
		Win w = find_window(UV, UV2, v_storey, v_packed, v_top);
		if (w.style != W_NONE && w.d < 0.0) {
			relief.xy = vec2(0.0);
			if (!is_glass(w.style)) {
				c = big_door(w, v_id) * 0.8;
			} else if (part_at(w, window_state(w, v_slot)) == PART_FRAME) {
				c = vec3(0.93);
			} else if (curtain(w, v_id) > 0.5) {
				c = curtain_color(w, v_id);
				lit = 0.25;
			} else {
				discard;
			}
		} else if (w.d < 0.09 && is_glass(w.style)) {
			c = vec3(0.95);
			relief.xy = vec2(0.0);
		}
	}

	vec3 right;
	vec3 up;
	uv_axes(n, dFdx(wpos), dFdy(wpos), dx, dy, right, up);
	vec3 bumped = normalize(n * sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.05)) + right * relief.x + up * relief.y);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.86);   // real paint is duller than the palette
	vec3 albedo = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = albedo;
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	// Indoors there is no sky light, only the (blue) ambient of the scene: add a warm
	// "room light" from the ceiling, darker towards the floor like in real rooms.
	float base = (n.y > 0.5 ? 1.0 : (n.y < -0.5 ? 0.85 : 0.6 + 0.25 * clamp(uv.y / 3.2, 0.0, 1.0))) + lit;
	vec3 lamp = normalize(vec3(0.35, 0.85, 0.25));
	float shape = clamp(1.0 + 0.9 * (dot(bumped, lamp) - dot(n, lamp)), 0.35, 1.6);
	vec3 light = vec3(1.0, 0.93, 0.82) * base * shape;
	// A soft reflection of the ceiling lights in polished floors and counters.
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float fres = pow(1.0 - clamp(-dot(v, bumped), 0.0, 1.0), 4.0);
	float gloss = clamp((0.6 - rough) * 1.6, 0.0, 1.0) * step(0.5, n.y);
	vec3 shine = vec3(0.42, 0.40, 0.36) * gloss * (0.04 + 0.5 * fres);
#ifdef CELLAR
	light = cellar_light(v_place, bumped);
	shine *= light;
	if (v_lamp >= 0) {
		light = vec3(1.0, 0.92, 0.76) * mix(0.10, 1.25, clamp(cellar_lamp(v_lamp), 0.0, 1.0));
		albedo = max(albedo, vec3(0.8));
	}
#endif
	EMISSION = albedo * light + shine;
	ROUGHNESS = rough;
	// Little specular: indoors there is no sky to reflect (it made floors look blue).
	SPECULAR = 0.04;
}
