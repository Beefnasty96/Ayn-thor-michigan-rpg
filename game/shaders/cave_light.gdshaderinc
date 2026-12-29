// The light in a cave (scripts/cave_kit.gd): what comes in through its mouth, and what glows down there.
uniform vec3 cave_mouth;                 // in the tile
uniform vec4 cave_glow[4];               // place in the tile, how strong
uniform vec3 cave_color[4];

// p: place in the tile, n: the way the surface faces, day: how much daylight gets there round the corners.
vec3 cave_light(vec3 p, vec3 n, float day) {
	vec3 to = cave_mouth - p;
	float toward = max(dot(n, to) * inversesqrt(max(dot(to, to), 0.01)), 0.0);
	vec3 sum = vec3(0.014, 0.015, 0.018) + vec3(0.86, 0.95, 1.0) * 0.66 * day * (0.34 + 0.66 * toward) * (0.75 + 0.25 * n.y);
	for (int i = 0; i < 4; i++) {
		if (cave_glow[i].w <= 0.0) continue;
		vec3 g = cave_glow[i].xyz - p;
		float far = dot(g, g);
		float beat = 0.88 + 0.12 * sin(TIME * 7.0 + float(i) * 2.0) * sin(TIME * 4.3);
		sum += cave_color[i] * (cave_glow[i].w * beat * (0.25 + 0.75 * max(dot(n, g) * inversesqrt(max(far, 0.01)), 0.0)) / (1.0 + far * 0.45) * smoothstep(9.0, 4.0, sqrt(far)));
	}
	return sum;
}
