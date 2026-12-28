// How trees are lit, near ones (tree.gdshader) and far ones (tree_far.gdshader) the same way: a sum per facet, without
// looking anything up in the shadow map or the sky. The numbers are those of the sun and sky in main.gd.
global uniform vec3 sun_way;            // to the sun
global uniform float tree_near;         // meters: trees closer than this are models, farther ones a few rings

vec3 tree_light(vec3 n, float shade) {
	float sun = max(0.0, (dot(n, sun_way) + 0.30) / 1.30);
	vec3 sky = mix(vec3(0.34, 0.35, 0.29), vec3(0.50, 0.55, 0.60), n.y * 0.5 + 0.5);
	return sky * shade + vec3(1.12, 1.07, 0.93) * (sun * shade * shade);
}

// Which way the facet looks that this pixel is on.
vec3 facet_of(vec3 at, vec3 view) {
	vec3 n = normalize(cross(dFdx(at), dFdy(at)) + vec3(0.0, 1e-9, 0.0));
	return dot(n, view) > 0.0 ? -n : n;
}

// No two trees of a kind have quite the same green. own: 0 to 1.
vec3 tree_tint(float own) {
	float b = fract(own * 7.31);
	return mix(vec3(0.88, 0.94, 0.96), vec3(1.14, 1.02, 0.92), own) * (0.86 + 0.26 * b);
}
