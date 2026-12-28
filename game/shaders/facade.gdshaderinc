// Windows of a wall, for the outside (building), the inside (interior) and the glass.
// Laid out by scripts/facade.gd:
//   UV      = meters along the wall, meters above the ground floor
//   UV2     = number of the wall's first bay, bay width; (0, -length) if none
//   CUSTOM0 = storey height, style + 32 * upper style + 1024 * first storey with windows + 65536 * bays, building id,
//             5 cm steps: 1024 * wall top above the ground floor + siding below it
const int W_NONE = 0;
const int W_HOUSE = 1;
const int W_SHUTTERS = 2;
const int W_APARTMENT = 3;
const int W_OFFICE = 4;
const int W_PUNCHED = 5;
const int W_SCHOOL = 6;
const int W_ARCHED = 7;
const int W_HIGH = 8;
const int W_SHOP = 9;
const int W_GARAGE = 10;
const int W_GLASSHOUSE = 11;
const int W_CURTAIN = 12;
const int W_DECK = 13;
const int W_BARN = 14;
const int W_TRUCK = 15;
const int W_FRONT = 16;
const int W_SLIT = 17;
const int W_BARRED = 18;     // as W_ARCHED, but with clear glass behind iron bars

// What was done to a window, as in scripts/openings.gd.
const int WIN_SHUT = 0;
const int WIN_OPEN = 1;
const int WIN_BROKEN = 2;    // glass still sticks out of the frame
const int WIN_CLEARED = 3;
// And what there is at a place in it.
const int PART_FRAME = 0;
const int PART_GLASS = 1;
const int PART_HOLE = 2;
const float BAY_MARGIN = 0.5;   // Facade.MARGIN

// Buildings the player can get at: (building id, floors with an inside).
uniform vec2 open_ids[16];
// A pixel per window of those: number of the bay across, LEVELS storeys for each building down.
const int LEVELS = 80;          // InteriorBuilder.MAX_FLOORS
uniform sampler2D window_states : filter_nearest, repeat_disable;

struct Win {
	int style;      // W_NONE away from windows
	vec2 p;         // meters from the window's axis, meters above this storey's floor
	vec3 size;      // width, sill height, head height
	float d;        // signed distance to the opening's edge, negative inside
	float bar;      // 1 on glazing bars
	int level;
	int bay;
	int number;     // counted round the building
};

// Which of open_ids a building is, or -1.
int slot_of(float id) {
	for (int k = 0; k < 16; k++) {
		if (abs(open_ids[k].x - id) < 0.5) return k;
	}
	return -1;
}

float hash3(float a, float b, float c) {
	return fract(sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453);
}

vec3 window_size(int st, float bw, float storey) {
	float top = storey - 0.35;
	if (st == W_HOUSE || st == W_SHUTTERS) return vec3(1.0, 0.85, min(2.15, top));
	if (st == W_APARTMENT) return vec3(min(1.8, bw - 0.7), 0.75, min(2.2, top));
	if (st == W_OFFICE) return vec3(min(2.2, bw - 0.7), 0.85, min(2.55, top));
	if (st == W_PUNCHED) return vec3(1.15, 0.75, min(2.45, top));
	if (st == W_SCHOOL) return vec3(min(3.2, bw - 1.0), 0.9, min(2.75, top));
	if (st == W_ARCHED || st == W_BARRED) return vec3(1.3, 1.3, clamp(storey - 1.4, 2.4, 5.6));
	if (st == W_HIGH) return vec3(2.2, storey - 1.7, storey - 0.8);
	if (st == W_SHOP) return vec3(bw - 0.16, 0.4, min(2.6, top));
	if (st == W_GARAGE) return vec3(min(2.7, bw - 0.4), 0.0, min(2.15, top));
	if (st == W_GLASSHOUSE) return vec3(bw - 0.08, 0.35, storey - 0.1);
	if (st == W_CURTAIN) return vec3(bw - 0.1, 0.25, storey - 0.55);
	if (st == W_DECK) return vec3(bw - 0.6, 1.05, storey - 0.5);
	if (st == W_BARN) return vec3(min(3.4, bw - 0.4), 0.0, min(3.2, top));
	if (st == W_FRONT) return vec3(min(2.3, bw - 0.5), 0.65, min(2.5, top));
	if (st == W_SLIT) return vec3(0.24, 1.0, min(2.0, top));
	return vec3(min(3.8, bw - 0.5), 0.0, min(3.7, top));  // W_TRUCK
}

