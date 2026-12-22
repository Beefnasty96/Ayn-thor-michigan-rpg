// Windows of a wall, for the outside (building), the inside (interior) and the glass.
// Laid out by scripts/facade.gd:
//   UV      = meters along the wall, meters above the ground floor
//   UV2     = bay coordinate (0..n over the windowed part), bay width; (0, -length) if none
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

struct Win {
	int style;      // W_NONE away from windows
	vec2 p;         // meters from the window's axis, meters above this storey's floor
	vec3 size;      // width, sill height, head height
	float d;        // signed distance to the opening's edge, negative inside
	float bar;      // 1 on glazing bars
	int level;
	int bay;
};

float hash3(float a, float b, float c) {
	return fract(sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453);
}

vec3 window_size(int st, float bw, float storey) {
	float top = storey - 0.35;
	if (st == W_HOUSE || st == W_SHUTTERS) return vec3(1.0, 0.85, min(2.15, top));
	if (st == W_APARTMENT) return vec3(min(1.8, bw - 0.7), 0.75, min(2.2, top));
	if (st == W_OFFICE) return vec3(bw - 0.7, 0.85, min(2.55, top));
	if (st == W_PUNCHED) return vec3(1.15, 0.75, min(2.45, top));
	if (st == W_SCHOOL) return vec3(bw - 1.0, 0.9, min(2.75, top));
	if (st == W_ARCHED) return vec3(1.3, 1.3, clamp(storey - 1.4, 2.4, 5.6));
	if (st == W_HIGH) return vec3(2.2, storey - 1.7, storey - 0.8);
	if (st == W_SHOP) return vec3(bw - 0.16, 0.4, min(2.6, top));
	if (st == W_GARAGE) return vec3(min(2.7, bw - 0.4), 0.0, min(2.15, top));
	if (st == W_GLASSHOUSE) return vec3(bw - 0.08, 0.35, storey - 0.1);
	if (st == W_CURTAIN) return vec3(bw - 0.1, 0.25, storey - 0.55);
	if (st == W_DECK) return vec3(bw - 0.6, 1.05, storey - 0.5);
	if (st == W_BARN) return vec3(min(3.4, bw - 0.4), 0.0, min(3.2, top));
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
	w.bay = int(floor(uv2.x));
	if (uv.x < 0.0 || uv.y < 0.0 || n == 0 || w.level >= floors || w.level < first || w.bay < 0 || w.bay >= n) return w;
	int st = w.level == 0 ? (packed & 31) : ((packed >> 5) & 31);
	if (st == W_NONE) return w;
	float bw = uv2.y;
	w.style = st;
	w.p = vec2((fract(uv2.x) - 0.5) * bw, uv.y - float(w.level) * storey);
	w.size = window_size(st, bw, storey);
	float hw = w.size.x * 0.5;
	w.d = max(abs(w.p.x) - hw, max(w.size.y - w.p.y, w.p.y - w.size.z));
	if (st == W_ARCHED && w.p.y > w.size.z - hw) {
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
	} else if (st == W_HIGH || st == W_GLASSHOUSE) {
		w.bar = step(abs(fract((w.p.x + hw) / 0.73) - 0.5) * 0.73, 0.018);
	}
	return w;
}

// Half width of the frame around the glass.
float frame_width(int st) {
	return (st == W_CURTAIN || st == W_SHOP || st == W_GLASSHOUSE) ? 0.04 : 0.055;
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
