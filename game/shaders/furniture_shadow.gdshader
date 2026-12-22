// The soft shadow a piece of furniture leaves on the floor: COLOR.a = how dark.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

void fragment() {
	ALBEDO = vec3(0.03, 0.025, 0.02);
	ALPHA = COLOR.a * COLOR.a * 1.6;
}
