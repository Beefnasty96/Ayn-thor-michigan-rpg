// Nets: goals, the screen behind home plate, baskets. UV in meters, UV2.x = how wide a mesh is, UV2.y = half as thick as the
// cord, COLOR = its colour. Every pixel gets the share of it that is cord (see fence_mesh.gdshader).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded, shadows_disabled;

varying flat vec2 v_mesh;

void vertex() {
	v_mesh = UV2;
}

float whole(float t, float duty) {
	return floor(t) * duty + min(fract(t), duty);
}

float lines(float x, float step_, float r, float w) {
	float duty = 2.0 * r / step_;
	return (whole((x + w * 0.5 + r) / step_, duty) - whole((x - w * 0.5 + r) / step_, duty)) * step_ / w;
}

void fragment() {
	vec2 w = max(fwidth(UV), vec2(1e-4));
	float a = 1.0 - (1.0 - lines(UV.x, v_mesh.x, v_mesh.y, w.x)) * (1.0 - lines(UV.y, v_mesh.x, v_mesh.y, w.y));
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ALPHA = clamp(a, 0.0, 1.0);
}