bool is_glass(int st) {
	return st != W_NONE && st != W_GARAGE && st != W_DECK && st != W_BARN && st != W_TRUCK;
}

// `top`: wall top above the ground floor.
Win find_window(vec2 uv, vec2 uv2, float storey, int packed, float top) {
	Win w;
	w.style = W_NONE;
	w.d = 10.0;
	w.bar = 0.0;
	int n = packed >> 16;
	int first = (packed >> 10) & 63;
	int floors = max(int(floor((top - 0.02) / storey + 0.5)), 1);
	w.level = int(floor(uv.y / storey));
	float along = (uv.x - BAY_MARGIN) / (uv2.y == 0.0 ? 1.0 : uv2.y);
	w.bay = int(floor(along));
	w.number = int(uv2.x + 0.5) + w.bay;
	if (uv.x < 0.0 || uv.y < 0.0 || n == 0 || w.level >= floors || w.level < first || w.bay < 0 || w.bay >= n) return w;
	int st = w.level == 0 ? (packed & 31) : ((packed >> 5) & 31);
	if (st == W_NONE) return w;
	float bw = uv2.y;
	w.style = st;
	w.p = vec2((fract(along) - 0.5) * bw, uv.y - float(w.level) * storey);
	w.size = window_size(st, bw, storey);
	float hw = w.size.x * 0.5;
	w.d = max(abs(w.p.x) - hw, max(w.size.y - w.p.y, w.p.y - w.size.z));
	if ((st == W_ARCHED || st == W_BARRED) && w.p.y > w.size.z - hw) {
		w.d = length(vec2(w.p.x, w.p.y - (w.size.z - hw))) - hw;
	}
	// Glazing bars: half widths in meters.
	float mid = (w.size.y + w.size.z) * 0.5;
	if (st == W_HOUSE || st == W_SHUTTERS || st == W_PUNCHED) {
		w.bar = max(step(abs(w.p.y - mid), 0.025), step(abs(w.p.x), 0.012));
	} else if (st == W_APARTMENT) {
		w.bar = step(abs(w.p.x), 0.03);
	} else if (st == W_OFFICE || st == W_SCHOOL) {
		float k = max(floor(w.size.x / 1.15 + 0.5), 1.0);
		float f = abs(fract((w.p.x + hw) / w.size.x * k + 0.5) - 0.5) * w.size.x / k;
		w.bar = step(f, 0.025);
		if (st == W_SCHOOL) w.bar = max(w.bar, step(abs(w.p.y - w.size.z + 0.55), 0.02));
	} else if (st == W_ARCHED) {
		w.bar = max(step(abs(w.p.x), 0.02), step(abs(fract(w.p.y / 0.7) - 0.5) * 0.7, 0.012));
	} else if (st == W_BARRED) {
		w.bar = max(step(abs(fract((w.p.x + hw) / 0.1625) - 0.5) * 0.1625, 0.013), step(abs(fract(w.p.y / 0.55) - 0.5) * 0.55, 0.018));
	} else if (st == W_HIGH || st == W_GLASSHOUSE) {
		w.bar = step(abs(fract((w.p.x + hw) / 0.73) - 0.5) * 0.73, 0.018);
	}
	return w;
}

// Half width of the frame around the glass.
float frame_width(int st) {
	return (st == W_CURTAIN || st == W_SHOP || st == W_FRONT || st == W_GLASSHOUSE) ? 0.04 : 0.055;
}

int window_state(Win w, int slot) {
	if (slot < 0 || w.number > 1023 || w.level >= LEVELS) return WIN_SHUT;
	return int(texelFetch(window_states, ivec2(w.number, slot * LEVELS + w.level), 0).r * 255.0 + 0.5);
}

