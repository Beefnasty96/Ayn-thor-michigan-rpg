// What one sees through a rifle scope: a round picture, black around it, and the reticle. Drawn over the whole screen.
shader_type canvas_item;

uniform int mark = 0;                // 0 duplex, 1 mil dots, 2 chevron, 3 ring with a dot
uniform vec2 size = vec2(1920.0, 1080.0);
uniform vec2 at = vec2(0.0);         // from the middle of the screen, pixels
uniform float mil = 10.0;            // pixels in a thousandth
uniform float radius = 500.0;

float bar(float x, float half_wide) {
	return 1.0 - smoothstep(half_wide - 0.5, half_wide + 0.5, abs(x));
}

void fragment() {
	vec2 p = (UV - 0.5) * size - at;
	float r = length(p);
	float line = max(size.y / 1080.0, 0.6);
	float black = 0.0;
	float red = 0.0;
	if (mark == 0) {
		black = max(bar(p.x, line * 0.9), bar(p.y, line * 0.9));
		float thick = radius * 0.30;
		black = max(black, max(bar(p.x, line * 3.6) * step(thick, abs(p.y)), bar(p.y, line * 3.6) * step(thick, abs(p.x))));
	} else if (mark == 1) {
		black = max(bar(p.x, line * 0.8), bar(p.y, line * 0.8));
		// A dot for every mil, at any power.
		for (int a = 0; a < 2; a++) {
			vec2 q = a == 0 ? p : p.yx;
			float n = clamp(round(q.y / mil), -5.0, 5.0);
			if (n != 0.0) {
				black = max(black, 1.0 - smoothstep(line * 3.4 - 0.7, line * 3.4 + 0.7, length(vec2(q.x, q.y - n * mil))));
			}
			black = max(black, bar(q.x, line * 3.6) * step(5.6 * mil, abs(q.y)));
		}
	} else if (mark == 2) {
		// The tip is what it aims at, the lines under it are for farther away.
		float w = 1.6 * mil;
		float d = abs(p.y - abs(p.x) * 1.5 - 0.35 * mil);
		red = (1.0 - smoothstep(0.42 * mil, 0.42 * mil + 1.2, d)) * step(abs(p.x), w * 0.55) * step(0.0, p.y + 1.0);
		black = bar(p.x, line * 0.9) * step(2.2 * mil, p.y) * step(p.y, 9.0 * mil);
		for (int k = 0; k < 4; k++) {
			float down = (2.9 + float(k) * 1.7) * mil;
			black = max(black, bar(p.y - down, line * 0.9) * step(abs(p.x), (1.5 - float(k) * 0.28) * mil));
		}
	} else {
		black = max(bar(p.x, line * 0.9), bar(p.y, line * 0.9)) * step(7.0 * mil, r);
		red = max(1.0 - smoothstep(0.35 * mil, 0.35 * mil + 1.2, r), bar(r - 5.0 * mil, max(0.32 * mil, line)) * step(0.45, abs(normalize(p).y) + abs(normalize(p).x) - 0.75 + 0.3));
	}
	float inside = 1.0 - smoothstep(radius - 2.0, radius + 2.0, r);
	float shade = smoothstep(radius * 0.86, radius, r) * 0.85;
	vec3 c = mix(vec3(0.0), vec3(1.0, 0.13, 0.06), red);
	COLOR = vec4(inside > 0.5 && red > 0.0 ? c : vec3(0.004, 0.004, 0.005), max(1.0 - inside, max(max(black * 0.95, red), shade)));
}
