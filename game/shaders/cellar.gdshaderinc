// Lamps in a basement (scripts/cellar.gd): which of them reach a surface. A lamp only lights its own
// room. Everything is in the building's frame: x along it, y up, z across.
uniform vec4 cl_frame;              // where the frame is in the tile (x, z), and its x direction
uniform int cl_rooms;
uniform vec4 cl_room[12];           // x0, z0, x1, z1; the first is the big room round the others
uniform int cl_lamps;
uniform vec4 cl_lamp[16];           // place, number of the room
uniform float cl_power[16];         // 0: broken, below 0: flickers

float cellar_lamp(int i) {
	float p = cl_power[i];
	if (p >= 0.0) return p;
	float t = TIME * 9.0 + float(i) * 17.0;
	float on = step(0.32, fract(sin(floor(t)) * 43758.5)) * (0.75 + 0.25 * fract(sin(floor(t * 3.1)) * 9631.7));
	return -p * mix(on, 1.0, step(0.45, fract(TIME * 0.13 + float(i) * 0.37)));      // in fits
}

// p: place in the tile, n: the way the surface faces there.
vec3 cellar_light(vec3 p, vec3 n) {
	vec2 d = p.xz - cl_frame.xy;
	vec2 ey = vec2(-cl_frame.w, cl_frame.z);
	vec3 at = vec3(dot(d, cl_frame.zw), p.y, dot(d, ey));
	vec3 face = vec3(dot(n.xz, cl_frame.zw), n.y, dot(n.xz, ey));
	vec2 q = at.xz + face.xz * 0.10;
	int room = 0;
	for (int i = 1; i < cl_rooms; i++) {
		vec4 r = cl_room[i];
		if (q.x > r.x && q.y > r.y && q.x < r.z && q.y < r.w) room = i;
	}
	float sum = 0.0;
	for (int i = 0; i < cl_lamps; i++) {
		if (int(cl_lamp[i].w + 0.5) != room) continue;
		vec3 to = cl_lamp[i].xyz - at;
		float far = dot(to, to);
		float toward = dot(face, to) * inversesqrt(max(far, 0.01));
		sum += cellar_lamp(i) * (0.22 + 0.78 * max(toward, 0.0)) / (1.0 + far * 0.16);
	}
	sum = 0.95 * (1.0 - exp(-1.25 * sum));       // many lamps don't dazzle
	return vec3(0.022, 0.024, 0.028) + vec3(1.0, 0.86, 0.67) * sum;
}