// Glass left in the frame of a broken window: teeth of all sizes, more of it in the corners.
bool is_shard(Win w) {
	float side = w.size.x * 0.5 - frame_width(w.style) - abs(w.p.x);
	float low = w.p.y - w.size.y - frame_width(w.style);
	float high = w.size.z - frame_width(w.style) - w.p.y;
	float seed = float(w.number) + float(w.level) * 17.0;
	float ends = min(low, high);
	bool upright = side < ends;
	float t = min(side, ends);
	if (t > 0.34) return false;
	float edge = upright ? (w.p.x > 0.0 ? 1.0 : 2.0) : (low < high ? 3.0 : 4.0);
	float s = (upright ? w.p.y : w.p.x) / 0.13 + 50.0;
	float cell = floor(s);
	float r = hash3(cell, edge, seed);
	float tip = 0.15 + 0.7 * fract(r * 13.0);
	float x = fract(s);
	float tooth = r < 0.22 ? 0.02 : 0.05 + 0.24 * r * r;
	tooth *= x < tip ? x / tip : (1.0 - x) / (1.0 - tip);
	if (t < tooth) return true;
	return side + ends < 0.10 + 0.22 * hash3(edge > 2.5 ? edge : (low < high ? 3.0 : 4.0), w.p.x > 0.0 ? 1.0 : 2.0, seed);
}

// What there is at a place inside the opening (w.d < 0), after what was done to the window.
// Openings.part_at() is the same in GDScript.
int part_at(Win w, int state) {
	if (w.d > -frame_width(w.style)) return PART_FRAME;
	if (state == WIN_SHUT) return w.bar > 0.5 ? PART_FRAME : PART_GLASS;
	if (state == WIN_OPEN) {
		if (w.style == W_APARTMENT) {
			// One half slid behind the other.
			if (w.p.x > 0.07) return PART_HOLE;
			return w.p.x > -0.03 || w.p.x < -w.size.x * 0.5 + 0.12 ? PART_FRAME : PART_GLASS;
		}
		// The lower half pushed up behind the upper one.
		float mid = (w.size.y + w.size.z) * 0.5;
		if (w.p.y < mid - 0.09) return PART_HOLE;
		return w.p.y < mid + 0.025 || w.bar > 0.5 ? PART_FRAME : PART_GLASS;
	}
	// Broken. Thin bars go with the glass, posts stay.
	bool posts = w.style == W_OFFICE || w.style == W_SCHOOL || w.style == W_APARTMENT || w.style == W_HIGH || w.style == W_GLASSHOUSE;
	if (posts && w.bar > 0.5) return PART_FRAME;
	return state == WIN_BROKEN && is_shard(w) ? PART_GLASS : PART_HOLE;
}

// Blinds or curtains in some windows: 1 where cloth covers the glass.
float curtain(Win w, float id) {
	if (w.style != W_HOUSE && w.style != W_SHUTTERS && w.style != W_APARTMENT && w.style != W_PUNCHED && w.style != W_OFFICE) return 0.0;
	float r = hash3(float(w.bay), float(w.level), mod(id, 977.0));
	float h = w.size.z - w.size.y;
	if (w.style == W_OFFICE || w.style == W_PUNCHED) {
		return step(0.55, r) * step(w.size.z - h * fract(r * 7.3) * 0.7, w.p.y);   // blinds, part way down
	}
	if (r < 0.45) return 0.0;
	float open = 0.16 + 0.12 * fract(r * 5.1);                                      // drapes at the sides
	return step(w.size.x * (0.5 - open), abs(w.p.x));
}

vec3 curtain_color(Win w, float id) {
	float r = hash3(float(w.level), mod(id, 977.0), 3.0);
	vec3 c = mix(vec3(0.82, 0.80, 0.74), vec3(0.62, 0.66, 0.70), r);
	float fold = (w.style == W_OFFICE || w.style == W_PUNCHED) ? fract(w.p.y / 0.06) : fract(w.p.x / 0.09);
	return c * (0.82 + 0.18 * fold);
}

// What a window shows when you can't look in: a plain room, by parallax. `dir`: the way you look, along the
// wall, up and into the building.
vec3 painted_room(Win w, vec3 dir, float storey, float bw, float id) {
	vec3 lo = vec3(-bw * 0.5 - 0.4, 0.0, 0.0);
	vec3 hi = vec3(bw * 0.5 + 0.4, storey - 0.3, 3.6);
	vec3 o = vec3(w.p, 0.0);
	vec3 t = (mix(lo, hi, step(0.0, dir)) - o) / (dir + vec3(1e-4) * sign(dir + 1e-6));
	float tm = min(t.x, min(t.y, t.z));
	vec3 h = o + dir * tm;
	float r = hash3(float(w.bay) + 7.0, float(w.level), mod(id, 977.0));
	vec3 paint = mix(vec3(0.62, 0.57, 0.48), vec3(0.50, 0.54, 0.56), r);
	vec3 c = paint;
	if (tm == t.y) c = dir.y > 0.0 ? vec3(0.74) : vec3(0.34, 0.27, 0.21);
	else if (tm == t.x) c = paint * 0.8;
	return c * mix(0.75, 0.4, h.z / 3.6) * (0.75 + 0.5 * fract(r * 9.0));
}

