// How the crowns of trees are lit: near ones, made of branch tips, and far ones, pictures on a strip, the same way.
// Worked out per corner instead of per pixel, without looking anything up in the shadow map or the sky. The numbers
// are those of the sun and sky in main.gd.
global uniform vec3 sun_way;            // to the sun
global uniform float tree_near;         // meters: trees closer than this are models, farther ones pictures

const float FADE = 6.0;                 // over these last meters one turns into the other

vec3 tree_light(vec3 n, float shade, vec3 view) {
	float sun = max(0.0, (dot(n, sun_way) + 0.40) / 1.40);
	vec3 sky = mix(vec3(0.17, 0.17, 0.12), vec3(0.36, 0.42, 0.50), n.y * 0.5 + 0.5);
	// Leaves let some light through: against the sun they glow.
	float through = max(0.0, dot(view, sun_way));
	through *= through * through;
	return sky * shade + vec3(1.22, 1.16, 1.02) * (sun * shade * shade) + vec3(0.30, 0.36, 0.09) * (through * shade * shade * (1.0 - 0.5 * sun));
}

// No two trees of a kind have quite the same green. own: 0 to 1.
vec3 tree_tint(float own) {
	float b = fract(own * 7.31);
	return mix(vec3(0.88, 0.94, 0.96), vec3(1.14, 1.02, 0.92), own) * (0.86 + 0.26 * b);
}

// A number per pixel of the screen, spread evenly.
float tree_grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}
