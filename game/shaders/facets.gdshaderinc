// The low poly look: every triangle in one light and one colour.

// Which way the triangle looks that this pixel is on, seen from the camera. at: VERTEX in fragment().
vec3 facet_normal(vec3 at) {
	vec3 n = normalize(cross(dFdx(at), dFdy(at)) + vec3(0.0, 0.0, 1e-9));
	return dot(n, at) > 0.0 ? -n : n;
}

// Flat ground is cut into triangles too, `side` meters wide. -> the middle of the one p is in, and a number of its own.
// Where `side` goes into 500 m a whole number of times they fit together across the map's tiles.
vec3 facet(vec2 p, float side) {
	vec2 q = vec2(p.x + 0.5 * p.y, p.y) / side;
	vec2 i = floor(q);
	vec2 f = q - i;
	float upper = step(1.0, f.x + f.y);
	vec2 m = (i + mix(vec2(0.3333), vec2(0.6667), upper)) * side;
	vec2 n = mod(i, 400.0);
	float own = fract(sin(dot(vec3(n, upper), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	return vec3(m.x - 0.5 * m.y, m.y, own);
}