// The light (linear) from a window that you can't look into: the painted room behind reflecting glass.
// `r`: the way you look, mirrored. Without glass (`hole`): cloth, or a dark room.
// The walls draw it, and window_glass.gdshader over a real room as long as you are far away.
vec3 closed_glass(Win w, vec3 dir, vec3 r, float storey, float bw, float id, bool cloth, bool hole) {
	// Sky and ground mirrored in the glass, stronger at a glancing angle.
	vec3 sky = mix(vec3(0.70, 0.78, 0.86), vec3(0.32, 0.52, 0.80), clamp(r.y * 1.6, 0.0, 1.0));
	sky = mix(vec3(0.30, 0.33, 0.29), sky, smoothstep(-0.04, 0.04, r.y));
	float fres = 0.10 + 0.75 * pow(1.0 - dir.z, 4.0);
	vec3 room = cloth ? curtain_color(w, id) * 0.75 : painted_room(w, dir, storey, bw, id) * 0.62;
	if (w.style == W_ARCHED) {
		// Stained glass.
		float s = hash3(floor(w.p.x / 0.33), floor(w.p.y / 0.35), 4.0);
		room = 0.55 * (0.5 + 0.5 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + s)));
	}
	if (w.style == W_CURTAIN) fres += 0.22;
	if (hole) {
		fres = 0.0;
		if (w.style == W_ARCHED) room = painted_room(w, dir, storey, bw, id);
		if (!cloth) room *= 0.55;
	}
	vec3 g = mix(pow(room, vec3(2.2)), pow(sky, vec3(2.2)), min(fres, 0.9));
	// The reveal shades the top of the glass.
	return g * (0.65 + 0.35 * smoothstep(0.0, 0.22, w.size.z - w.p.y)) * 0.95;
}

// Garage, barn and truck doors, sRGB.
vec3 big_door(Win w, float id) {
	float r = hash3(mod(id, 977.0), 8.0, 1.0);
	vec3 c = vec3(0.84, 0.84, 0.82);
	if (w.style == W_BARN) {
		c = r < 0.45 ? vec3(0.42, 0.14, 0.11) : (r < 0.65 ? vec3(0.40, 0.31, 0.24) : (r < 0.85 ? vec3(0.22, 0.30, 0.25) : vec3(0.24, 0.24, 0.25)));
	} else if (r > 0.55) {
		c = r < 0.70 ? vec3(0.76, 0.70, 0.60) : (r < 0.80 ? vec3(0.36, 0.28, 0.23) : (r < 0.90 ? vec3(0.42, 0.46, 0.50) : vec3(0.55, 0.36, 0.22)));
	}
	float hw = w.size.x * 0.5;
	if (w.style == W_BARN) {
		float h = w.size.z;
		float x = abs(w.p.x) - hw * 0.5;                      // two leaves, each with an X brace
		float edge = min(min(hw * 0.5 - abs(x), h - w.p.y), w.p.y);
		float cross_d = abs(abs(x) / (hw * 0.5) - abs(w.p.y / h * 2.0 - 1.0)) * 0.5;
		c = mix(c * (0.9 + 0.1 * step(0.08, fract(w.p.x / 0.2))), vec3(0.88, 0.87, 0.83),
			max(step(edge, 0.12), step(cross_d, 0.07)));
	} else {
		float panel = w.style == W_GARAGE ? 0.54 : 0.45;
		c *= 1.0 - 0.35 * step(fract(w.p.y / panel), 0.05);
		if (w.style == W_GARAGE) {
			vec2 f = abs(vec2(fract((w.p.x + hw) / (w.size.x / 4.0)), fract(w.p.y / panel)) - 0.5);
			c *= 1.0 - 0.10 * step(max(f.x, f.y), 0.36);
		}
	}
	return c;
}
