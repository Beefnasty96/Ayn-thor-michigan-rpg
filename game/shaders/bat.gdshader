// Bats (scripts/cave_bats.gd). COLOR.a = how far out on a wing. INSTANCE_CUSTOM: x = 1 when it flies, 0 when it hangs with its wings folded,
// y = where in its beat it is, z = how much daylight there is.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

varying float day;

void vertex() {
	float out_ = COLOR.a;
	float beat = sin(TIME * 34.0 + INSTANCE_CUSTOM.y);
	VERTEX.y += out_ * 0.13 * beat * INSTANCE_CUSTOM.x;
	VERTEX.x *= mix(1.0 - 0.80 * out_, 1.0 - 0.18 * out_ * abs(beat), INSTANCE_CUSTOM.x);
	VERTEX.y -= out_ * 0.02 * (1.0 - INSTANCE_CUSTOM.x);
	day = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * (0.03 + 0.8 * day);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
